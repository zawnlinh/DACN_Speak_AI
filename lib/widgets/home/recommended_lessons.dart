import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'lesson_card.dart';

class RecommendedLessons extends StatelessWidget {
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final VoidCallback onTap;

  const RecommendedLessons({
    super.key,
    required this.stream,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text("Không thể tải danh sách bài học."),
            ),
          );
        }

        final lessons = snapshot.data?.docs ?? [];

        if (lessons.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text("Chưa có bài học nào."),
            ),
          );
        }

        const icons = [
          Icons.record_voice_over_rounded,
          Icons.chat_bubble_outline_rounded,
          Icons.school_rounded,
        ];

        return Column(
          children: List.generate(lessons.length, (index) {
            final data = lessons[index].data();

            final title = data['title']?.toString() ??
                data['lessonTitle']?.toString() ??
                'Bài học ${index + 1}';

            final subtitle = data['subtitle']?.toString() ??
                data['description']?.toString() ??
                'Nhấn để xem các bài học';

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(17),
                onTap: onTap,
                child: LessonCard(
                  icon: icons[index % icons.length],
                  title: title,
                  subtitle: subtitle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}