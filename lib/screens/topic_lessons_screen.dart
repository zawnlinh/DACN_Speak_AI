
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/topic.dart';
import 'recording_screen.dart';

class TopicLessonsScreen extends StatelessWidget {
  final Topic topic;

  const TopicLessonsScreen({
    super.key,
    required this.topic,
  });

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    final lessonsStream = FirebaseFirestore.instance
        .collection('lessons')
        .where('topicId', isEqualTo: topic.id)
        .snapshots();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF123B70),
        ),
        title: Text(
          topic.title,
          style: const TextStyle(
            color: Color(0xFF123B70),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: lessonsStream,
        builder: (context, lessonSnapshot) {
          if (lessonSnapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (lessonSnapshot.hasError) {
            return const Center(
              child: Text('Không thể tải bài học.'),
            );
          }

          final lessons = lessonSnapshot.data?.docs ?? [];

          if (lessons.isEmpty) {
            return const Center(
              child: Text('Chủ đề này chưa có bài học.'),
            );
          }

          if (uid == null) {
            return _buildLessonList(
              context,
              lessons,
              {},
            );
          }

          final progressStream = FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('topic_progress')
              .doc(topic.id)
              .snapshots();

          return StreamBuilder<
              DocumentSnapshot<Map<String, dynamic>>>(
            stream: progressStream,
            builder: (context, progressSnapshot) {
              final data = progressSnapshot.data?.data() ?? {};

              final completedIds = List<String>.from(
                data['completedLessonIds'] ?? [],
              );

              return _buildLessonList(
                context,
                lessons,
                completedIds.toSet(),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLessonList(
      BuildContext context,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> lessons,
      Set<String> completedIds,
      ) {
    final completedCount = lessons
        .where((lesson) => completedIds.contains(lesson.id))
        .length;

    final progress = lessons.isEmpty
        ? 0.0
        : completedCount / lessons.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Tiến độ chủ đề',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${(progress * 100).round()}%',
                      style: TextStyle(
                        color: topic.colorData,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade200,
                  color: topic.colorData,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(height: 8),
                Text(
                  '$completedCount/${lessons.length} bài hoàn thành',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: lessons.length,
            itemBuilder: (context, index) {
              final lesson = lessons[index];
              final data = lesson.data();

              final title = data['title']?.toString() ??
                  'Bài học ${index + 1}';

              final sentence =
                  data['sentence']?.toString() ?? '';

              final isCompleted =
              completedIds.contains(lesson.id);

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isCompleted
                        ? Colors.green.withOpacity(0.12)
                        : topic.colorData.withOpacity(0.12),
                    child: Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.play_arrow_rounded,
                      color: isCompleted
                          ? Colors.green
                          : topic.colorData,
                    ),
                  ),
                  title: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    isCompleted
                        ? 'Đã hoàn thành'
                        : sentence,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isCompleted
                          ? Colors.green
                          : Colors.grey.shade700,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RecordingScreen(
                          sentence: sentence,
                          currentLesson: index + 1,
                          totalLessons: lessons.length,
                          topicId: topic.id,
                          lessonId: lesson.id,
                          topicTitle: topic.title,
                          lessonTitle: title,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
