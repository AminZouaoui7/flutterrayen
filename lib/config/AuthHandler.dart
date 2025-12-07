import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../screens/home/dashboard_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/auth/login_screen.dart';

class AuthHandler extends StatelessWidget {
  const AuthHandler({super.key});

  // Récupérer le rôle de l'utilisateur depuis Firestore
  Future<String> _getUserRole(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null && doc['role'] != null) {
        return doc['role'] as String;
      }
    } catch (e) {
      print('Erreur lors de la récupération du rôle: $e');
    }
    return 'user'; // rôle par défaut si erreur
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // En attente de la connexion
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Utilisateur NON connecté
        if (!snapshot.hasData || snapshot.data == null) {
          return const LoginScreen();
        }

        // Utilisateur connecté → récupérer le rôle
        final user = snapshot.data!;
        return FutureBuilder<String>(
          future: _getUserRole(user.uid),
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final role = roleSnapshot.data ?? 'user';

            // Navigation selon le rôle
            if (role == 'admin') {
              return const DashboardScreen(); // écran admin
            } else {
              return HomeScreen(); // écran utilisateur normal
            }
          },
        );
      },
    );
  }
}
