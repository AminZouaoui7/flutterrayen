import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CourseContentScreen extends StatefulWidget {
  final String courseId;

  const CourseContentScreen({Key? key, required this.courseId}) : super(key: key);

  @override
  State<CourseContentScreen> createState() => _CourseContentScreenState();
}

class _CourseContentScreenState extends State<CourseContentScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Map<String, dynamic>? courseData;
  bool isLoading = true;
  int? selectedChapterIndex;
  int? selectedLessonIndex;

  @override
  void initState() {
    super.initState();
    _loadCourseContent();
  }

  Future<void> _loadCourseContent() async {
    try {
      final doc = await _firestore.collection('courses').doc(widget.courseId).get();
      if (doc.exists) {
        setState(() {
          courseData = doc.data();
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: ${e.toString()}')),
      );
    }
  }

  Future<void> _markLessonComplete(int chapterIndex, int lessonIndex) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final progressRef = _firestore.collection('progress').doc('${userId}_${widget.courseId}');

      await progressRef.set({
        'userId': userId,
        'courseId': widget.courseId,
        'completedLessons': FieldValue.arrayUnion(['${chapterIndex}_$lessonIndex']),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Calculer la progression
      final chapters = courseData!['chapters'] as List<dynamic>;
      int totalLessons = 0;
      for (var chapter in chapters) {
        totalLessons += (chapter['lessons'] as List).length;
      }

      final progressDoc = await progressRef.get();
      final completedLessons = (progressDoc.data()?['completedLessons'] as List?)?.length ?? 0;
      final progress = completedLessons / totalLessons;

      await progressRef.update({'progress': progress});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Leçon marquée comme terminée ✓')),
      );
    } catch (e) {
      print('Error marking lesson complete: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Contenu du cours')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (courseData == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Contenu du cours')),
        body: const Center(child: Text('Cours non trouvé')),
      );
    }

    final chapters = courseData!['chapters'] as List<dynamic>? ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(courseData!['title'] ?? 'Cours'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Téléchargement des ressources...')),
              );
            },
          ),
        ],
      ),
      body: Row(
        children: [
          // Sidebar - Liste des chapitres (visible sur tablette/desktop)
          if (MediaQuery.of(context).size.width > 600)
            Container(
              width: 300,
              color: Colors.grey.shade100,
              child: _buildChaptersList(chapters),
            ),

          // Contenu principal
          Expanded(
            child: selectedChapterIndex != null && selectedLessonIndex != null
                ? _buildLessonContent()
                : _buildWelcomeScreen(chapters),
          ),
        ],
      ),
      // Bottom sheet pour mobile
      bottomSheet: MediaQuery.of(context).size.width <= 600
          ? Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade300,
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: () => _showChaptersBottomSheet(chapters),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
          ),
          child: const Text('Voir tous les chapitres'),
        ),
      )
          : null,
    );
  }

  Widget _buildChaptersList(List<dynamic> chapters) {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: chapters.length,
      itemBuilder: (context, chapterIndex) {
        final chapter = chapters[chapterIndex];
        final lessons = chapter['lessons'] as List<dynamic>? ?? [];

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ExpansionTile(
            leading: CircleAvatar(
              child: Text('${chapterIndex + 1}'),
            ),
            title: Text(
              chapter['title'] ?? 'Chapitre ${chapterIndex + 1}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${lessons.length} leçons'),
            children: lessons.asMap().entries.map((entry) {
              final lessonIndex = entry.key;
              final lesson = entry.value;
              final isSelected = selectedChapterIndex == chapterIndex &&
                  selectedLessonIndex == lessonIndex;

              return ListTile(
                selected: isSelected,
                selectedTileColor: Colors.blue.shade50,
                leading: Icon(
                  _getLessonIcon(lesson['type']),
                  color: isSelected ? Colors.blue : Colors.grey,
                ),
                title: Text(lesson['title'] ?? 'Leçon ${lessonIndex + 1}'),
                subtitle: Text(_getLessonDuration(lesson['duration'])),
                trailing: FutureBuilder<bool>(
                  future: _isLessonCompleted(chapterIndex, lessonIndex),
                  builder: (context, snapshot) {
                    if (snapshot.data == true) {
                      return const Icon(Icons.check_circle, color: Colors.green);
                    }
                    return const SizedBox.shrink();
                  },
                ),
                onTap: () {
                  setState(() {
                    selectedChapterIndex = chapterIndex;
                    selectedLessonIndex = lessonIndex;
                  });
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildWelcomeScreen(List<dynamic> chapters) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.play_circle_outline, size: 100, color: Colors.grey.shade400),
            const SizedBox(height: 20),
            const Text(
              'Commencez votre apprentissage',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Sélectionnez une leçon dans la liste pour commencer',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: () {
                if (chapters.isNotEmpty) {
                  final firstChapter = chapters[0];
                  final lessons = firstChapter['lessons'] as List<dynamic>? ?? [];
                  if (lessons.isNotEmpty) {
                    setState(() {
                      selectedChapterIndex = 0;
                      selectedLessonIndex = 0;
                    });
                  }
                }
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Commencer la première leçon'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLessonContent() {
    final chapters = courseData!['chapters'] as List<dynamic>;
    final lesson = chapters[selectedChapterIndex!]['lessons'][selectedLessonIndex!];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lesson['title'] ?? 'Leçon',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(_getLessonIcon(lesson['type']), size: 20, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                _getLessonType(lesson['type']),
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.access_time, size: 20, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                _getLessonDuration(lesson['duration']),
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Vidéo ou contenu
          if (lesson['type'] == 'video')
            Container(
              height: 400,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          '/video-player',
                          arguments: lesson['videoUrl'],
                        );
                      },
                      icon: const Icon(Icons.play_circle_filled, size: 80),
                      color: Colors.white,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Cliquez pour lire la vidéo',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 24),

          // Description
          if (lesson['description'] != null)
            Text(
              lesson['description'],
              style: const TextStyle(fontSize: 16, height: 1.6),
            ),

          const SizedBox(height: 24),

          // Documents attachés
          if (lesson['attachments'] != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ressources',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ...(lesson['attachments'] as List).map((attachment) {
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.attach_file),
                      title: Text(attachment['name'] ?? 'Document'),
                      trailing: const Icon(Icons.download),
                      onTap: () {
                        // Télécharger le document
                      },
                    ),
                  );
                }),
              ],
            ),

          const SizedBox(height: 32),

          // Boutons d'action
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: selectedLessonIndex! > 0
                      ? () {
                    setState(() {
                      selectedLessonIndex = selectedLessonIndex! - 1;
                    });
                  }
                      : null,
                  child: const Text('Précédent'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    await _markLessonComplete(selectedChapterIndex!, selectedLessonIndex!);

                    // Passer à la leçon suivante
                    final chapters = courseData!['chapters'] as List<dynamic>;
                    final lessons = chapters[selectedChapterIndex!]['lessons'] as List;

                    if (selectedLessonIndex! < lessons.length - 1) {
                      setState(() {
                        selectedLessonIndex = selectedLessonIndex! + 1;
                      });
                    } else if (selectedChapterIndex! < chapters.length - 1) {
                      setState(() {
                        selectedChapterIndex = selectedChapterIndex! + 1;
                        selectedLessonIndex = 0;
                      });
                    }
                  },
                  child: const Text('Marquer comme terminé'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  void _showChaptersBottomSheet(List<dynamic> chapters) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Chapitres',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildChaptersList(chapters)),
          ],
        ),
      ),
    );
  }

  IconData _getLessonIcon(String? type) {
    switch (type) {
      case 'video':
        return Icons.play_circle_outline;
      case 'quiz':
        return Icons.quiz;
      case 'document':
        return Icons.description;
      default:
        return Icons.school;
    }
  }

  String _getLessonType(String? type) {
    switch (type) {
      case 'video':
        return 'Vidéo';
      case 'quiz':
        return 'Quiz';
      case 'document':
        return 'Document';
      default:
        return 'Leçon';
    }
  }

  String _getLessonDuration(dynamic duration) {
    if (duration == null) return 'N/A';
    return '$duration min';
  }

  Future<bool> _isLessonCompleted(int chapterIndex, int lessonIndex) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final progressDoc = await _firestore
          .collection('progress')
          .doc('${userId}_${widget.courseId}')
          .get();

      if (progressDoc.exists) {
        final completedLessons = progressDoc.data()?['completedLessons'] as List?;
        return completedLessons?.contains('${chapterIndex}_$lessonIndex') ?? false;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}