
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int selectedIndex = 0;

  final List<String> tabs = [
    'Tổng quan',
    'Lịch sử',
    'Thống kê',
  ];

  String? get uid => FirebaseAuth.instance.currentUser?.uid;

  DocumentReference<Map<String, dynamic>> get userCollection {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid);
  }

  @override
  Widget build(BuildContext context) {
    if (uid == null) {
      return const Scaffold(
        body: Center(
          child: Text('Vui lòng đăng nhập để xem tiến độ.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Tiến độ học tập',
          style: TextStyle(
            color: Colors.blue.shade400,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(tabs.length, (index) {
                final selected = selectedIndex == index;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedIndex = index;
                      });
                    },
                    child: Container(
                      height: 40,
                      width: 110,
                      decoration: BoxDecoration(
                        color: selected
                            ? Colors.blue
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Center(
                        child: Text(
                          tabs[index],
                          style: TextStyle(
                            color: selected
                                ? Colors.white
                                : Colors.black,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('Topics')
                  .snapshots(),
              builder: (context, topicSnapshot) {
                if (topicSnapshot.hasError) {
                  return _error();
                }

                if (!topicSnapshot.hasData) {
                  return _loading();
                }

                return StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: userCollection
                      .collection('topic_progress')
                      .snapshots(),
                  builder: (context, progressSnapshot) {
                    if (progressSnapshot.hasError) {
                      return _error();
                    }

                    if (!progressSnapshot.hasData) {
                      return _loading();
                    }

                    return StreamBuilder<
                        QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('lessons')
                          .snapshots(),
                      builder: (context, lessonSnapshot) {
                        if (lessonSnapshot.hasError) {
                          return _error();
                        }

                        if (!lessonSnapshot.hasData) {
                          return _loading();
                        }

                        return StreamBuilder<
                            QuerySnapshot<Map<String, dynamic>>>(
                          stream: userCollection
                              .collection('pronunciation_history')
                              .snapshots(),
                          builder: (context, historySnapshot) {
                            if (historySnapshot.hasError) {
                              return _error();
                            }

                            if (!historySnapshot.hasData) {
                              return _loading();
                            }

                            return StreamBuilder<
                                QuerySnapshot<Map<String, dynamic>>>(
                              stream: userCollection
                                  .collection('progress')
                                  .snapshots(),
                              builder: (context, oldHistorySnapshot) {
                                if (oldHistorySnapshot.hasError) {
                                  return _error();
                                }

                                if (!oldHistorySnapshot.hasData) {
                                  return _loading();
                                }

                                final topics =
                                    topicSnapshot.data!.docs;

                                final progressDocs =
                                    progressSnapshot.data!.docs;

                                final lessons =
                                    lessonSnapshot.data!.docs;

                                final history = [
                                  ...historySnapshot.data!.docs,
                                  ...oldHistorySnapshot.data!.docs,
                                ];

                                final progressMap = {
                                  for (final doc in progressDocs)
                                    doc.id: doc.data(),
                                };

                                // Sắp xếp lịch sử mới nhất trước.
                                history.sort((a, b) {
                                  final aTime =
                                      a.data()['createdAt'] ??
                                          a.data()['updatedAt'];

                                  final bTime =
                                      b.data()['createdAt'] ??
                                          b.data()['updatedAt'];

                                  final aDate = aTime is Timestamp
                                      ? aTime.toDate()
                                      : DateTime(2000);

                                  final bDate = bTime is Timestamp
                                      ? bTime.toDate()
                                      : DateTime(2000);

                                  return bDate.compareTo(aDate);
                                });

                                return _buildContent(
                                  topics,
                                  progressMap,
                                  lessons,
                                  history,
                                );
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> topics,
      Map<String, Map<String, dynamic>> progressMap,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> lessons,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> history,
      ) {
    final completedLessonIds = <String>{};

    for (final data in progressMap.values) {
      final ids = List<String>.from(
        data['completedLessonIds'] ?? [],
      );
      completedLessonIds.addAll(ids);
    }

    final completedLessons = lessons.where((lesson) {
      return completedLessonIds.contains(lesson.id);
    }).length;

    // Các bài đã từng luyện được tính theo lessonId duy nhất.
    final studiedLessonIds = <String>{};

    for (final doc in history) {
      final lessonId = doc.data()['lessonId']?.toString();

      if (lessonId != null && lessonId.isNotEmpty) {
        studiedLessonIds.add(lessonId);
      }
    }

    final scores = history
        .map((doc) => doc.data()['score'])
        .whereType<num>()
        .toList();

    final average = scores.isEmpty
        ? 0.0
        : scores.fold<double>(
      0,
          (sum, score) => sum + score.toDouble(),
    ) /
        scores.length;

    final totalTopics = topics.length;

    final topicStats = topics.map((topic) {
      final topicLessons = lessons.where((lesson) {
        return lesson.data()['topicId']?.toString() == topic.id;
      }).toList();

      final progressData = progressMap[topic.id] ?? {};

      final completedIds = List<String>.from(
        progressData['completedLessonIds'] ?? [],
      ).toSet();

      final completed = topicLessons.where((lesson) {
        return completedIds.contains(lesson.id);
      }).length;

      final total = topicLessons.length;

      final percent = total == 0
          ? 0.0
          : (completed / total).clamp(0.0, 1.0).toDouble();

      return {
        'id': topic.id,
        'title': topic.data()['title']?.toString() ?? topic.id,
        'completed': completed,
        'total': total,
        'progress': percent,
      };
    }).toList();

    if (selectedIndex == 0) {
      return _buildOverview(
        studiedLessonIds.length,
        completedLessons,
        average,
        totalTopics,
      );
    }

    if (selectedIndex == 1) {
      return _buildHistory(history);
    }

    return _buildStatistics(
      topicStats,
      completedLessons,
      average,
    );
  }

  Widget _buildOverview(
      int studied,
      int completed,
      double average,
      int totalTopics,
      ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _statCard(
          'Điểm trung bình',
          '${average.toStringAsFixed(1)}/100',
          Icons.star_rounded,
          Colors.orange,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _smallCard(
                'Bài đã học',
                '$studied',
                Icons.menu_book_rounded,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _smallCard(
                'Hoàn thành',
                '$completed',
                Icons.check_circle_rounded,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _smallCard(
          'Tổng số chủ đề',
          '$totalTopics',
          Icons.category_rounded,
          Colors.purple,
        ),
        const SizedBox(height: 20),
        const Text(
          'Thành tích học tập',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        _achievement(
          'Chăm chỉ học tập',
          'Đã luyện $studied bài học',
          Icons.school_rounded,
        ),
        _achievement(
          'Hoàn thành bài học',
          'Đã hoàn thành $completed bài',
          Icons.emoji_events_rounded,
        ),
      ],
    );
  }

  Widget _buildHistory(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    if (docs.isEmpty) {
      return const Center(
        child: Text('Bạn chưa có lịch sử học tập.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: docs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final data = docs[index].data();

        final title = data['lessonTitle'] ??
            data['title'] ??
            'Bài học';

        final topic = data['topicTitle'] ?? 'Chưa phân loại';
        final score = data['score'];
        final completed = data['completed'] == true;

        return Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.history_rounded,
                color: Colors.blue,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF173D70),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      topic.toString(),
                      style: const TextStyle(
                        color: Colors.blue,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      completed ? 'Đã hoàn thành' : 'Đang học',
                      style: TextStyle(
                        color: completed
                            ? Colors.green
                            : Colors.orange,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                score is num
                    ? '${score.toStringAsFixed(0)} điểm'
                    : '--',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatistics(
      List<Map<String, dynamic>> topicStats,
      int completed,
      double average,
      ) {
    if (topicStats.isEmpty) {
      return const Center(
        child: Text('Chưa có chủ đề học tập.'),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _statCard(
          'Điểm trung bình',
          '${average.toStringAsFixed(1)}/100',
          Icons.analytics_rounded,
          Colors.purple,
        ),
        const SizedBox(height: 16),
        const Text(
          'Thống kê theo chủ đề',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...topicStats.map((topic) {
          final progress = topic['progress'] as double;
          final topicCompleted = topic['completed'] as int;
          final total = topic['total'] as int;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        topic['title'].toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(10),
                  backgroundColor: Colors.grey.shade200,
                  color: Colors.blue,
                ),
                const SizedBox(height: 8),
                Text(
                  '$topicCompleted/$total bài hoàn thành',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        Text('Tổng số bài hoàn thành: $completed'),
      ],
    );
  }

  Widget _loading() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _error() {
    return const Center(
      child: Text('Không thể tải dữ liệu học tập.'),
    );
  }

  Widget _statCard(
      String title,
      String value,
      IconData icon,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 35),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title),
              const SizedBox(height: 5),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _smallCard(
      String title,
      String value,
      IconData icon,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(title),
        ],
      ),
    );
  }

  Widget _achievement(
      String title,
      String subtitle,
      IconData icon,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.orange, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
