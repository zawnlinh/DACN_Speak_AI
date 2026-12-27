
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../services/topic_service.dart';
import '../services/pronunciation_service.dart';
import 'result_screen.dart';

class RecordingScreen extends StatefulWidget {
  final String sentence;
  final int currentLesson;
  final int totalLessons;

  final String topicId;
  final String lessonId;
  final String topicTitle;
  final String lessonTitle;

  const RecordingScreen({
    super.key,
    required this.sentence,
    this.currentLesson = 1,
    this.totalLessons = 1,
    this.topicId = '',
    this.lessonId = '',
    this.topicTitle = 'Chủ đề',
    this.lessonTitle = 'Bài học',
  });

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen> {
  final AudioRecorder _audioRecorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();

  bool _isRecording = false;
  bool _isAnalyzing = false;
  bool _isPlaying = false;
  bool _isPlayingSample = false;

  String? _audioPath;

  DateTime? _recordingStartTime;

  Duration _audioDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setCompletionHandler(() {
        if (mounted) {
          setState(() {
            _isPlayingSample = false;
          });
        }
      });

      _flutterTts.setErrorHandler((message) {
        if (mounted) {
          setState(() {
            _isPlayingSample = false;
          });
          _showMessage('Không thể phát câu mẫu: $message');
        }
      });
    } catch (e) {
      debugPrint('Lỗi khởi tạo TTS: $e');
    }
  }

  @override
  void dispose() {
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    _flutterTts.stop();
    super.dispose();
  }

  // Bắt đầu ghi âm.
  Future<void> _startRecording() async {
    if (_isAnalyzing) return;

    try {
      final hasPermission = await _audioRecorder.hasPermission();

      if (!hasPermission) {
        _showMessage('Vui lòng cấp quyền sử dụng micro.');
        return;
      }

      await _audioPlayer.stop();

      await _flutterTts.stop();

      final directory = await getApplicationDocumentsDirectory();

      final fileName =
          'recording_${DateTime.now().millisecondsSinceEpoch}.m4a';

      final path = '${directory.path}/$fileName';

      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
          numChannels: 1,
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
        ),
        path: path,
      );

      _recordingStartTime = DateTime.now();

      if (!mounted) return;

      setState(() {
        _audioPath = null;
        _isRecording = true;
        _isPlaying = false;
        _audioDuration = Duration.zero;
      });
    } catch (e) {
      _showMessage('Không thể bắt đầu ghi âm: $e');
    }
  }

  // Dừng ghi âm.
  Future<void> _stopRecording() async {
    try {
      final path = await _audioRecorder.stop();

      if (mounted) {
        setState(() {
          _isRecording = false;
        });
      }

      if (path == null) {
        _showMessage('Không tìm thấy file ghi âm.');
        return;
      }

      final file = File(path);

      if (!await file.exists()) {
        _showMessage('File ghi âm không tồn tại.');
        return;
      }

      final fileSize = await file.length();

      if (fileSize < 1000) {
        if (mounted) {
          setState(() {
            _audioPath = null;
          });
        }

        _showMessage('Bản ghi quá ngắn. Hãy thử ghi âm lại.');
        return;
      }

      if (_recordingStartTime != null) {
        _audioDuration =
            DateTime.now().difference(_recordingStartTime!);
      }

      if (!mounted) return;

      setState(() {
        _audioPath = path;
      });

      _showMessage('Đã ghi âm thành công.');
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRecording = false;
        });
      }

      _showMessage('Lỗi khi dừng ghi âm: $e');
    }
  }

  // Phát lại bản ghi.
  Future<void> _playRecording() async {
    if (_audioPath == null) {
      _showMessage('Bạn chưa có bản ghi âm.');
      return;
    }

    if (_isPlaying) return;

    try {
      await _audioPlayer.setFilePath(_audioPath!);

      if (!mounted) return;

      setState(() {
        _isPlaying = true;
      });

      await _audioPlayer.play();

      if (!mounted) return;

      setState(() {
        _isPlaying = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
        });
      }

      _showMessage('Không thể phát bản ghi: $e');
    }
  }

  // Nghe câu mẫu bằng Text To Speech.
  Future<void> _playSample() async {
    if (_isPlayingSample) {
      await _flutterTts.stop();

      if (mounted) {
        setState(() {
          _isPlayingSample = false;
        });
      }

      return;
    }

    try {
      if (widget.sentence.trim().isEmpty) {
        _showMessage('Không có nội dung câu mẫu.');
        return;
      }

      await _flutterTts.stop();

      if (!mounted) return;

      setState(() {
        _isPlayingSample = true;
      });

      await _flutterTts.speak(widget.sentence);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isPlayingSample = false;
        });
      }

      _showMessage('Không thể phát câu mẫu: $e');
    }
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  // Lưu lịch sử luyện phát âm.
  Future<void> _saveHistory(
      Map<String, dynamic> result,
      ) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Bạn chưa đăng nhập.');
    }

    final scores = result['scores'] is Map
        ? Map<String, dynamic>.from(result['scores'])
        : <String, dynamic>{};

    final score = _toDouble(
      result['score'] ?? scores['total'],
    );

    final accuracy = _toDouble(
      result['accuracy'] ?? scores['accuracy'],
    );

    final fluency = _toDouble(
      result['fluency'] ?? scores['fluency'],
    );

    final prosodic = _toDouble(
      result['prosodic'] ?? scores['prosodic'],
    );

    final transcript = result['transcribe'] ??
        result['transcript'] ??
        result['recognized_text'] ??
        result['recognizedText'] ??
        '';

    final historyRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('pronunciation_history');

    await historyRef.add({
      'topicId': widget.topicId,
      'lessonId': widget.lessonId,

      'topicTitle': widget.topicTitle,
      'lessonTitle': widget.lessonTitle,

      'currentLesson': widget.currentLesson,
      'totalLessons': widget.totalLessons,

      'sentence': widget.sentence,

      'score': score,
      'accuracy': accuracy,
      'fluency': fluency,
      'prosodic': prosodic,

      'transcript': transcript,
      'transcribe': transcript,

      'feedback': result['feedback'] ?? '',
      'reasons': result['reasons'] ?? [],
      'wordsWithErrors': result['wordsWithErrors'] ?? [],

      'reliable': result['reliable'] ?? false,

      'audioDuration': _audioDuration.inSeconds,

      'completed': true,

      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Nộp bài, phân tích, lưu lịch sử và cập nhật tiến độ.
  Future<void> _submitRecording() async {
    if (_isAnalyzing) return;

    if (_audioPath == null) {
      _showMessage('Vui lòng ghi âm trước khi nộp bài.');
      return;
    }

    if (_isRecording) {
      _showMessage('Vui lòng dừng ghi âm trước.');
      return;
    }

    setState(() {
      _isAnalyzing = true;
    });

    try {
      final file = File(_audioPath!);

      if (!await file.exists()) {
        throw Exception('File ghi âm không tồn tại.');
      }

      // Bước 1: Phân tích giọng nói.
      final result = await PronunciationService.analyze(
        audioFile: file,
        expectedText: widget.sentence,
        lang: 'en',
      );

      // Bước 2: Lưu lịch sử luyện phát âm.
      await _saveHistory(result);

      // Bước 3: Cập nhật tiến độ Topic.
      if (widget.topicId.isNotEmpty &&
          widget.lessonId.isNotEmpty) {
        await TopicService().completeLesson(
          topicId: widget.topicId,
          lessonId: widget.lessonId,
          totalLessons: widget.totalLessons,
        );
      }

      if (!mounted) return;

      // Bước 4: Chuyển sang màn hình kết quả.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultScreen(
            sentence: widget.sentence,
            audioPath: _audioPath!,
            pronunciationResult: result,
          ),
        ),
      );
    } catch (e) {
      _showMessage('Không thể xử lý kết quả: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Luyện phát âm'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 20),

              Text(
                widget.topicTitle,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                widget.lessonTitle,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 35),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.record_voice_over,
                      size: 45,
                      color: Colors.blue,
                    ),

                    const SizedBox(height: 20),

                    Text(
                      widget.sentence,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 20),

                    OutlinedButton.icon(
                      onPressed: _isAnalyzing ? null : _playSample,
                      icon: Icon(
                        _isPlayingSample
                            ? Icons.stop
                            : Icons.volume_up,
                      ),
                      label: Text(
                        _isPlayingSample
                            ? 'Dừng câu mẫu'
                            : 'Nghe câu mẫu',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 35),

              if (_isRecording)
                const Text(
                  'Đang ghi âm...',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                )
              else if (_audioPath != null)
                const Text(
                  'Đã ghi âm xong',
                  style: TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                )
              else
                const Text(
                  'Nhấn nút bên dưới để bắt đầu',
                  style: TextStyle(fontSize: 16),
                ),

              const SizedBox(height: 20),

              GestureDetector(
                onTap: _isAnalyzing
                    ? null
                    : (_isRecording
                    ? _stopRecording
                    : _startRecording),
                child: Container(
                  width: 85,
                  height: 85,
                  decoration: BoxDecoration(
                    color: _isRecording
                        ? Colors.red
                        : Colors.blue,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isRecording
                        ? Icons.stop
                        : Icons.mic,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),

              const SizedBox(height: 15),

              Text(
                _isRecording
                    ? 'Dừng ghi âm'
                    : 'Bắt đầu ghi âm',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 20),

              if (_audioPath != null && !_isRecording)
                OutlinedButton.icon(
                  onPressed: _isPlaying
                      ? null
                      : _playRecording,
                  icon: Icon(
                    _isPlaying
                        ? Icons.volume_up
                        : Icons.play_arrow,
                  ),
                  label: Text(
                    _isPlaying
                        ? 'Đang phát bản ghi'
                        : 'Nghe lại bản ghi',
                  ),
                ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _audioPath != null &&
                      !_isRecording &&
                      !_isAnalyzing
                      ? _submitRecording
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isAnalyzing
                      ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'Nộp bài và xem kết quả',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
