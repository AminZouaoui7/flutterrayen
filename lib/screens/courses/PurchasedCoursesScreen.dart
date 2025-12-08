import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/course_model.dart';
import '../courses/CourseContentScreen.dart';

class PurchasedCoursesScreen extends StatefulWidget {
  const PurchasedCoursesScreen({Key? key}) : super(key: key);

  @override
  State<PurchasedCoursesScreen> createState() => _PurchasedCoursesScreenState();
}

class _PurchasedCoursesScreenState extends State<PurchasedCoursesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isLoading = false;
  String? _errorMessage;

  // Filter states
  String _filterStatus = 'all'; // 'all', 'in_progress', 'completed'

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return _buildLoginRequiredState();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Mes Cours'),
        centerTitle: true,
        backgroundColor: const Color(0xFF2196F3),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.white),
            onPressed: _showFilterDialog,
            tooltip: 'Filtrer',
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => _loadData(),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _buildUserContent(context, user),
    );
  }

  Widget _buildUserContent(BuildContext context, User user) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF2196F3),
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('purchases')
          .where('userId', isEqualTo: user.uid)
      // REMOVED: .orderBy('purchaseDate', descending: true) - Temporarily removed to avoid index error
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF2196F3),
            ),
          );
        }

        if (snapshot.hasError) {
          final error = snapshot.error.toString();
          if (error.contains('index')) {
            // Show special message for index error
            return _buildIndexErrorState(context, user);
          }
          return _buildErrorState(error);
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(context);
        }

        final purchases = snapshot.data!.docs;
        print('DEBUG: ${purchases.length} achats trouvés');

        // Sort manually since we can't use orderBy due to index error
        purchases.sort((a, b) {
          final dateA = a['purchaseDate'] as Timestamp?;
          final dateB = b['purchaseDate'] as Timestamp?;
          if (dateA == null && dateB == null) return 0;
          if (dateA == null) return 1;
          if (dateB == null) return -1;
          return dateB.compareTo(dateA); // Descending
        });

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Filtre actif
            if (_filterStatus != 'all')
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _getFilterColor(_filterStatus).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _getFilterColor(_filterStatus)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _getFilterText(_filterStatus),
                      style: TextStyle(
                        color: _getFilterColor(_filterStatus),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, size: 18, color: _getFilterColor(_filterStatus)),
                      onPressed: () {
                        setState(() {
                          _filterStatus = 'all';
                        });
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),

            // Liste des cours
            ...purchases.map((purchase) {
              final courseId = purchase['courseId'] as String?;
              if (courseId == null) return const SizedBox.shrink();

              return FutureBuilder<DocumentSnapshot>(
                future: _firestore.collection('courses').doc(courseId).get(),
                builder: (context, courseSnapshot) {
                  if (courseSnapshot.connectionState == ConnectionState.waiting) {
                    return _buildCourseSkeleton();
                  }

                  if (!courseSnapshot.hasData || !courseSnapshot.data!.exists) {
                    return _buildMissingCourseCard(purchase);
                  }

                  try {
                    final course = Course.fromFirestore(courseSnapshot.data!);
                    return _buildCourseCard(
                      context,
                      course: course,
                      purchaseId: purchase.id,
                      purchaseDate: purchase['purchaseDate'] as Timestamp?,
                    );
                  } catch (e) {
                    print('ERROR: Error parsing course: $e');
                    return _buildMissingCourseCard(purchase);
                  }
                },
              );
            }).toList(),

            // Information sur le nombre de cours
            Container(
              margin: const EdgeInsets.only(top: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.info_outline, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    '${purchases.length} cours achetés',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildIndexErrorState(BuildContext context, User user) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.build, size: 80, color: Colors.orange),
            const SizedBox(height: 20),
            const Text(
              "Index Firebase requis",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              "Cette requête nécessite la création d'un index dans Firebase.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                _loadDataWithoutOrderBy(user.uid);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: const Text('Charger sans tri (solution temporaire)'),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () {
                _createIndexDialog(context);
              },
              child: const Text('Voir comment créer l\'index'),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () {
                setState(() {
                  _errorMessage = null;
                  _isLoading = false;
                });
              },
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.red),
            const SizedBox(height: 20),
            const Text(
              "Erreur de chargement",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _errorMessage = null;
                  _isLoading = false;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2196F3),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoginRequiredState() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes Cours'),
        backgroundColor: const Color(0xFF2196F3),
      ),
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
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                // Navigate to login screen
                // Navigator.pushNamed(context, '/login');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2196F3),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: const Text('Se connecter'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseCard(
      BuildContext context, {
        required Course course,
        required String purchaseId,
        required Timestamp? purchaseDate,
      }) {
    return FutureBuilder<double>(
      future: _getCourseProgress(course.id),
      builder: (context, progressSnapshot) {
        final progress = progressSnapshot.data ?? 0.0;
        final isCompleted = progress >= 1.0;

        // Apply filter
        if (_filterStatus == 'in_progress' && isCompleted) return const SizedBox.shrink();
        if (_filterStatus == 'completed' && !isCompleted) return const SizedBox.shrink();

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CourseContentScreen(courseId: course.id),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Course thumbnail
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                      child: Container(
                        height: 180,
                        width: double.infinity,
                        color: Colors.blue.shade50,
                        child: course.thumbnailUrl != null && course.thumbnailUrl!.isNotEmpty
                            ? Image.network(
                          course.thumbnailUrl!,
                          fit: BoxFit.cover,
                        )
                            : Center(
                          child: Icon(
                            Icons.school,
                            size: 60,
                            color: Colors.blue.shade200,
                          ),
                        ),
                      ),
                    ),

                    // Progress/Status badge
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isCompleted ? Colors.green : const Color(0xFF2196F3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isCompleted ? 'Terminé' : 'En cours',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                    // Purchase date
                    if (purchaseDate != null)
                      Positioned(
                        bottom: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Acheté le ${_formatDate(purchaseDate.toDate())}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                // Course info
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Course title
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

                      // Instructor
                      Row(
                        children: [
                          Icon(Icons.person_outline, size: 16, color: Colors.grey.shade600),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              course.teacherName ?? 'Formateur',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Progress bar
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Progression',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              Text(
                                '${(progress * 100).toInt()}%',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2196F3),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isCompleted ? Colors.green : const Color(0xFF2196F3),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Continue button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CourseContentScreen(courseId: course.id),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2196F3),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            isCompleted ? 'Revoir le cours' : 'Continuer',
                            style: const TextStyle(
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
      },
    );
  }

  Widget _buildMissingCourseCard(DocumentSnapshot purchase) {
    final purchaseDate = purchase['purchaseDate'] as Timestamp?;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.orange.shade200, width: 1),
      ),
      color: Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.warning_amber,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cours non disponible',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${purchase['courseId'] ?? 'Inconnu'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Le cours associé à cet achat n\'est plus disponible ou a été supprimé.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey,
              ),
            ),
            if (purchaseDate != null) ...[
              const SizedBox(height: 8),
              Text(
                'Acheté le ${_formatDate(purchaseDate.toDate())}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCourseSkeleton() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 20,
                  width: double.infinity,
                  color: Colors.grey.shade200,
                  margin: const EdgeInsets.only(bottom: 8),
                ),
                Container(
                  height: 16,
                  width: 120,
                  color: Colors.grey.shade200,
                  margin: const EdgeInsets.only(bottom: 16),
                ),
                Container(
                  height: 8,
                  width: double.infinity,
                  color: Colors.grey.shade200,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school_outlined,
              size: 100,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 24),
            const Text(
              'Aucun cours acheté',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Explorez notre catalogue et commencez votre apprentissage !',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: 200,
              child: ElevatedButton(
                onPressed: () {
                  // Navigate to home/courses screen
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/home',
                        (route) => false,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Explorer les cours',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () {
                _debugPurchasesData();
              },
              child: const Text(
                'Vérifier les données (console)',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<double> _getCourseProgress(String courseId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return 0.0;

      final progressDoc = await _firestore
          .collection('progress')
          .doc('${userId}_$courseId')
          .get();

      if (progressDoc.exists) {
        final data = progressDoc.data();
        return (data?['progress'] as num?)?.toDouble() ?? 0.0;
      }

      // Check for completion status
      final completionDoc = await _firestore
          .collection('user_course_completion')
          .doc('${userId}_$courseId')
          .get();

      if (completionDoc.exists && completionDoc.data()?['completed'] == true) {
        return 1.0;
      }

      return 0.0;
    } catch (e) {
      return 0.0;
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filtrer les cours'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Tous les cours'),
              leading: Radio(
                value: 'all',
                groupValue: _filterStatus,
                onChanged: (value) {
                  setState(() {
                    _filterStatus = value.toString();
                  });
                  Navigator.pop(context);
                },
                activeColor: const Color(0xFF2196F3),
              ),
              onTap: () {
                setState(() {
                  _filterStatus = 'all';
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('En cours'),
              leading: Radio(
                value: 'in_progress',
                groupValue: _filterStatus,
                onChanged: (value) {
                  setState(() {
                    _filterStatus = value.toString();
                  });
                  Navigator.pop(context);
                },
                activeColor: const Color(0xFF2196F3),
              ),
              onTap: () {
                setState(() {
                  _filterStatus = 'in_progress';
                });
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('Terminés'),
              leading: Radio(
                value: 'completed',
                groupValue: _filterStatus,
                onChanged: (value) {
                  setState(() {
                    _filterStatus = value.toString();
                  });
                  Navigator.pop(context);
                },
                activeColor: const Color(0xFF2196F3),
              ),
              onTap: () {
                setState(() {
                  _filterStatus = 'completed';
                });
                Navigator.pop(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  Color _getFilterColor(String filter) {
    switch (filter) {
      case 'in_progress':
        return const Color(0xFF2196F3);
      case 'completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getFilterText(String filter) {
    switch (filter) {
      case 'in_progress':
        return 'Filtré : En cours';
      case 'completed':
        return 'Filtré : Terminés';
      default:
        return '';
    }
  }

  String _formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await Future.delayed(const Duration(milliseconds: 500));
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _loadDataWithoutOrderBy(String userId) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Try loading without orderBy first
      final purchases = await _firestore
          .collection('purchases')
          .where('userId', isEqualTo: userId)
          .get();

      print('Loaded ${purchases.docs.length} purchases without orderBy');

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _createIndexDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Créer un index Firebase'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pour résoudre cette erreur :',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text('1. Cliquez sur le lien d\'erreur dans la console'),
              const SizedBox(height: 8),
              const Text('2. Ou allez dans Firebase Console > Firestore > Indexes'),
              const SizedBox(height: 8),
              const Text('3. Créez un index composite avec :'),
              const SizedBox(height: 4),
              const Text('   - Collection: purchases'),
              const Text('   - Fields: userId (Ascending), purchaseDate (Descending)'),
              const SizedBox(height: 12),
              const Text(
                'Note: L\'index peut prendre quelques minutes pour être activé.',
                style: TextStyle(color: Colors.orange),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
          ElevatedButton(
            onPressed: () {
              // Open Firebase console URL
              // You can use url_launcher package for this
              // launchUrl(Uri.parse('https://console.firebase.google.com'));
              Navigator.pop(context);
            },
            child: const Text('Ouvrir Firebase Console'),
          ),
        ],
      ),
    );
  }

  Future<void> _debugPurchasesData() async {
    final user = _auth.currentUser;
    if (user == null) return;

    print('=== DEBUG ACHATS ===');
    print('User ID: ${user.uid}');
    print('User Email: ${user.email}');

    try {
      // Try without orderBy for debugging
      final purchases = await _firestore
          .collection('purchases')
          .where('userId', isEqualTo: user.uid)
          .limit(5) // Limit for debugging
          .get();

      print('\n=== ACHATS (${purchases.docs.length}) ===');
      for (var doc in purchases.docs) {
        print('Purchase ID: ${doc.id}');
        print('Data: ${doc.data()}');
        print('---');
      }

      // Check field names
      if (purchases.docs.isNotEmpty) {
        final firstDoc = purchases.docs.first.data();
        print('\n=== FIELD NAMES IN PURCHASE ===');
        firstDoc.keys.forEach((key) {
          print('$key: ${firstDoc[key]} (${firstDoc[key].runtimeType})');
        });
      }

      print('\n=== END DEBUG ===');
    } catch (e) {
      print('DEBUG ERROR: $e');
    }
  }
}