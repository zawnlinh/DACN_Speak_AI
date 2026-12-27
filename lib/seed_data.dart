
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> seedLessons() async {
  try {
    final jsonString = await rootBundle.loadString(
      'assets/data/lessons.json',
    );

    final List<dynamic> lessons = jsonDecode(jsonString);
    final firestore = FirebaseFirestore.instance;

    for (int start = 0; start < lessons.length; start += 400) {
      final batch = firestore.batch();
      final end = (start + 400 < lessons.length)
          ? start + 400
          : lessons.length;

      for (int i = start; i < end; i++) {
        final doc = firestore
            .collection('lessons')
            .doc('lesson_${(i + 1).toString().padLeft(3, '0')}');

        batch.set(
          doc,
          Map<String, dynamic>.from(lessons[i]),
        );
      }

      await batch.commit();
    }

    print('Đã tải ${lessons.length} bài học lên Firestore!');
  } catch (e) {
    print('Lỗi tải dữ liệu bài học: $e');
  }
}
