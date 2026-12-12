import 'package:flutter/material.dart';
import 'schedule_home_section.dart';
import 'package:get/get.dart';
import 'package:aplikasi_gym/view/workout/catalog_page.dart';
import 'package:aplikasi_gym/view/workout/workout_log_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.profile, this.displayName, this.homeContent});
  final Widget? profile;
  final String? displayName;
  final Widget? homeContent;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _selected == 0
          ? widget.homeContent ?? _homeContent(context)
          : _selected == 1
          ? const WorkoutLogPage()
          : widget.profile ?? widget.homeContent ?? _homeContent(context),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selected,
        onTap: (index) => setState(() => _selected = index),
        backgroundColor: const Color(0xFF1C1C1E),
        selectedItemColor: const Color(0xFF00F0FF),
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _homeContent(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1C1E),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          children: [
            // === HEADER ===
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.displayName == null
                      ? 'HELLO GYM BRO'
                      : 'HELLO, ${widget.displayName!.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Welcome Back!',
                  style: TextStyle(
                    fontSize: 28,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),
            _todaySchedule(context),

            const SizedBox(height: 10),
            Text(
              'Start Your Training',
              style: TextStyle(
                fontSize: 20,
                color: Colors.white.withValues(alpha: 0.9),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),

            _buildMenuCard(
              'Semua Latihan',
              Icons.fitness_center,
              () => Get.to(() => const CatalogPage()),
            ),

            _buildMenuCard(
              'Workout History & Logs',
              Icons.history,
              () => Get.to(() => const WorkoutLogPage()),
            ),

            _buildMenuCard(
              'Favorit Latihan',
              Icons.favorite,
              () => Get.to(() => const CatalogPage(favoritesOnly: true)),
            ),

            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  Widget _todaySchedule(BuildContext context) => const ScheduleHomeSection();

  Widget _buildMenuCard(String title, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 100,
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: const Color(0xFF2C2C2E),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00F0FF).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(icon, size: 30, color: const Color(0xFF00F0FF)),
                ),
                const SizedBox(width: 20),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 16),
          ],
        ),
      ),
    );
  }
}
