import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rayen/screens/auth/login_screen.dart';
import 'package:rayen/screens/home/dashboard_screen.dart';
import 'package:rayen/screens/home/home_screen.dart';

import 'main.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({Key? key}) : super(key: key);

  Future<String> _getUserRole(String uid) async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    return doc.data()?['role'] ?? 'user';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // 🔵 Chargement
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 🔴 Non connecté → Login
        if (!snapshot.hasData) return const LoginScreen();

        // 🟢 Connecté → récupérer rôle
        final user = snapshot.data!;
        return FutureBuilder<String>(
          future: _getUserRole(user.uid),
          builder: (context, roleSnapshot) {
            if (!roleSnapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return MainApp(role: roleSnapshot.data!);
          },
        );
      },
    );
  }
}
