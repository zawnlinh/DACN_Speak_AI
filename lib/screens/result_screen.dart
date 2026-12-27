
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

class ResultScreen extends StatefulWidget {
  final String sentence;
  final String audioPath;
  final Map<String, dynamic> pronunciationResult;

  const ResultScreen({
    super.key,
    required this.sentence,
    required this.audioPath,
    required this.pronunciationResult,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _isPlaying = false;

  Map<String, dynamic> get _scores {
    final value = widget.pronunciationResult['scores'];
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  Map<String, dynamic> get _differences {
    final value = widget.pronunciationResult['differences'];
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  Map<String, dynamic> get _audioQuality {
    final value = widget.pronunciationResult['audio_quality'];
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }

  bool get _isReliable {
    return widget.pronunciationResult['reliable'] == true;
  }

  double _number(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    if (value is String) {
      return double.tryParse(value) ?? 0;
    }

    return 0;
  }

  double _getScore(String key) {
    return _number(_scores[key]).clamp(0, 100).toDouble();
  }

  // Lấy nội dung thực tế người dùng nói từ backend.
  String _getTranscript() {
    final result = widget.pronunciationResult;
    final differences = _differences;

    final candidates = [
      result['transcribe'],
      result['transcript'],
      result['recognized_text'],
      result['recognizedText'],
      result['text'],
      differences['transcribe'],
      differences['transcript'],
      differences['recognized_text'],
      differences['recognizedText'],
    ];

    for (final value in candidates) {
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }

    return 'Chưa nhận diện được nội dung giọng nói. '
        'Hãy kiểm tra micro và thử ghi âm lại.';
  }

  String _getFeedback() {
    final value = widget.pronunciationResult['feedback'];

    if (value != null && value.toString().trim().isNotEmpty) {
      return value.toString();
    }

    final differenceFeedback = _differences['feedback'];

    if (differenceFeedback != null &&
        differenceFeedback.toString().trim().isNotEmpty) {
      return differenceFeedback.toString();
    }

    return 'Hãy tiếp tục luyện tập phát âm.';
  }

  List<String> _getReasons() {
    final value = widget.pronunciationResult['reasons'];

    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }

    return [];
  }

  List<String> _getWordsWithErrors() {
    final value = _differences['words_with_errors'] ??
        widget.pronunciationResult['words_with_errors'];

    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }

    return [];
  }

  Future<void> _playAudio() async {
    try {
      final file = File(widget.audioPath);

      if (!await file.exists()) {
        _showMessage('Không tìm thấy file ghi âm');
        return;
      }

      if (_isPlaying) {
        await _audioPlayer.stop();
        if (mounted) {
          setState(() => _isPlaying = false);
        }
        return;
      }

      await _audioPlayer.play(
        DeviceFileSource(widget.audioPath),
      );

      if (mounted) {
        setState(() => _isPlaying = true);
      }
    } catch (e) {
      _showMessage('Không thể phát bản ghi âm: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildScore(
      String title,
      double value,
      Color color,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '${value.toStringAsFixed(1)}/100',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: value / 100,
              minHeight: 8,
              color: color,
              backgroundColor: Colors.grey.shade200,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnreliableMessage() {
    final reasons = _getReasons();
    final words = _getWordsWithErrors();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.orange.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Colors.orange.shade800,
                size: 28,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Chưa thể đánh giá chính xác',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Bản ghi âm chưa đủ điều kiện để đánh giá đáng tin cậy. '
                'Bạn hãy thử ghi âm lại.',
          ),
          if (reasons.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Nguyên nhân:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            ...reasons.map(
                  (reason) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text('• $reason'),
              ),
            ),
          ],
          if (words.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Từ cần luyện tập:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(words.join(', ')),
          ],
        ],
      ),
    );
  }

  Widget _buildReliableResult() {
    final score = _getScore('total');
    final accuracy = _getScore('accuracy');
    final fluency = _getScore('fluency');
    final prosodic = _getScore('prosodic');

    return Column(
      children: [
        Container(
          width: 155,
          height: 155,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.green,
              width: 7,
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  score.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const Text('/100'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          score >= 80
              ? 'Great job!'
              : score >= 60
              ? 'Good job!'
              : 'Keep practicing!',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Bạn đã hoàn thành bài luyện nói!',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 30),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Đánh giá chi tiết:',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 18),
        _buildScore('Độ chính xác', accuracy, Colors.green),
        _buildScore('Độ trôi chảy', fluency, Colors.purple),
        _buildScore('Ngữ điệu', prosodic, Colors.orange),
      ],
    );
  }


  // Hiển thị câu mẫu và nội dung nhận diện từ bản ghi âm.
  Widget _buildSentenceSection() {
    final transcript = _getTranscript();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F6FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Câu mẫu:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            widget.sentence,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 18),

          // Nội dung người dùng thực sự nói.
          const Text(
            'Bạn đã nói:',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.green.shade300,
              ),
            ),
            child: SelectableText(
              transcript,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.black87,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Nhận xét:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(_getFeedback()),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _playAudio,
              icon: Icon(
                _isPlaying ? Icons.stop : Icons.play_arrow,
              ),
              label: Text(
                _isPlaying
                    ? 'Dừng phát bản ghi âm'
                    : 'Nghe lại bản ghi âm',
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Kết quả phát âm'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF123B70),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const SizedBox(height: 12),
            if (_isReliable)
              _buildReliableResult()
            else
              _buildUnreliableMessage(),
            const SizedBox(height: 22),
            _buildSentenceSection(),
            const SizedBox(height: 16),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  final navigator = Navigator.of(context);

                  // Quay về LessonDetailScreen
                  navigator.pop();
                  navigator.pop();

                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF123B70),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Tiếp tục học'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('Luyện tập lại'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
