
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'vocabulary_game_screen.dart';

class VocabularyScreen extends StatefulWidget {
  const VocabularyScreen({super.key});

  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _searchController = TextEditingController();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _vocabularyStream;

  final Set<String> _learnedWords = {};

  String _searchText = '';
  String _selectedTopic = 'Tất cả';
  String _selectedLevel = 'Tất cả';

  static const Color primary = Color(0xFF5B50E8);
  static const Color background = Color(0xFFF6F6FC);
  static const Color textDark = Color(0xFF292943);

  @override
  void initState() {
    super.initState();

    _vocabularyStream = _firestore.collection('vocabulary').snapshots();

    _initializeTts();
  }

  Future<void> _initializeTts() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
    } catch (e) {
      debugPrint('TTS error: $e');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _speak(String word) async {
    if (word.trim().isEmpty) return;

    try {
      await _tts.stop();
      await _tts.speak(word);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể phát âm từ này.')),
      );
    }
  }

  void _toggleLearned(String id) {
    setState(() {
      if (_learnedWords.contains(id)) {
        _learnedWords.remove(id);
      } else {
        _learnedWords.add(id);
      }
    });
  }

  String _getValue(
      Map<String, dynamic> data,
      String field, {
        String fallback = '',
      }) {
    final value = data[field]?.toString().trim();

    if (value == null || value.isEmpty) {
      return fallback;
    }

    return value;
  }

  List<String> _getOptions(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      String field,
      ) {
    final fallback =
    field == 'topic' ? 'Chưa phân loại' : 'Chưa xác định';

    final values = documents
        .map((doc) => _getValue(doc.data(), field, fallback: fallback))
        .toSet()
        .toList()
      ..sort();

    return ['Tất cả', ...values];
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _filterWords(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    return documents.where((doc) {
      final data = doc.data();

      final word = _getValue(data, 'word').toLowerCase();
      final meaning = _getValue(data, 'meaning').toLowerCase();
      final topic = _getValue(
        data,
        'topic',
        fallback: 'Chưa phân loại',
      );
      final level = _getValue(
        data,
        'level',
        fallback: 'Chưa xác định',
      );

      final matchesSearch = word.contains(_searchText.toLowerCase()) ||
          meaning.contains(_searchText.toLowerCase());

      final matchesTopic =
          _selectedTopic == 'Tất cả' || topic == _selectedTopic;

      final matchesLevel =
          _selectedLevel == 'Tất cả' || level == _selectedLevel;

      return matchesSearch && matchesTopic && matchesLevel;
    }).toList();
  }

  List<String> _getExamples(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList();
    }

    if (value is String && value.trim().isNotEmpty) {
      return [value.trim()];
    }

    return [];
  }

  Widget _buildFilter(
      String title,
      List<String> options,
      String selected,
      ValueChanged<String> onSelected,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Text(
            title,
            style: const TextStyle(
              color: textDark,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: options.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final option = options[index];
              final isSelected = selected == option;

              return ChoiceChip(
                label: Text(option),
                selected: isSelected,
                showCheckmark: false,
                onSelected: (_) => onSelected(option),
                selectedColor: primary,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : textDark,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWordCard(
      QueryDocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data();

    final word = _getValue(data, 'word');
    final meaning = _getValue(
      data,
      'meaning',
      fallback: 'Chưa có nghĩa',
    );
    final pronunciation = _getValue(data, 'pronunciation');
    final examples = _getExamples(data['examples']);

    final isLearned = _learnedWords.contains(document.id);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 5, 16, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isLearned
              ? const Color(0xFFB9EBD0)
              : const Color(0xFFEDECF5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word.isEmpty ? 'Chưa có từ' : word,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                    if (pronunciation.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          pronunciation,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: word.isEmpty ? null : () => _speak(word),
                icon: const Icon(
                  Icons.volume_up_rounded,
                  color: primary,
                  size: 26,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F3FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              meaning,
              style: const TextStyle(
                color: Color(0xFF5146B8),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (examples.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'VÍ DỤ',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            ...examples.take(2).map(
                  (example) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $example',
                  style: const TextStyle(
                    color: Color(0xFF55556A),
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _toggleLearned(document.id),
            child: Row(
              children: [
                Icon(
                  isLearned
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                  color: isLearned ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 8),
                Text(
                  isLearned ? 'Đã hoàn thành' : 'Đánh dấu đã học',
                  style: TextStyle(
                    color: isLearned ? Colors.green : Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupedWords(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    if (documents.isEmpty) {
      return const Center(
        child: Text(
          'Không tìm thấy từ vựng',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    // Gom từ vựng thành từng nhóm theo chủ đề.
    final Map<String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>
    groupedWords = {};

    for (final document in documents) {
      final topic = _getValue(
        document.data(),
        'topic',
        fallback: 'Chưa phân loại',
      );

      groupedWords.putIfAbsent(topic, () => []);
      groupedWords[topic]!.add(document);
    }

    final topicNames = groupedWords.keys.toList()..sort();

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        for (final topicName in topicNames) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.folder_rounded,
                  color: primary,
                  size: 21,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    topicName,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: textDark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDEBFF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${groupedWords[topicName]!.length} từ',
                    style: const TextStyle(
                      color: primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...groupedWords[topicName]!.map(_buildWordCard),
        ],
      ],
    );
  }

  Widget _buildProgress(int total) {
    final learned = _learnedWords.length;
    final progress = total == 0
        ? 0.0
        : (learned / total).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5146E5), Color(0xFF8177F8)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MỖI NGÀY MỘT CHÚT ✨',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Chinh phục từ vựng!',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Bạn đã đánh dấu $learned trên tổng $total từ',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: Colors.white30,
              valueColor: const AlwaysStoppedAnimation(
                Color(0xFF7CF2B2),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${(progress * 100).round()}% hoàn thành',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() => _searchText = value.trim());
        },
        decoration: InputDecoration(
          hintText: 'Tìm từ tiếng Anh hoặc nghĩa tiếng Việt...',
          prefixIcon: const Icon(Icons.search, color: primary),
          suffixIcon: _searchText.isEmpty
              ? null
              : IconButton(
            onPressed: () {
              _searchController.clear();
              setState(() => _searchText = '');
            },
            icon: const Icon(Icons.close),
          ),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Từ vựng',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Trò chơi nối từ',
            icon: const Icon(Icons.extension_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const VocabularyGameScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _vocabularyStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Không thể tải dữ liệu từ vựng'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primary),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          final topics = _getOptions(documents, 'topic');
          final levels = _getOptions(documents, 'level');

          if (!topics.contains(_selectedTopic)) {
            _selectedTopic = 'Tất cả';
          }

          if (!levels.contains(_selectedLevel)) {
            _selectedLevel = 'Tất cả';
          }

          final filteredDocuments = _filterWords(documents);

          return Column(
            children: [
              _buildProgress(documents.length),
              _buildSearchField(),
              _buildFilter(
                'Chủ đề',
                topics,
                _selectedTopic,
                    (value) => setState(() => _selectedTopic = value),
              ),
              _buildFilter(
                'Trình độ',
                levels,
                _selectedLevel,
                    (value) => setState(() => _selectedLevel = value),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Danh sách từ vựng theo chủ đề',
                        style: TextStyle(
                          color: textDark,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${filteredDocuments.length} từ',
                      style: const TextStyle(
                        color: primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _buildGroupedWords(filteredDocuments),
              ),
            ],
          );
        },
      ),
    );
  }
}
