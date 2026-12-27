import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class StreakService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String _dateKey(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  DocumentReference<Map<String, dynamic>> get _streakRef {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return _db
        .collection('users')
        .doc(uid)
        .collection('study_stats')
        .doc('streak');
  }

  // Ghi nhận ngày học
  Future<void> recordStudyDay() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final today = DateTime.now();
    final todayKey = _dateKey(today);
    final yesterdayKey = _dateKey(
      today.subtract(const Duration(days: 1)),
    );

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(_streakRef);

      final data = snapshot.data() ?? {};

      final lastStudyDate =
          data['lastStudyDate']?.toString() ?? '';

      final oldStreak =
          (data['currentStreak'] as num?)?.toInt() ?? 0;

      final longestStreak =
          (data['longestStreak'] as num?)?.toInt() ?? 0;

      int newStreak;

      if (lastStudyDate == todayKey) {
        // Đã học hôm nay, không tăng thêm
        newStreak = oldStreak;
      } else if (lastStudyDate == yesterdayKey) {
        // Học liên tiếp ngày hôm qua và hôm nay
        newStreak = oldStreak + 1;
      } else {
        // Bỏ lỡ ít nhất một ngày hoặc học lần đầu
        newStreak = 1;
      }

      transaction.set(
        _streakRef,
        {
          'currentStreak': newStreak,
          'longestStreak':
          newStreak > longestStreak
              ? newStreak
              : longestStreak,
          'lastStudyDate': todayKey,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    });
  }

  // Lấy chuỗi ngày học và tự hiển thị 0 nếu đã bỏ lỡ một ngày
  Stream<int> getStreakStream() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Stream.value(0);
    }

    return _streakRef.snapshots().map((snapshot) {
      if (!snapshot.exists) return 0;

      final data = snapshot.data() ?? {};

      final lastStudyDate =
          data['lastStudyDate']?.toString() ?? '';

      final currentStreak =
          (data['currentStreak'] as num?)?.toInt() ?? 0;

      final today = DateTime.now();
      final todayKey = _dateKey(today);
      final yesterdayKey = _dateKey(
        today.subtract(const Duration(days: 1)),
      );

      if (lastStudyDate == todayKey ||
          lastStudyDate == yesterdayKey) {
        return currentStreak;
      }

      return 0;
    });
  }
}