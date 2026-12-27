
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'lesson_screen.dart';
import 'progress_screen.dart';
import 'profile_screen.dart';
import 'vocabulary_screen.dart';

import '../widgets/home/pronunciation_card.dart';
import '../widgets/home/streak_card.dart';
import '../widgets/home/continue_learning_card.dart';
import '../widgets/home/topic_carousel.dart';
import '../widgets/home/recommended_lessons.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get user => FirebaseAuth.instance.currentUser;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  String get name => user?.displayName ?? 'Người dùng';

  // LỊCH SỬ PHÁT ÂM
  Stream<QuerySnapshot<Map<String, dynamic>>>
  get _pronunciationStream {
    if (_uid == null) {
      return const Stream.empty();
    }

    return _db
        .collection('users')
        .doc(_uid)
        .collection('pronunciation_history')
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots();
  }

  // TIẾN ĐỘ HỌC
  Stream<QuerySnapshot<Map<String, dynamic>>>
  get _progressStream {
    if (_uid == null) {
      return const Stream.empty();
    }

    return _db
        .collection('users')
        .doc(_uid)
        .collection('progress')
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  // BÀI HỌC ĐỀ XUẤT
  Stream<QuerySnapshot<Map<String, dynamic>>>
  get _lessonStream {
    return _db
        .collection('lessons')
        .limit(3)
        .snapshots();
  }

  // CHUYỂN SANG BÀI HỌC
  void _goToLessons() {
    setState(() {
      _selectedIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildHomeContent(),
          LessonScreen(
            onBackToHome: () {
              setState(() {
                _selectedIndex = 0;
              });
            },
          ),
          const VocabularyScreen(),
          const ProgressScreen(),
          const ProfileScreen(),
        ],
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Trang Chủ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_rounded),
            label: 'Bài Học',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.translate_rounded),
            label: 'Từ Vựng',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'Tiến Độ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Tài Khoản',
          ),
        ],
      ),
    );
  }

  // HOME CONTENT
  Widget _buildHomeContent() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Xin chào! $name 👋',
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Hôm nay bạn muốn học gì?',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),

      // BODY
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 14),

              // Điểm phát âm
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                ),
                child: PronunciationCard(
                  stream: _pronunciationStream,
                ),
              ),

              const SizedBox(height: 16),

              // Chuỗi ngày học
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 16,
                ),
                child: StreakCard(),
              ),

              const SizedBox(height: 24),

              // Tiếp tục học
              _buildSectionTitle(
                'Tiếp tục học',
                onTap: _goToLessons,
              ),

              const SizedBox(height: 8),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                ),
                child: ContinueLearningCard(
                  stream: _progressStream,
                  onTap: _goToLessons,
                ),
              ),

              const SizedBox(height: 26),

              // Chủ đề học
              _buildSectionTitle(
                'Chủ đề học',
                onTap: _goToLessons,
              ),

              const SizedBox(height: 8),

              const TopicCarousel(),

              const SizedBox(height: 26),

              // Bài học đề xuất
              _buildSectionTitle(
                'Bài học đề xuất',
                onTap: _goToLessons,
              ),

              const SizedBox(height: 8),

              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                ),
                child: RecommendedLessons(
                  stream: _lessonStream,
                  onTap: _goToLessons,
                ),
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // SECTION TITLE
  Widget _buildSectionTitle(
      String title, {
        required VoidCallback onTap,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          TextButton(
            onPressed: onTap,
            child: const Text('Xem tất cả'),
          ),
        ],
      ),
    );
  }
}
