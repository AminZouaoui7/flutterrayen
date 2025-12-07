import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/course_model.dart';
import '../../services/paymee_service.dart';
import '../courses/CourseContentScreen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  int _currentIndex = 0;
  String selectedCategory = "Toutes";

  // Navigation Screens
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      _homeBody(),
      _myCoursesScreen(),
      _searchScreen(),
      _progressScreen(),
      _profileScreen(),
    ];
  }

  // ---------------- MAIN UI ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  BottomNavigationBar _bottomNavigation() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      onTap: (i) => setState(() => _currentIndex = i),
      type: BottomNavigationBarType.fixed,
      selectedItemColor: Colors.blueAccent,
      unselectedItemColor: Colors.grey,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: "Accueil"),
        BottomNavigationBarItem(icon: Icon(Icons.play_circle), label: "Mes Cours"),
        BottomNavigationBarItem(icon: Icon(Icons.search), label: "Recherche"),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: "Progrès"),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profil"),
      ],
    );
  }

  // ---------------- HOME BODY ----------------
  Widget _homeBody() {
    final user = _auth.currentUser;

    return CustomScrollView(
      slivers: [
        _buildHeader(user),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _searchBar(),
              _categoryPills(),
              _sectionTitle("🔥 Cours Populaires"),
              _coursesHorizontal(orderBy: "enrolledCount"),
              _sectionTitle("🆕 Nouveaux cours"),
              _coursesHorizontal(orderBy: "createdAt"),
              _sectionTitle("🎯 Recommandés pour vous"),
              _coursesHorizontal(orderBy: "rating"),
              const SizedBox(height: 120),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------- HEADER ----------------
  SliverAppBar _buildHeader(User? user) {
    return SliverAppBar(
      backgroundColor: Colors.blueAccent,
      expandedHeight: 180,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 16, bottom: 10),
        title: Text(
          "Salut, ${user?.displayName ?? "Étudiant"} 👋",
          style: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }

  // ---------------- SEARCH ----------------
  Widget _searchBar() => Padding(
    padding: const EdgeInsets.all(18),
    child: TextField(
      decoration: InputDecoration(
        hintText: "Rechercher un cours...",
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );

  // ---------------- CATEGORIES ----------------
  final List<Map<String, dynamic>> categories = [
    {"name": "Toutes", "icon": Icons.apps},
    {"name": "Développement", "icon": Icons.code},
    {"name": "Design", "icon": Icons.palette},
    {"name": "Marketing", "icon": Icons.bar_chart},
    {"name": "Business", "icon": Icons.business_center},
  ];

  Widget _categoryPills() {
    return SizedBox(
      height: 70,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 18),
        itemCount: categories.length,
        itemBuilder: (_, i) {
          final cat = categories[i]["name"];
          final selected = selectedCategory == cat;

          return GestureDetector(
            onTap: () => setState(() => selectedCategory = cat),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? Colors.blueAccent : Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5)],
              ),
              child: Row(
                children: [
                  Icon(categories[i]["icon"],
                      color: selected ? Colors.white : Colors.blueAccent),
                  const SizedBox(width: 6),
                  Text(cat,
                      style: TextStyle(
                          color: selected ? Colors.white : Colors.black,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------------- SECTION TITLE ----------------
  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    child: Text(t, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
  );

  // ---------------- COURSES STREAM ----------------
  Widget _coursesHorizontal({required String orderBy}) {
    return SizedBox(
      height: 240,
      child: StreamBuilder<QuerySnapshot>(
        stream: _firestore.collection("courses").orderBy(orderBy, descending: true).limit(10).snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          return ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 20),
            itemCount: snap.data!.docs.length,
            itemBuilder: (_, i) => _courseCard(Course.fromFirestore(snap.data!.docs[i])),
          );
        },
      ),
    );
  }

  // ---------------- COURSE CARD ----------------
  Widget _courseCard(Course c) {
    return GestureDetector(
      onTap: () => _handleEnroll(c),
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(c.title, maxLines: 2, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(c.teacherName ?? "Formateur", style: TextStyle(color: Colors.grey.shade600)),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  const Icon(Icons.star, size: 18, color: Colors.orange),
                  Text("${c.rating ?? 0}"),
                ]),
                Text("${c.price?.toStringAsFixed(2) ?? "0.00"} TND",
                    style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
              ],
            )
          ],
        ),
      ),
    );
  }

  // ---------------- PAYMENT ----------------
  Future<void> _handleEnroll(Course course) async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Veuillez vous connecter.")));
      return;
    }

    if ((course.price ?? 0) > 0) {
      final p = InitiatePaymentParams(
        courses: [course],
        totalAmount: (course.price ?? 0).toDouble(),
        userEmail: user.email ?? "",
        userName: user.displayName ?? "",
        userId: user.uid,
      );

      await PaymeeService().initiatePayment(p);
      Navigator.push(context, MaterialPageRoute(builder: (_) => FakePayScreen(course: course)));
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => CourseContentScreen(courseId: course.id)));
    }
  }

  // ---------------- OTHER SCREENS ----------------
  Widget _myCoursesScreen() => const Center(child: Text("Mes cours"));
  Widget _searchScreen() => const Center(child: Text("Recherche"));
  Widget _progressScreen() => const Center(child: Text("Progression"));
  Widget _profileScreen() => const Center(child: Text("Profil"));
}

class FakePayScreen extends StatelessWidget {
  final Course course;
  const FakePayScreen({Key? key, required this.course}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Paiement Paymee")),
      body: Center(
        child: ElevatedButton(
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => CourseContentScreen(courseId: course.id)),
          ),
          child: const Text("Simuler paiement réussi"),
        ),
      ),
    );
  }
}
