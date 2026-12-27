import 'package:flutter/material.dart';
import '../../models/topic.dart';
import '../../services/topic_service.dart';
import '../../screens/topic_lessons_screen.dart';
import 'topic_card.dart';

class TopicCarousel extends StatefulWidget {
  const TopicCarousel({super.key});

  @override
  State<TopicCarousel> createState() => _TopicCarouselState();
}

class _TopicCarouselState extends State<TopicCarousel> {
  final PageController _controller = PageController(
    viewportFraction: 0.43,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Topic>>(
      stream: TopicService().getTopics(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 155,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Lỗi tải chủ đề: ${snapshot.error}'),
          );
        }

        final topics = snapshot.data ?? [];

        if (topics.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text("Chưa có chủ đề nào."),
          );
        }

        return SizedBox(
          height: 155,
          child: PageView.builder(
            controller: _controller,
            itemCount: topics.length,
            physics: const BouncingScrollPhysics(),
            padEnds: false,
            itemBuilder: (context, index) {
              final topic = topics[index];

              return Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 16 : 4,
                  right: 4,
                ),
                child: TopicCard(
                  topic: topic,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TopicLessonsScreen(topic: topic),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}