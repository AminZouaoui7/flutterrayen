import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/course_model.dart';
import '../courses/AllCoursesScreen.dart';
import '../courses/PurchasedCoursesScreen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff9f9fb),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _mainHome(),
          const PurchasedCoursesScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: _bottomNav(),
    );
  }

  // -------------------------------------------------------
  // 🔵 BOTTOM NAVIGATION
  // -------------------------------------------------------
  Widget _bottomNav() {
    return NavigationBar(
      selectedIndex: _currentIndex,
      height: 65,
      elevation: 12,
      surfaceTintColor: Colors.white,
      indicatorColor: Colors.blueAccent.withOpacity(0.15),
      onDestinationSelected: (i) => setState(() => _currentIndex = i),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: "Accueil",
        ),
        NavigationDestination(
          icon: Icon(Icons.play_circle_outline),
          selectedIcon: Icon(Icons.play_circle_filled),
          label: "Mes cours",
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: "Profil",
        ),
      ],
    );
  }

  // -------------------------------------------------------
  // 🔵 MAIN HOME BODY
  // -------------------------------------------------------
  Widget _mainHome() {
    final user = _auth.currentUser;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        _header(user),
        SliverToBoxAdapter(
          child: Column(
            children: [
              const SizedBox(height: 20),
              _statsSection(),
              const SizedBox(height: 20),
              _discoverButton(),
              const SizedBox(height: 10),
              _sectionTitle("✨ Nouveaux cours"),
              _coursesList(orderBy: "createdAt"),
              _sectionTitle("🔥 Cours populaires"),
              _coursesList(orderBy: "rating"),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------
  // 🔵 HEADER / APPBAR MODERNE
  // -------------------------------------------------------
  SliverAppBar _header(User? user) {
    return SliverAppBar(
      backgroundColor: Colors.transparent,
      expandedHeight: 180,
      floating: true,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff3d8bff), Color(0xff005df4)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
        title: Text(
          "Salut, ${user?.displayName?.split(" ").first ?? 'Étudiant'} 👋",
          style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: IconButton(
            icon: const Icon(Icons.notifications, color: Colors.white),
            onPressed: () {},
          ),
        )
      ],
    );
  }

  // -------------------------------------------------------
  // 🔵 STATS CARDS PREMIUM
  // -------------------------------------------------------
  Widget _statsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(child: _statCard("12", "Cours suivis", Icons.play_circle)),
          const SizedBox(width: 12),
          Expanded(child: _statCard("48h", "Heures apprises", Icons.timer)),
        ],
      ),
    );
  }

  Widget _statCard(String value, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.blueAccent.withOpacity(0.15),
            child: Icon(icon, color: Colors.blueAccent),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700)),
              Text(label, style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------
  // 🔵 BOUTON "DECOUVRIR LES COURS"
  // -------------------------------------------------------
  Widget _discoverButton() {
    return InkWell(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const AllCoursesScreen())),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xff3d8bff), Color(0xff005df4)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.blueAccent.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 8))
          ],
        ),
        child: Column(
          children: [
            const Icon(Icons.rocket_launch, color: Colors.white, size: 48),
            const SizedBox(height: 12),
            const Text("Découvrir les cours",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
            Text("Explorez notre catalogue de formations",
                style: TextStyle(
                    color: Colors.white.withOpacity(0.8), fontSize: 13)),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------
  // 🔵 TITRE DE SECTION
  // -------------------------------------------------------
  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, top: 25, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
    );
  }

  // -------------------------------------------------------
  // 🔵 LISTE DES COURS
  // -------------------------------------------------------
  Widget _coursesList({required String orderBy}) {
    return SizedBox(
      height: 260,
      child: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection("courses")
            .orderBy(orderBy, descending: true)
            .limit(8)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return _loadingCards();
          }

          final docs = snap.data!.docs;

          if (docs.isEmpty) {
            return const Center(child: Text("Aucun cours disponible"));
          }

          return ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 20),
            itemCount: docs.length,
            itemBuilder: (_, i) =>
                _courseCard(Course.fromFirestore(docs[i])),
          );
        },
      ),
    );
  }

  // -------------------------------------------------------
  // 🔵 CARD COURS MODERNE
  // -------------------------------------------------------
  Widget _courseCard(Course c) {
    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // IMAGE
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: Colors.blueAccent.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: const Center(
              child: Icon(Icons.play_circle,
                  size: 48, color: Colors.blueAccent),
            ),
          ),

          // TEXT
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.person_outline,
                        size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(c.teacherName ?? "Formateur",
                        style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star,
                            size: 16, color: Colors.orange),
                        const SizedBox(width: 4),
                        Text("${c.rating ?? 0}",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                    Container(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                          color: Colors.blueAccent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        "${c.price?.toStringAsFixed(2)} TND",
                        style: const TextStyle(
                            color: Colors.blueAccent,
                            fontWeight: FontWeight.bold),
                      ),
                    )
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _loadingCards() {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      itemCount: 4,
      padding: const EdgeInsets.only(left: 20),
      itemBuilder: (_, i) => Container(
        width: 200,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: Colors.grey[200]),
      ),
    );
  }
}
