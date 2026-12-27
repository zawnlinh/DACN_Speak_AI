
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/topic.dart';

class TopicService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Lấy tất cả Topic và theo dõi tiến độ theo thời gian thực.
  Stream<List<Topic>> getTopics() {
    late StreamController<List<Topic>> controller;

    StreamSubscription? topicsSubscription;
    StreamSubscription? progressSubscription;

    List<QueryDocumentSnapshot<Map<String, dynamic>>> topicDocs = [];
    Map<String, double> progressMap = {};

    bool topicsLoaded = false;
    bool progressLoaded = false;

    void emitData() {
      if (!topicsLoaded || !progressLoaded || controller.isClosed) {
        return;
      }

      final topics = topicDocs.map((doc) {
        final data = doc.data();

        return Topic(
          id: doc.id,
          title: data['title']?.toString() ?? '',
          subtitle: data['subtitle']?.toString() ?? '',
          icon: data['icon']?.toString() ?? 'chat',
          color: data['color']?.toString() ?? 'blue',
          progress: (progressMap[doc.id] ?? 0.0)
              .clamp(0.0, 1.0)
              .toDouble(),
        );
      }).toList();

      controller.add(topics);
    }

    controller = StreamController<List<Topic>>(
      onListen: () {
        final uid = FirebaseAuth.instance.currentUser?.uid;

        topicsSubscription = _db
            .collection('Topics')
            .snapshots()
            .listen(
              (snapshot) {
            topicDocs = snapshot.docs;
            topicsLoaded = true;
            emitData();
          },
          onError: controller.addError,
        );

        if (uid == null) {
          progressLoaded = true;
          emitData();
          return;
        }

        progressSubscription = _db
            .collection('users')
            .doc(uid)
            .collection('topic_progress')
            .snapshots()
            .listen(
              (snapshot) {
            progressMap = {};

            for (final doc in snapshot.docs) {
              final value = doc.data()['progress'];

              progressMap[doc.id] =
                  (value as num?)?.toDouble() ?? 0.0;
            }

            progressLoaded = true;
            emitData();
          },
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await topicsSubscription?.cancel();
        await progressSubscription?.cancel();
      },
    );

    return controller.stream;
  }

  // Hoàn thành một bài học, không cộng trùng khi học lại.
  Future<void> completeLesson({
    required String topicId,
    required String lessonId,
    required int totalLessons,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Bạn chưa đăng nhập.');
    }

    if (topicId.isEmpty || lessonId.isEmpty) {
      throw Exception('Thiếu thông tin Topic hoặc bài học.');
    }

    if (totalLessons <= 0) {
      throw Exception('Tổng số bài học không hợp lệ.');
    }

    final progressRef = _db
        .collection('users')
        .doc(user.uid)
        .collection('topic_progress')
        .doc(topicId);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(progressRef);
      final data = snapshot.data() ?? {};

      final completedLessonIds = List<String>.from(
        data['completedLessonIds'] ?? [],
      );

      if (!completedLessonIds.contains(lessonId)) {
        completedLessonIds.add(lessonId);
      }

      final completedLessons = completedLessonIds.length;

      final progress = (completedLessons / totalLessons)
          .clamp(0.0, 1.0)
          .toDouble();

      transaction.set(
        progressRef,
        {
          'topicId': topicId,
          'completedLessonIds': completedLessonIds,
          'completedLessons': completedLessons,
          'totalLessons': totalLessons,
          'progress': progress,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }
}
