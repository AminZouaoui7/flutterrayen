import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/course_model.dart';
import '../courses/CourseContentScreen.dart';

class MyCoursesScreen extends StatelessWidget {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  MyCoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return const Center(
        child: Text("Veuillez vous connecter"),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Mes Cours 🎓"),
        backgroundColor: Colors.blueAccent,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection("users")
            .doc(user.uid)
            .collection("purchasedCourses")
            .orderBy("purchasedAt", descending: true)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final purchased = snap.data!.docs;

          if (purchased.isEmpty) {
            return const Center(
              child: Text(
                "Vous n'avez encore acheté aucun cours.",
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: purchased.length,
            itemBuilder: (_, i) {
              final courseId = purchased[i]["courseId"];

              return FutureBuilder<DocumentSnapshot>(
                future: _firestore.collection("courses").doc(courseId).get(),
                builder: (_, courseSnap) {
                  if (!courseSnap.hasData) {
                    return const SizedBox();
                  }

                  final course =
                  Course.fromFirestore(courseSnap.data!);

                  return _courseTile(context, course);
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _courseTile(BuildContext context, Course c) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CourseContentScreen(courseId: c.id),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade300,
              blurRadius: 8,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 90,
              height: 70,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    c.teacherName ?? "Formateur",
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "${c.price} TND",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blueAccent),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
