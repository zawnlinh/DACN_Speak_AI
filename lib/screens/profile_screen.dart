
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speak_ai/screens/Login_Screen.dart';
import 'package:speak_ai/screens/progress_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();

  static const Color primary = Color(0xFF1976D2);
  static const Color background = Color(0xFFF8FAFC);

  User? get user => FirebaseAuth.instance.currentUser;

  String get name => user?.displayName ?? 'Người dùng';
  String get email => user?.email ?? 'Chưa có email';

  // Cập nhật ảnh đại diện lên Firebase Storage
  Future<void> _changeAvatar(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (image == null || user == null) return;

      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      final file = File(image.path);

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('avatars/${currentUser.uid}.jpg');

      await storageRef.putFile(file);

      final imageUrl = await storageRef.getDownloadURL();

      await currentUser.updatePhotoURL(imageUrl);
      await currentUser.reload();

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cập nhật ảnh đại diện thành công'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không thể cập nhật ảnh: $e'),
        ),
      );
    }
  }

  // Xóa ảnh đại diện
  Future<void> _deleteAvatar() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      await currentUser.updatePhotoURL(null);

      try {
        await FirebaseStorage.instance
            .ref()
            .child('avatars/${currentUser.uid}.jpg')
            .delete();
      } catch (_) {
        // Ảnh trên Storage có thể chưa tồn tại.
      }

      await currentUser.reload();

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa ảnh đại diện'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể xóa ảnh: $e')),
      );
    }
  }

  // Chọn ảnh đại diện
  void _showAvatarOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'Thay đổi ảnh đại diện',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: primary,
              ),
              title: const Text('Chọn từ thư viện'),
              onTap: () {
                Navigator.pop(sheetContext);
                _changeAvatar(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.camera_alt_outlined,
                color: primary,
              ),
              title: const Text('Chụp ảnh bằng camera'),
              onTap: () {
                Navigator.pop(sheetContext);
                _changeAvatar(ImageSource.camera);
              },
            ),
            if (user?.photoURL != null)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
                title: const Text('Xóa ảnh đại diện'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _deleteAvatar();
                },
              ),
          ],
        ),
      ),
    );
  }

  // Hiển thị điểm phát âm trung bình từ Firestore
  Widget _buildPronunciationScore() {
    final uid = user?.uid;

    if (uid == null) {
      return const Text(
        '0.0/100',
        style: TextStyle(
          color: Color(0xFF7895B8),
          fontSize: 15,
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('pronunciation_history')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Không tải được điểm',
            style: TextStyle(
              color: Color(0xFF7895B8),
              fontSize: 13,
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            width: 70,
            height: 20,
            child: LinearProgressIndicator(),
          );
        }

        final scores = snapshot.data?.docs
            .map((doc) => doc.data()['score'])
            .whereType<num>()
            .map((score) => score.toDouble())
            .toList() ??
            [];

        final average = scores.isEmpty
            ? 0.0
            : scores.reduce((a, b) => a + b) / scores.length;

        return Text(
          '${average.toStringAsFixed(1)}/100',
          style: const TextStyle(
            color: Color(0xFF7895B8),
            fontSize: 15,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = user;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: primary,
            size: 20,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Hồ sơ cá nhân',
          style: TextStyle(
            color: primary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
        children: [
          // Avatar và thông tin người dùng
          Row(
            children: [
              GestureDetector(
                onTap: _showAvatarOptions,
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: const Color(0xFFDCEBFF),
                        backgroundImage: currentUser?.photoURL != null
                            ? NetworkImage(currentUser!.photoURL!)
                            : null,
                        child: currentUser?.photoURL == null
                            ? const Icon(
                          Icons.person,
                          size: 42,
                          color: primary,
                        )
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: primary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      email,
                      style: const TextStyle(
                        color: Color(0xFF7895B8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Điểm phát âm trung bình
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: const Color(0xFFEAF2FC),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Điểm phát âm trung bình',
                  style: TextStyle(
                    color: primary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const SizedBox(width: 5),
                    _buildPronunciationScore(),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _scoreBar(18),
                        const SizedBox(width: 3),
                        _scoreBar(27),
                        const SizedBox(width: 3),
                        _scoreBar(36),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Các chức năng hồ sơ
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFF0F4F9),
              ),
            ),
            child: Column(
              children: [
                _menuItem(
                  Icons.history,
                  'Lịch sử học tập',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ProgressScreen(),
                      ),
                    );
                  },
                ),
                _divider(),
                _menuItem(
                  Icons.notifications_none,
                  'Cài đặt thông báo',
                  onTap: () {},
                ),
                _divider(),
                _menuItem(
                  Icons.language,
                  'Ngôn ngữ',
                  trailingText: 'Tiếng Việt',
                  onTap: _showLanguageDialog,
                ),
                _divider(),
                _menuItem(
                  Icons.help_outline,
                  'Trợ giúp & hỗ trợ',
                  onTap: () {},
                ),
                _divider(),
                _menuItem(
                  Icons.star_border,
                  'Đánh giá ứng dụng',
                  onTap: () {},
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Đăng xuất
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: _showLogoutDialog,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(
                  color: Color(0xFFFFD5D9),
                ),
                shape: const StadiumBorder(),
                backgroundColor: Colors.white,
              ),
              child: const Text(
                'Đăng xuất',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreBar(double height) {
    return Container(
      width: 7,
      height: height,
      decoration: BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _divider() {
    return const Divider(
      height: 1,
      indent: 45,
      endIndent: 12,
      color: Color(0xFFF0F3F8),
    );
  }

  Widget _menuItem(
      IconData icon,
      String title, {
        String? trailingText,
        required VoidCallback onTap,
      }) {
    return ListTile(
      minVerticalPadding: 14,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 4,
      ),
      leading: Icon(
        icon,
        color: primary,
        size: 24,
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF315B91),
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            Text(
              trailingText,
              style: const TextStyle(
                color: Color(0xFF7895B8),
                fontSize: 13,
              ),
            ),
          const SizedBox(width: 10),
          const Icon(
            Icons.chevron_right,
            size: 21,
            color: Color(0xFF86A7CE),
          ),
        ],
      ),
      onTap: onTap,
    );
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Chọn ngôn ngữ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Tiếng Việt'),
              onTap: () => Navigator.pop(dialogContext),
            ),
            ListTile(
              title: const Text('English'),
              onTap: () => Navigator.pop(dialogContext),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text(
          'Bạn có chắc chắn muốn đăng xuất không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);

              await FirebaseAuth.instance.signOut();

              if (!mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (context) => LoginScreen(),
                ),
                    (route) => false,
              );
            },
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
  }
}
