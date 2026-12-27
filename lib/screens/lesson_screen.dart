
import 'package:flutter/material.dart';

import '../models/topic.dart';
import '../services/topic_service.dart';
import 'topic_lessons_screen.dart';

class LessonScreen extends StatefulWidget {
  final VoidCallback? onBackToHome;

  const LessonScreen({
    super.key,
    this.onBackToHome,
  });

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final TextEditingController _searchController = TextEditingController();

  bool _isSearching = false;
  String _searchText = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      if (_isSearching) {
        _isSearching = false;
        _searchText = '';
        _searchController.clear();
      } else {
        _isSearching = true;
      }
    });
  }

  void _goBack() {
    if (widget.onBackToHome != null) {
      widget.onBackToHome!();
    } else if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  List<Topic> _filterTopics(List<Topic> topics) {
    if (_searchText.trim().isEmpty) {
      return topics;
    }

    final keyword = _searchText.toLowerCase().trim();

    return topics.where((topic) {
      return topic.title.toLowerCase().contains(keyword) ||
          topic.subtitle.toLowerCase().contains(keyword);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,

        leading: IconButton(
          onPressed: _goBack,
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF0759C9),
            size: 21,
          ),
        ),

        title: _isSearching
            ? TextField(
          controller: _searchController,
          autofocus: true,
          onChanged: (value) {
            setState(() {
              _searchText = value;
            });
          },
          decoration: const InputDecoration(
            hintText: 'Tìm kiếm chủ đề...',
            border: InputBorder.none,
            hintStyle: TextStyle(
              color: Colors.grey,
              fontSize: 15,
            ),
          ),
          style: const TextStyle(
            color: Color(0xFF123B70),
            fontSize: 16,
          ),
        )
            : const Text(
          'Bài học',
          style: TextStyle(
            color: Color(0xFF123B70),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          IconButton(
            onPressed: _toggleSearch,
            icon: Icon(
              _isSearching ? Icons.close_rounded : Icons.search_rounded,
              color: const Color(0xFF0759C9),
              size: 25,
            ),
          ),
          const SizedBox(width: 5),
        ],
      ),

      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Text(
                _isSearching
                    ? 'Nhập tên chủ đề bạn muốn tìm'
                    : 'Chọn chủ đề bạn muốn học',
                style: const TextStyle(
                  color: Color(0xFF7190B5),
                  fontSize: 13,
                ),
              ),
            ),

            Expanded(
              child: StreamBuilder<List<Topic>>(
                stream: TopicService().getTopics(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Colors.blue,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Không thể tải danh sách chủ đề.',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                    );
                  }

                  final topics = snapshot.data ?? [];

                  if (topics.isEmpty) {
                    return const Center(
                      child: Text(
                        'Chưa có chủ đề nào.',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 14,
                        ),
                      ),
                    );
                  }

                  final filteredTopics = _filterTopics(topics);

                  if (filteredTopics.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 55,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Không tìm thấy chủ đề phù hợp.',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(
                      left: 20,
                      right: 20,
                      bottom: 20,
                    ),
                    itemCount: filteredTopics.length,
                    separatorBuilder: (context, index) {
                      return const SizedBox(height: 12);
                    },
                    itemBuilder: (context, index) {
                      final topic = filteredTopics[index];

                      return _buildTopicItem(context, topic);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopicItem(BuildContext context, Topic topic) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) {
              return TopicLessonsScreen(topic: topic);
            },
          ),
        );
      },
      child: Container(
        height: 82,
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: topic.colorData.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: topic.colorData.withOpacity(0.12),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.025),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: topic.colorData.withOpacity(0.12),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                topic.iconData,
                color: topic.colorData,
                size: 28,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF173D70),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    topic.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF7893B5),
                      fontSize: 10,
                    ),
                  ),

                  const SizedBox(height: 7),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: topic.progress.clamp(0.0, 1.0),
                      minHeight: 5,
                      backgroundColor: const Color(0xFFE8EEF5),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        topic.colorData,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 10),

            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${(topic.progress * 100).toInt()}%',
                  style: TextStyle(
                    color: topic.colorData,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  color: topic.colorData,
                  size: 22,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
