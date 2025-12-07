import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Stream pour écouter les changements d'authentification
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Utilisateur actuel
  User? get currentUser => _auth.currentUser;

  // Connexion avec email et mot de passe
  Future<User> signIn({
    required String email,
    required String password,
  }) async {
    try {
      print('🔐 Tentative de connexion avec: $email');

      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = result.user;

      if (user == null) {
        throw Exception('Erreur lors de la connexion');
      }

      print('✅ Connexion réussie: ${user.email}');

      // Mettre à jour la dernière connexion
      await _updateLastLogin(user.uid);

      return user;
    } on FirebaseAuthException catch (e) {
      print('❌ FirebaseAuthException: ${e.code} - ${e.message}');

      switch (e.code) {
        case 'user-not-found':
          throw Exception('Aucun compte trouvé avec cet email');
        case 'wrong-password':
          throw Exception('Mot de passe incorrect');
        case 'invalid-email':
          throw Exception('Email invalide');
        case 'user-disabled':
          throw Exception('Ce compte a été désactivé');
        case 'too-many-requests':
          throw Exception('Trop de tentatives. Réessayez plus tard');
        case 'network-request-failed':
          throw Exception('Erreur réseau. Vérifiez votre connexion');
        default:
          throw Exception('Erreur de connexion: ${e.message}');
      }
    } catch (e) {
      print('❌ Erreur inattendue: $e');
      throw Exception('Une erreur est survenue: $e');
    }
  }

  // Inscription avec email et mot de passe
  Future<User> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      print('📝 Tentative d\'inscription avec: $email');

      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = result.user;

      if (user == null) {
        throw Exception('Erreur lors de l\'inscription');
      }

      // Mettre à jour le profil avec le nom
      await user.updateDisplayName(fullName);

      // Créer le document utilisateur dans Firestore
      await _createUserDocument(user, fullName);

      print('✅ Inscription réussie: ${user.email}');

      return user;
    } on FirebaseAuthException catch (e) {
      print('❌ FirebaseAuthException: ${e.code} - ${e.message}');

      switch (e.code) {
        case 'email-already-in-use':
          throw Exception('Cet email est déjà utilisé');
        case 'invalid-email':
          throw Exception('Email invalide');
        case 'weak-password':
          throw Exception('Le mot de passe est trop faible (min. 6 caractères)');
        case 'network-request-failed':
          throw Exception('Erreur réseau. Vérifiez votre connexion');
        default:
          throw Exception('Erreur d\'inscription: ${e.message}');
      }
    } catch (e) {
      print('❌ Erreur inattendue: $e');
      throw Exception('Une erreur est survenue: $e');
    }
  }

  // Connexion avec Google
  Future<User> signInWithGoogle() async {
    try {
      print('🔍 Démarrage de la connexion Google...');

      // Déclencher le flux d'authentification Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        print('⚠️ Connexion Google annulée par l\'utilisateur');
        throw Exception('Connexion annulée');
      }

      print('📧 Utilisateur Google sélectionné: ${googleUser.email}');

      // Obtenir les détails d'authentification
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Créer une nouvelle credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Se connecter avec les credentials
      final UserCredential result = await _auth.signInWithCredential(credential);

      final User? user = result.user;

      if (user == null) {
        throw Exception('Erreur lors de la connexion Google');
      }

      print('✅ Connexion Google réussie: ${user.email}');

      // Créer ou mettre à jour le document utilisateur
      await _createUserDocument(user, user.displayName ?? 'Utilisateur Google');

      return user;
    } on FirebaseAuthException catch (e) {
      print('❌ FirebaseAuthException Google: ${e.code} - ${e.message}');

      switch (e.code) {
        case 'account-exists-with-different-credential':
          throw Exception('Un compte existe déjà avec cet email');
        case 'invalid-credential':
          throw Exception('Identifiants invalides');
        case 'operation-not-allowed':
          throw Exception('Connexion Google non autorisée');
        case 'user-disabled':
          throw Exception('Ce compte a été désactivé');
        default:
          throw Exception('Erreur de connexion Google: ${e.message}');
      }
    } catch (e) {
      print('❌ Erreur Google inattendue: $e');

      if (e.toString().toLowerCase().contains('cancelled') ||
          e.toString().toLowerCase().contains('canceled')) {
        throw Exception('Connexion annulée');
      }

      throw Exception('Erreur de connexion Google: $e');
    }
  }

  // Déconnexion
  Future<void> signOut() async {
    try {
      print('👋 Déconnexion en cours...');

      await Future.wait([
        _auth.signOut(),
        _googleSignIn.signOut(),
      ]);

      print('✅ Déconnexion réussie');
    } catch (e) {
      print('❌ Erreur lors de la déconnexion: $e');
      throw Exception('Erreur lors de la déconnexion');
    }
  }

  // Réinitialisation du mot de passe
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      print('✅ Email de réinitialisation envoyé à: $email');
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          throw Exception('Aucun compte trouvé avec cet email');
        case 'invalid-email':
          throw Exception('Email invalide');
        default:
          throw Exception('Erreur: ${e.message}');
      }
    }
  }

  // Créer le document utilisateur dans Firestore
  Future<void> _createUserDocument(User user, String fullName) async {
    try {
      final userDoc = _firestore.collection('users').doc(user.uid);
      final docSnapshot = await userDoc.get();

      if (!docSnapshot.exists) {
        await userDoc.set({
          'uid': user.uid,
          'email': user.email,
          'fullName': fullName,
          'photoURL': user.photoURL,
          'role': 'student', // Par défaut
          'createdAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
        });
        print('✅ Document utilisateur créé dans Firestore');
      } else {
        await _updateLastLogin(user.uid);
      }
    } catch (e) {
      print('❌ Erreur création document utilisateur: $e');
    }
  }

  // Mettre à jour la dernière connexion
  Future<void> _updateLastLogin(String uid) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'lastLogin': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('⚠️ Erreur mise à jour lastLogin: $e');
    }
  }

  // Vérifier si l'utilisateur est admin
  Future<bool> isAdmin() async {
    try {
      final user = currentUser;
      if (user == null) return false;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      return doc.data()?['role'] == 'admin';
    } catch (e) {
      return false;
    }
  }

  // Vérifier si l'utilisateur est instructeur
  Future<bool> isInstructor() async {
    try {
      final user = currentUser;
      if (user == null) return false;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      final role = doc.data()?['role'];
      return role == 'instructor' || role == 'admin';
    } catch (e) {
      return false;
    }
  }
}