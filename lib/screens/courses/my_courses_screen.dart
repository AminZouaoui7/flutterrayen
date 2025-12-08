import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/course_model.dart';
import '../courses/CourseContentScreen.dart';

class MyCoursesScreen extends StatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  State<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends State<MyCoursesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.account_circle_outlined,
                size: 80,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 20),
              const Text(
                "Veuillez vous connecter",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                "Connectez-vous pour voir vos cours achetés",
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Mes Cours"),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection("payments")
            .where("userId", isEqualTo: user.uid)
            .where("status", whereIn: ["completed", "paid"]) // Essayer différents statuts
            .orderBy("createdAt", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            // DEBUG: Afficher le nombre de documents pour le débogage
            print('DEBUG: Aucun paiement trouvé pour userId: ${user.uid}');
            print('DEBUG: Collection: payments, Query: userId = ${user.uid}, status in ["completed", "paid"]');
            return _buildEmptyState(); // REMOVED context parameter
          }

          final payments = snapshot.data!.docs;
          print('DEBUG: ${payments.length} paiements trouvés');

          // DEBUG: Afficher le contenu des paiements
          for (var payment in payments) {
            print('DEBUG: Payment ID: ${payment.id}');
            print('DEBUG: Payment Data: ${payment.data()}');
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: payments.length,
            itemBuilder: (context, index) {
              final payment = payments[index];
              final paymentData = payment.data() as Map<String, dynamic>;

              // Essayer différents noms de champs pour les IDs de cours
              final courseIds = _extractCourseIds(paymentData);
              final paymentId = payment.id;
              final orderId = paymentData['orderId'] ?? paymentData['id'] ?? '';
              final purchasedAt = paymentData['createdAt'] as Timestamp?;
              final amount = paymentData['amount']?.toDouble() ?? 0.0;
              final status = paymentData['status'] ?? 'unknown';
              final paymentMethod = paymentData['paymentMethod'] ?? '';

              print('DEBUG: Payment $index - courseIds: $courseIds');

              // Si pas de courseIds, afficher juste le paiement
              if (courseIds.isEmpty) {
                return _buildPaymentCard(
                  paymentId: paymentId,
                  orderId: orderId,
                  amount: amount,
                  status: status,
                  paymentMethod: paymentMethod,
                  purchasedAt: purchasedAt,
                ); // REMOVED context parameter
              }

              // Charger les cours associés
              return FutureBuilder<List<Course>>(
                future: _getCoursesByIds(courseIds),
                builder: (context, coursesSnapshot) {
                  if (coursesSnapshot.connectionState == ConnectionState.waiting) {
                    return _buildCourseSkeleton();
                  }

                  if (!coursesSnapshot.hasData || coursesSnapshot.data!.isEmpty) {
                    return _buildPaymentCard(
                      paymentId: paymentId,
                      orderId: orderId,
                      amount: amount,
                      status: status,
                      paymentMethod: paymentMethod,
                      purchasedAt: purchasedAt,
                    ); // REMOVED context parameter
                  }

                  final courses = coursesSnapshot.data!;

                  // Si un seul cours dans le paiement
                  if (courses.length == 1) {
                    return _buildCourseCard(
                      course: courses[0],
                      paymentId: paymentId,
                      orderId: orderId,
                      purchasedAt: purchasedAt,
                      amount: amount,
                      status: status,
                      paymentMethod: paymentMethod,
                    ); // REMOVED context parameter
                  }

                  // Si plusieurs cours dans un même paiement
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPaymentHeader(
                        paymentId: paymentId,
                        orderId: orderId,
                        amount: amount,
                        status: status,
                        purchasedAt: purchasedAt,
                      ),
                      const SizedBox(height: 8),
                      ...courses.map((course) => _buildCourseCard(
                        course: course,
                        paymentId: paymentId,
                        orderId: orderId,
                        purchasedAt: purchasedAt,
                        amount: amount / courses.length,
                        status: status,
                        paymentMethod: paymentMethod,
                        isMultiCourse: true,
                      )), // REMOVED context parameter
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  // Méthode pour extraire les IDs de cours de différentes façons
  List<String> _extractCourseIds(Map<String, dynamic> paymentData) {
    final List<String> courseIds = [];

    // Essayer différents formats de courseIds
    if (paymentData['courseIds'] != null) {
      if (paymentData['courseIds'] is List) {
        final List<dynamic> ids = paymentData['courseIds'];
        courseIds.addAll(ids.whereType<String>().toList());
      }
    }

    // Vérifier s'il y a un champ 'courseId' (au singulier)
    if (paymentData['courseId'] != null && paymentData['courseId'] is String) {
      courseIds.add(paymentData['courseId']);
    }

    // DEBUG
    if (courseIds.isEmpty) {
      print('DEBUG: Aucun courseId trouvé dans: $paymentData');
      print('DEBUG: Champs disponibles: ${paymentData.keys.toList()}');

      // Vérifier les champs qui pourraient contenir un ID de cours
      for (var key in paymentData.keys) {
        print('DEBUG: $key: ${paymentData[key]} (type: ${paymentData[key].runtimeType})');
      }
    }

    return courseIds;
  }

  Future<List<Course>> _getCoursesByIds(List<String> courseIds) async {
    if (courseIds.isEmpty) return [];

    try {
      final futures = courseIds.map((id) => _firestore.collection("courses").doc(id).get());
      final results = await Future.wait(futures);

      return results
          .where((doc) => doc.exists)
          .map((doc) => Course.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('ERROR: Erreur lors du chargement des cours: $e');
      return [];
    }
  }

  Widget _buildEmptyState() { // REMOVED BuildContext parameter
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school_outlined,
              size: 100,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 24),
            const Text(
              "Aucun cours acheté",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              "Explorez notre catalogue et commencez votre apprentissage !",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 200,
              child: ElevatedButton(
                onPressed: () {
                  // Retour à l'écran des cours
                  // Note: This will need to be handled differently since we don't have context here
                  // You might need to use a callback or other approach
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "Explorer les cours",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Bouton de débogage
            TextButton(
              onPressed: () {
                _debugFirestoreData();
              },
              child: const Text(
                "Déboguer (console)",
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseSkeleton() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 90,
            height: 70,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  height: 16,
                  color: Colors.grey[200],
                  margin: const EdgeInsets.only(bottom: 8),
                ),
                Container(
                  width: 120,
                  height: 12,
                  color: Colors.grey[200],
                  margin: const EdgeInsets.only(bottom: 8),
                ),
                Container(
                  width: 80,
                  height: 12,
                  color: Colors.grey[200],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentHeader({
    required String paymentId,
    required String orderId,
    required double amount,
    required String status,
    required Timestamp? purchasedAt,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getStatusColor(status).withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _getStatusColor(status).withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Commande: ${orderId.isNotEmpty ? orderId.substring(0, 8) : paymentId.substring(0, 8)}...",
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "$amount TND",
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _getStatusColor(status),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _getStatusText(status),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard({
    required String paymentId,
    required String orderId,
    required double amount,
    required String status,
    required String paymentMethod,
    required Timestamp? purchasedAt,
  }) { // REMOVED BuildContext parameter
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: _getStatusColor(status).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _getStatusColor(status).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _getPaymentMethodIcon(paymentMethod),
                  color: _getStatusColor(status),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Paiement #${paymentId.substring(0, 8)}...",
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "$amount TND",
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getStatusColor(status),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getStatusText(status),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          if (purchasedAt != null) ...[
            const SizedBox(height: 12),
            Divider(color: Colors.grey[200], height: 1),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Payé le ${_formatDate(purchasedAt.toDate())}",
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  "Méthode: ${paymentMethod.isNotEmpty ? paymentMethod : 'Inconnue'}",
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            "⚠️ Aucun cours associé à ce paiement",
            style: TextStyle(
              fontSize: 12,
              color: Colors.orange[700],
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCourseCard({
    required Course course,
    required String paymentId,
    required String orderId,
    required Timestamp? purchasedAt,
    required double amount,
    required String status,
    required String paymentMethod,
    bool isMultiCourse = false,
  }) { // REMOVED BuildContext parameter
    return GestureDetector(
      onTap: () {
        // Note: Since we don't have context here, you'll need to handle navigation differently
        // You might want to use a callback or other approach
      },
      child: Container(
        margin: EdgeInsets.only(bottom: isMultiCourse ? 8 : 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: _getStatusColor(status).withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image du cours
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(10),
                image: course.thumbnailUrl != null && course.thumbnailUrl!.isNotEmpty
                    ? DecorationImage(
                  image: NetworkImage(course.thumbnailUrl!),
                  fit: BoxFit.cover,
                )
                    : null,
              ),
              child: course.thumbnailUrl == null || course.thumbnailUrl!.isEmpty
                  ? Icon(
                Icons.school_outlined,
                size: 40,
                color: Colors.grey[400],
              )
                  : null,
            ),

            const SizedBox(width: 12),

            // Informations du cours
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre du cours
                  Text(
                    course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Formateur
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 14,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          course.teacherName ?? "Formateur",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Prix et statut
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Prix
                      Text(
                        "${course.price?.toStringAsFixed(2) ?? '0.00'} TND",
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),

                      // Badge d'accès
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getStatusColor(status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _getStatusColor(status).withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _getStatusIcon(status),
                              size: 12,
                              color: _getStatusColor(status),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _getStatusText(status),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _getStatusColor(status),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Informations additionnelles
                  if (!isMultiCourse && purchasedAt != null) ...[
                    const SizedBox(height: 8),
                    Divider(color: Colors.grey[200], height: 1),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Payé le ${_formatDate(purchasedAt.toDate())}",
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                        Text(
                          "Méthode: ${paymentMethod.isNotEmpty ? paymentMethod : 'Inconnue'}",
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ],

                  if (isMultiCourse) ...[
                    const SizedBox(height: 8),
                    Divider(color: Colors.grey[200], height: 1),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.receipt_outlined,
                          size: 12,
                          color: Colors.grey[500],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "Partie d'un achat groupé",
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'paid':
      case 'success':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'failed':
      case 'cancelled':
        return Colors.red;
      case 'simulation':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return 'Payé';
      case 'paid':
        return 'Payé';
      case 'success':
        return 'Succès';
      case 'pending':
        return 'En attente';
      case 'failed':
        return 'Échoué';
      case 'cancelled':
        return 'Annulé';
      case 'simulation':
        return 'Simulation';
      default:
        return status;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'paid':
      case 'success':
        return Icons.check_circle;
      case 'pending':
        return Icons.access_time;
      case 'failed':
      case 'cancelled':
        return Icons.error_outline;
      case 'simulation':
        return Icons.computer;
      default:
        return Icons.info_outline;
    }
  }

  IconData _getPaymentMethodIcon(String method) {
    switch (method.toLowerCase()) {
      case 'paymee':
        return Icons.payment;
      case 'simulation':
        return Icons.computer;
      case 'carte':
        return Icons.credit_card;
      default:
        return Icons.payment;
    }
  }

  // Méthode de débogage
  Future<void> _debugFirestoreData() async {
    final user = _auth.currentUser;
    if (user == null) return;

    print('=== DEBUG FIREBASE DATA ===');
    print('User ID: ${user.uid}');
    print('User Email: ${user.email}');

    try {
      // 1. Vérifier les paiements
      final payments = await _firestore
          .collection("payments")
          .where("userId", isEqualTo: user.uid)
          .get();

      print('\n=== PAYMENTS (${payments.docs.length}) ===');
      for (var doc in payments.docs) {
        print('Payment ID: ${doc.id}');
        print('Data: ${doc.data()}');
        print('---');
      }

      // 2. Vérifier les cours
      final courses = await _firestore.collection("courses").limit(5).get();
      print('\n=== COURSES (premiers 5) ===');
      for (var doc in courses.docs) {
        print('Course ID: ${doc.id}');
        print('Title: ${doc.data()['title']}');
      }

      // 3. Vérifier si user a des purchasedCourses
      final purchased = await _firestore
          .collection("users")
          .doc(user.uid)
          .collection("purchasedCourses")
          .get();

      print('\n=== PURCHASED COURSES (${purchased.docs.length}) ===');
      for (var doc in purchased.docs) {
        print('Doc ID: ${doc.id}');
        print('Data: ${doc.data()}');
      }

      print('\n=== END DEBUG ===');
    } catch (e) {
      print('DEBUG ERROR: $e');
    }
  }
}