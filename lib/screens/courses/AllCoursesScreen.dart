// lib/screens/courses/AllCoursesScreen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/course_model.dart';
import '../../services/paymee_service.dart';
import 'CourseContentScreen.dart';

class AllCoursesScreen extends StatefulWidget {
  const AllCoursesScreen({super.key});

  @override
  State<AllCoursesScreen> createState() => _AllCoursesScreenState();
}

class _AllCoursesScreenState extends State<AllCoursesScreen>
    with WidgetsBindingObserver {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final PaymeeService _paymee = PaymeeService();

  // Variables pour la recherche
  String _searchQuery = '';
  List<Course> _allCourses = [];
  List<Course> _filteredCourses = [];

  // Variables de catégorie
  String _selectedCategory = 'Toutes';
  final List<String> _categories = [
    'Toutes',
    'Développement',
    'Design',
    'Business',
    'Marketing'
  ];

  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Vérifier les paiements en attente au démarrage
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPendingPayments();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Lorsque l'application revient au premier plan, vérifier les paiements
      _handlePaymentReturn();
    }
  }

  // ===============================
  // 👉 Fonction de paiement principale
  // ===============================
  Future<void> _payForCourse(BuildContext context, Course course) async {
    final user = _auth.currentUser;

    if (user == null) {
      _showErrorDialog(
        context,
        "Connexion requise",
        "Veuillez vous connecter pour acheter ce cours.",
      );
      return;
    }

    try {
      // Afficher un dialogue de confirmation
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Confirmer l'achat"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                course.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Formateur: ${course.teacherName ?? 'Inconnu'}",
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Prix:",
                    style: TextStyle(fontSize: 14),
                  ),
                  Text(
                    "${course.price?.toStringAsFixed(2) ?? '0.00'} TND",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (!_paymee.isConfigured())
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info, color: Colors.orange, size: 16),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          "Mode simulation activé",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Annuler"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
              ),
              child: Text(
                _paymee.isConfigured() ? "Procéder au paiement" : "Simuler l'achat",
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      // Afficher un indicateur de chargement
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Créer les paramètres de paiement
      final params = InitiatePaymentParams(
        courses: [course],
        totalAmount: course.price ?? 0,
        userEmail: user.email ?? "test@example.com",
        userName: user.displayName ?? "Utilisateur",
        userId: user.uid,
      );

      // Initialiser le paiement
      final result = await _paymee.initiatePayment(params);

      // Fermer l'indicateur de chargement
      if (!mounted) return;
      Navigator.pop(context);

      // Vérifier si c'est un paiement simulé
      if (result.paymentUrl.contains('/simulate') || !_paymee.isConfigured()) {
        // Mode simulation
        await _handleSimulatedPayment(context, course, result.token);
      } else {
        // Mode réel Paymee - ENREGISTRER D'ABORD LE PAIEMENT
        await _handleRealPaymentSuccess(
            result.token, result.paymentId, course, course.price ?? 0);
        // PUIS rediriger vers Paymee
        await _handleRealPayment(context, result);
      }
    } catch (e) {
      // Fermer l'indicateur de chargement
      if (mounted) Navigator.pop(context);

      _showErrorDialog(
        context,
        "Erreur de paiement",
        "Une erreur s'est produite: ${e.toString().replaceAll('Exception:', '')}",
      );
    }
  }

  // ===============================
  // 👉 Gestion des paiements réels Paymee
  // ===============================
  Future<void> _handleRealPaymentSuccess(
      String token, String paymentId, Course course, double amount) async {
    final user = _auth.currentUser;

    if (user != null) {
      try {
        // Créer une référence de paiement dans la collection 'payments'
        final paymentRef = _firestore.collection('payments').doc();
        final newPaymentId = paymentRef.id; // Utiliser l'ID généré automatiquement

        // Préparer les données du paiement
        final paymentData = {
          'id': newPaymentId,
          'userId': user.uid,
          'userEmail': user.email ?? 'rayen@gmail.com',
          'courseIds': [course.id],
          'courseTitles': [course.title],
          'amount': amount,
          'originalAmount': amount,
          'currency': 'TND',
          'status': 'pending',
          'providerRef': token,
          'orderId': paymentId,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'paymentMethod': 'paymee',
          'provider': 'paymee',
        };

        // Enregistrer dans la collection 'payments'
        await paymentRef.set(paymentData);

        // Enregistrer dans la collection de l'utilisateur (pending)
        await _firestore
            .collection("users")
            .doc(user.uid)
            .collection("pendingPayments")
            .doc(newPaymentId)
            .set({
          'id': newPaymentId,
          'courseId': course.id,
          'courseTitle': course.title,
          'paymentId': newPaymentId,
          'orderId': paymentId,
          'createdAt': FieldValue.serverTimestamp(),
          'amount': amount,
          'status': 'pending',
          'token': token,
          'userId': user.uid,
          'userEmail': user.email,
        });

        print('✅ Paiement Paymee enregistré avec ID: $newPaymentId');
        print('🔗 Token Paymee: $token');
        print('📦 Order ID: $paymentId');
        print('💰 Montant: $amount TND');
      } catch (e) {
        print('❌ Erreur d\'enregistrement du paiement Paymee: $e');
        if (mounted) {
          _showErrorDialog(
            context,
            "Erreur d'enregistrement",
            "Le paiement a été initié mais n'a pas pu être enregistré. Contactez le support.",
          );
        }
      }
    } else {
      print('❌ Utilisateur non connecté lors de l\'enregistrement du paiement');
    }
  }

  // ===============================
  // 👉 Gestion des paiements simulés
  // ===============================
  Future<void> _handleSimulatedPayment(
      BuildContext context, Course course, String token) async {
    final user = _auth.currentUser;

    if (user != null) {
      try {
        // Créer une référence de paiement dans la collection 'payments'
        final paymentRef = _firestore.collection('payments').doc();
        final paymentId = paymentRef.id;

        // Préparer les données du paiement
        final paymentData = {
          'id': paymentId,
          'userId': user.uid,
          'userEmail': user.email ?? 'rayen@gmail.com',
          'courseIds': [course.id],
          'courseTitles': [course.title],
          'amount': course.price ?? 0,
          'originalAmount': course.price ?? 0,
          'currency': 'TND',
          'status': 'completed',
          'providerRef': token,
          'orderId': 'SIM_${DateTime.now().millisecondsSinceEpoch}',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'paymentMethod': 'simulation',
          'provider': 'simulation',
          'transactionId': 'TXN_SIM_${DateTime.now().millisecondsSinceEpoch}',
        };

        // Enregistrer dans la collection 'payments'
        await paymentRef.set(paymentData);

        // Enregistrer dans la collection de l'utilisateur
        await _firestore
            .collection("users")
            .doc(user.uid)
            .collection("purchasedCourses")
            .doc(course.id)
            .set({
          'courseId': course.id,
          'courseTitle': course.title,
          'paymentId': paymentId,
          'purchasedAt': FieldValue.serverTimestamp(),
          'amount': course.price ?? 0,
          'status': 'completed',
          'paymentMethod': 'simulation',
          'transactionId': token,
          'userId': user.uid,
        }, SetOptions(merge: true));

        print('✅ Paiement simulé enregistré avec ID: $paymentId');

        // Afficher un message de succès
        if (!mounted) return;

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text("Paiement réussi !"),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  "Le paiement a été enregistré avec succès.",
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  "Cours: ${course.title}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  "Montant: ${course.price?.toStringAsFixed(2) ?? '0.00'} TND",
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "ID du paiement: ${paymentId.substring(0, 8)}...",
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Mode: Simulation",
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Fermer"),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  // Rediriger vers le cours
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CourseContentScreen(courseId: course.id),
                    ),
                  );
                },
                child: const Text("Accéder au cours"),
              ),
            ],
          ),
        );
      } catch (e) {
        print('❌ Erreur d\'enregistrement du paiement simulé: $e');
        if (mounted) {
          _showErrorDialog(
            context,
            "Erreur d'enregistrement",
            "Le paiement a été simulé mais n'a pas pu être enregistré: $e",
          );
        }
      }
    } else {
      if (mounted) {
        _showErrorDialog(
          context,
          "Erreur d'authentification",
          "Utilisateur non connecté",
        );
      }
    }
  }

  // ===============================
  // 👉 Redirection vers Paymee
  // ===============================
  Future<void> _handleRealPayment(
      BuildContext context, InitiatePaymentResult result) async {
    try {
      final url = Uri.parse(result.paymentUrl);
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw Exception("Impossible d'ouvrir la page de paiement.");
      }

      // Afficher un message d'information
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Redirection vers Paymee..."),
          backgroundColor: Colors.blueAccent,
          duration: Duration(seconds: 5),

        ),
      );
    } catch (e) {
      if (mounted) {
        _showErrorDialog(
          context,
          "Erreur de redirection",
          "Impossible d'ouvrir la page de paiement: $e",
        );
      }
    }
  }

  // ===============================
  // 👉 Vérification des paiements en attente
  // ===============================
  Future<void> _checkPendingPayments() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final pendingPayments = await _firestore
          .collection("users")
          .doc(user.uid)
          .collection("pendingPayments")
          .where("status", isEqualTo: "pending")
          .limit(10)
          .get();

      print('🔍 Vérification de ${pendingPayments.docs.length} paiements en attente');

      for (final doc in pendingPayments.docs) {
        final data = doc.data();
        final token = data["token"];
        final paymentId = data["paymentId"];
        final courseId = data["courseId"];
        final orderId = data["orderId"];

        if (token != null && paymentId != null) {
          print('🔎 Vérification du paiement: $paymentId (token: ${token.substring(0, 10)}...)');

          final status = await _paymee.checkPaymentStatus(token);

          if (status.success) {
            print('✅ Paiement $paymentId complété avec succès');

            // Mettre à jour le statut dans pendingPayments
            await doc.reference.update({
              "status": "completed",
              "completedAt": FieldValue.serverTimestamp(),
              "transactionId": status.transactionId ?? 'TXN_${DateTime.now().millisecondsSinceEpoch}',
              "updatedAt": FieldValue.serverTimestamp(),
            });

            // Mettre à jour dans la collection 'payments'
            await _firestore.collection('payments').doc(paymentId).update({
              'status': 'completed',
              'updatedAt': FieldValue.serverTimestamp(),
              'transactionId': status.transactionId ?? 'TXN_${DateTime.now().millisecondsSinceEpoch}',
              'paymentDate': status.paymentDate ?? FieldValue.serverTimestamp(),
              'provider': 'paymee',
            });

            // Ajouter le cours à purchasedCourses
            if (courseId != null) {
              await _firestore
                  .collection("users")
                  .doc(user.uid)
                  .collection("purchasedCourses")
                  .doc(courseId)
                  .set({
                "courseId": courseId,
                "courseTitle": data["courseTitle"] ?? "Cours",
                "paymentId": paymentId,
                "orderId": orderId,
                "purchasedAt": FieldValue.serverTimestamp(),
                "amount": data["amount"] ?? 0,
                "status": "completed",
                "paymentMethod": "paymee",
                "transactionId": status.transactionId ?? 'TXN_${DateTime.now().millisecondsSinceEpoch}',
                "userId": user.uid,
              }, SetOptions(merge: true));
            }

            // Supprimer de pendingPayments après un délai
            await Future.delayed(const Duration(seconds: 2));
            await doc.reference.delete();

          } else {
            print('⚠️ Paiement $paymentId toujours en attente');

            // Vérifier si le paiement est en attente depuis trop longtemps (5 minutes)
            final createdAt = data["createdAt"];
            if (createdAt != null && createdAt is Timestamp) {
              final now = DateTime.now();
              final createdTime = createdAt.toDate();
              final diff = now.difference(createdTime);

              if (diff.inMinutes > 5) {
                // Marquer comme expiré
                await doc.reference.update({
                  "status": "expired",
                  "updatedAt": FieldValue.serverTimestamp(),
                });

                await _firestore.collection('payments').doc(paymentId).update({
                  'status': 'expired',
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                print('⏰ Paiement $paymentId marqué comme expiré');
              }
            }
          }
        }
      }
    } catch (e) {
      print('❌ Erreur lors de la vérification des paiements: $e');
    }
  }

  // ===============================
  // 👉 Gestion du retour de Paymee
  // ===============================
  Future<void> _handlePaymentReturn() async {
    final user = _auth.currentUser;
    if (user == null) return;

    // Afficher un indicateur de chargement
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text("Vérification du paiement..."),
          ],
        ),
      ),
    );

    // Vérifier les paiements en attente
    await _checkPendingPayments();

    // Fermer l'indicateur
    if (mounted) Navigator.pop(context);

    // Afficher un message à l'utilisateur
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Vérification des paiements terminée"),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  // ===============================
  // 👉 Affichage des erreurs
  // ===============================
  void _showErrorDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  // ===============================
  // 👉 Widget de recherche
  // ===============================
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          decoration: InputDecoration(
            hintText: "Rechercher un cours...",
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 16,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
              icon: const Icon(Icons.clear, color: Colors.grey),
              onPressed: () {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  setState(() {
                    _searchQuery = '';
                    _applyFilters();
                  });
                });
              },
            )
                : null,
          ),
          onChanged: (value) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              setState(() {
                _searchQuery = value;
                _applyFilters();
              });
            });
          },
        ),
      ),
    );
  }

  // ===============================
  // 👉 Widget de filtre de catégorie
  // ===============================
  Widget _buildCategoryChips() {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category;

          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (selected) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  setState(() {
                    _selectedCategory = selected ? category : 'Toutes';
                    _applyFilters();
                  });
                });
              },
              selectedColor: Colors.blueAccent,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[700],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
          );
        },
      ),
    );
  }

  void _applyFilters() {
    _filteredCourses = _allCourses.where((course) {
      // Filtre par catégorie - Vérifier si course.category existe
      final categoryMatch = _selectedCategory == 'Toutes' ||
          ((course.category?.toLowerCase() ?? '').contains(
              _selectedCategory.toLowerCase().split(' ')[0]) ??
              false);

      // Filtre par recherche
      final searchMatch = _searchQuery.isEmpty ||
          course.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (course.description ?? '')
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          (course.teacherName ?? '')
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());

      return categoryMatch && searchMatch;
    }).toList();
  }

  // ===============================
  // 👉 Widget de carte de cours
  // ===============================
  Widget _buildCourseCard(Course course) {
    // Format de durée
    String formatDuration() {
      if (course.duration == null) return "Variable";
      final hours = course.duration! ~/ 60;
      final minutes = course.duration! % 60;
      if (hours > 0) {
        return minutes > 0 ? '${hours}h ${minutes}min' : '${hours}h';
      }
      return '${minutes}min';
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CourseContentScreen(courseId: course.id),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image ou placeholder
            Container(
              height: 160,
              decoration: BoxDecoration(
                color: Colors.blueAccent.withOpacity(0.1),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                // Utiliser thumbnailUrl du modèle
                image: course.thumbnailUrl != null &&
                    course.thumbnailUrl!.isNotEmpty
                    ? DecorationImage(
                  image: NetworkImage(course.thumbnailUrl!),
                  fit: BoxFit.cover,
                )
                    : null,
              ),
              child: course.thumbnailUrl == null ||
                  course.thumbnailUrl!.isEmpty
                  ? Center(
                child: Icon(
                  Icons.play_circle_filled,
                  size: 64,
                  color: Colors.blueAccent.withOpacity(0.6),
                ),
              )
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre du cours
                  Text(
                    course.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  // Formateur
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          course.teacherName ?? "Formateur",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Durée et difficulté
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formatDuration(),
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.school_outlined,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        course.level.name,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Note et prix
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Note
                      Row(
                        children: [
                          Icon(
                            Icons.star,
                            color: Colors.orange[400],
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "${course.rating ?? 0}",
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "(${course.reviewsCount ?? 0})",
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      // Prix
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blueAccent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          course.price != null && course.price! > 0
                              ? "${course.price!.toStringAsFixed(2)} TND"
                              : "Gratuit",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blueAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Bouton d'achat
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _payForCourse(context, course),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "Acheter ce cours",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Tous les cours",
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _checkPendingPayments();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Vérification des paiements..."),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            tooltip: "Vérifier les paiements",
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildCategoryChips(),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection("courses").snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.school_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "Aucun cours disponible",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Convertir les documents en cours
                final courses = snapshot.data!.docs
                    .map((doc) => Course.fromFirestore(doc))
                    .toList();

                // Initialiser une seule fois
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!_isInitialized) {
                    setState(() {
                      _allCourses = courses;
                      _filteredCourses = courses;
                      _isInitialized = true;
                    });
                  }
                });

                // Utiliser la liste filtrée
                final displayedCourses =
                _isInitialized ? _filteredCourses : courses;

                return RefreshIndicator(
                  onRefresh: () async {
                    setState(() {
                      _isInitialized = false;
                    });
                    await _checkPendingPayments();
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: displayedCourses.length,
                    itemBuilder: (context, index) {
                      final course = displayedCourses[index];
                      return _buildCourseCard(course);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}