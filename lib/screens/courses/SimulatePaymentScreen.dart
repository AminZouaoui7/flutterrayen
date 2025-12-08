// lib/screens/checkout/simulate_payment_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/paymee_service.dart';

class SimulatePaymentScreen extends StatelessWidget {
  final String token;
  final String? courseId;

  const SimulatePaymentScreen({
    super.key,
    required this.token,
    this.courseId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulation de Paiement'),
        backgroundColor: Colors.orange,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.credit_card,
                size: 80,
                color: Colors.orange,
              ),
              const SizedBox(height: 20),
              const Text(
                'SIMULATION DE PAIEMENT',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Token: ${token.substring(0, 20)}...',
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 30),
              const Text(
                'Dans un environnement de production, vous verriez ici la page de paiement Paymee.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Column(
                  children: [
                    Text(
                      'Instructions de test:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text('1. Cliquez sur "Simuler paiement réussi"'),
                    Text('2. Le cours sera ajouté à votre compte'),
                    Text('3. Vous serez redirigé vers vos cours'),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
                    ),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 20),
                  ElevatedButton(
                    onPressed: () => _simulateSuccess(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
                    ),
                    child: const Text('Simuler paiement réussi'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _simulateSuccess(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && courseId != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('purchasedCourses')
          .doc(courseId)
          .set({
        'courseId': courseId,
        'purchasedAt': DateTime.now(),
        'status': 'completed',
        'amount': 0, // Simulation
        'paymentMethod': 'simulation',
      });
    }

    // Fermer toutes les écrans et aller aux cours
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/my-courses',
          (route) => false,
    );
  }
}