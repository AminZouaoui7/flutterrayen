  import 'package:flutter/material.dart';
  import 'package:cloud_firestore/cloud_firestore.dart';
  import 'package:rayen/models/course_model.dart';
  import 'package:rayen/services/db_service.dart';

  class DashboardScreen extends StatefulWidget {
    const DashboardScreen({super.key});

    @override
    State<DashboardScreen> createState() => _DashboardScreenState();
  }

  class _DashboardScreenState extends State<DashboardScreen> {
    final DbService _dbService = DbService();
    List<Course> _courses = [];
    bool _isLoading = true;

    @override
    void initState() {
      super.initState();
      _loadCourses();
    }

    Future<void> _loadCourses() async {
      try {
        final coursesData = await _dbService.getDocuments('courses');
        final courses = coursesData.map((data) => Course.fromMap(data)).toList();
        setState(() {
          _courses = courses;
          _isLoading = false;
        });
      } catch (e) {
        setState(() => _isLoading = false);
      }
    }

    @override
    Widget build(BuildContext context) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Tableau de bord'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadCourses,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _courses.isEmpty
                ? const Center(child: Text('Aucun cours disponible'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _courses.length,
                    itemBuilder: (context, index) {
                      final course = _courses[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: ListTile(
                          leading: const Icon(Icons.school, size: 40),
                          title: Text(
                            course.title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(course.description),
                          trailing: Text('\€${course.price}'),
                          onTap: () {
                            // Navigate to course details
                          },
                        ),
                      );
                    },
                  ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            // Add new course
          },
          child: const Icon(Icons.add),
        ),
      );
    }
  }

