
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class VocabularyGameScreen extends StatefulWidget {
  const VocabularyGameScreen({super.key});

  @override
  State<VocabularyGameScreen> createState() =>
      _VocabularyGameScreenState();
}

class _VocabularyGameScreenState extends State<VocabularyGameScreen> {
  static const Color primary = Color(0xFF5B50E8);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Random _random = Random();

  List<_WordPair> _pairs = [];
  List<_WordPair> _englishWords = [];
  List<_WordPair> _vietnameseWords = [];

  final Set<String> _matchedIds = {};

  String? _selectedEnglish;
  String? _selectedVietnamese;

  int _score = 0;
  bool _started = false;
  bool _checking = false;

  void _startGame(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    final validWords = documents.where((doc) {
      final data = doc.data();

      final word = data['word']?.toString().trim() ?? '';
      final meaning = data['meaning']?.toString().trim() ?? '';

      return word.isNotEmpty && meaning.isNotEmpty;
    }).toList();

    if (validWords.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cần ít nhất 2 từ có đủ tiếng Anh và tiếng Việt.'),
        ),
      );
      return;
    }

    validWords.shuffle(_random);

    final selectedWords = validWords.take(min(6, validWords.length));

    final pairs = selectedWords.map((doc) {
      final data = doc.data();

      return _WordPair(
        id: doc.id,
        english: data['word'].toString().trim(),
        vietnamese: data['meaning'].toString().trim(),
      );
    }).toList();

    setState(() {
      _pairs = pairs;
      _englishWords = List.from(pairs)..shuffle(_random);
      _vietnameseWords = List.from(pairs)..shuffle(_random);

      _matchedIds.clear();
      _selectedEnglish = null;
      _selectedVietnamese = null;

      _score = 0;
      _started = true;
      _checking = false;
    });
  }

  void _selectEnglish(String id) {
    if (!_started || _checking || _matchedIds.contains(id)) return;

    setState(() {
      _selectedEnglish = id;
    });

    _checkAnswer();
  }

  void _selectVietnamese(String id) {
    if (!_started || _checking || _matchedIds.contains(id)) return;

    setState(() {
      _selectedVietnamese = id;
    });

    _checkAnswer();
  }

  void _checkAnswer() {
    if (_selectedEnglish == null || _selectedVietnamese == null) {
      return;
    }

    final englishId = _selectedEnglish!;
    final vietnameseId = _selectedVietnamese!;

    if (englishId == vietnameseId) {
      setState(() {
        _matchedIds.add(englishId);
        _score += 10;

        _selectedEnglish = null;
        _selectedVietnamese = null;
      });

      if (_matchedIds.length == _pairs.length) {
        _showCompletedDialog();
      }
    } else {
      setState(() {
        _checking = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa đúng rồi! Hãy thử lại nhé.'),
          duration: Duration(milliseconds: 800),
        ),
      );

      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;

        setState(() {
          _selectedEnglish = null;
          _selectedVietnamese = null;
          _checking = false;
        });
      });
    }
  }

  void _showCompletedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                color: Colors.orange,
                size: 65,
              ),
              const SizedBox(height: 12),
              const Text(
                'Hoàn thành!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Bạn đã nối đúng ${_pairs.length} cặp từ.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Điểm số: $_score',
                style: const TextStyle(
                  color: primary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                setState(() {
                  _started = false;
                });
              },
              child: const Text('Chơi lại'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildWordButton({
    required String text,
    required bool selected,
    required bool matched,
    required VoidCallback onTap,
  }) {
    Color backgroundColor = Colors.white;
    Color borderColor = const Color(0xFFE7E5F0);
    Color textColor = const Color(0xFF292943);

    if (matched) {
      backgroundColor = const Color(0xFFE5F8ED);
      borderColor = Colors.green;
      textColor = Colors.green;
    } else if (selected) {
      backgroundColor = const Color(0xFFEDEBFF);
      borderColor = primary;
      textColor = primary;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: matched ? null : onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 65),
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 12,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (matched)
                  const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 17,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGame(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
      ) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF5146E5), Color(0xFF8177F8)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.extension_rounded,
                color: Colors.white,
                size: 35,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NỐI TỪ VỰNG',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Ghép tiếng Anh với nghĩa tiếng Việt',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Điểm: $_score',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!_started)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.quiz_rounded,
                      size: 75,
                      color: primary,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Sẵn sàng thử thách?',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Chọn một từ tiếng Anh và một nghĩa tiếng Việt tương ứng.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () => _startGame(documents),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Bắt đầu chơi'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Đã nối đúng: ${_matchedIds.length}/${_pairs.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF292943),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _startGame(documents),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Chơi lại'),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text(
                          'TIẾNG ANH',
                          style: TextStyle(
                            color: primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          children: _englishWords.map((pair) {
                            return _buildWordButton(
                              text: pair.english,
                              selected: _selectedEnglish == pair.id,
                              matched: _matchedIds.contains(pair.id),
                              onTap: () => _selectEnglish(pair.id),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text(
                          'TIẾNG VIỆT',
                          style: TextStyle(
                            color: primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          children: _vietnameseWords.map((pair) {
                            return _buildWordButton(
                              text: pair.vietnamese,
                              selected: _selectedVietnamese == pair.id,
                              matched: _matchedIds.contains(pair.id),
                              onTap: () => _selectVietnamese(pair.id),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6FC),
      appBar: AppBar(
        title: const Text(
          'Trò chơi từ vựng',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestore.collection('vocabulary').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Không thể tải dữ liệu trò chơi.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primary),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          if (documents.isEmpty) {
            return const Center(
              child: Text('Chưa có dữ liệu từ vựng.'),
            );
          }

          return _buildGame(documents);
        },
      ),
    );
  }
}

class _WordPair {
  final String id;
  final String english;
  final String vietnamese;

  const _WordPair({
    required this.id,
    required this.english,
    required this.vietnamese,
  });
}
