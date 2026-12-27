
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class PronunciationService {
  // Dùng khi chạy Android Emulator.
  static const String baseUrl = 'http://10.0.2.2:8000';



  static Future<Map<String, dynamic>> analyze({
    required File audioFile,
    required String expectedText,
    String lang = 'en',
  }) async {
    if (!await audioFile.exists()) {
      throw Exception('Không tìm thấy file ghi âm');
    }

    if (expectedText.trim().isEmpty) {
      throw Exception('Câu mẫu không được để trống');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/pronunciation'),
    );

    request.fields['expected_text'] = expectedText.trim();
    request.fields['lang'] = lang;

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        audioFile.path,
      ),
    );

    debugPrint('========== OPENPRONOUNCE REQUEST ==========');
    debugPrint('Expected text: ${expectedText.trim()}');
    debugPrint('Audio path: ${audioFile.path}');
    debugPrint('Audio size: ${await audioFile.length()} bytes');

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 180),
    );

    final response = await http.Response.fromStream(
      streamedResponse,
    );

    debugPrint('HTTP status: ${response.statusCode}');

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        'OpenPronounce lỗi ${response.statusCode}: ${response.body}',
      );
    }

    final decoded = jsonDecode(
      utf8.decode(response.bodyBytes),
    );

    if (decoded is! Map) {
      throw Exception('Dữ liệu OpenPronounce không hợp lệ');
    }

    final result = Map<String, dynamic>.from(decoded);

    debugPrint('========== OPENPRONOUNCE RESULT ==========');
    debugPrint(
      const JsonEncoder.withIndent('  ').convert(result),
    );
    debugPrint('==========================================');

    return result;
  }
}
