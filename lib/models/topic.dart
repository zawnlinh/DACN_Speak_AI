import 'package:flutter/material.dart';

class Topic {
  final String id;
  final String title;
  final String subtitle;
  final String icon;
  final String color;
  final double progress;

  const Topic({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.progress,
  });

  IconData get iconData {
    switch (icon) {
      case 'chat':
        return Icons.chat_bubble_rounded;
      case 'flight':
        return Icons.flight_rounded;
      case 'work':
        return Icons.work_rounded;
      case 'restaurant':
        return Icons.restaurant_rounded;
      case 'school':
        return Icons.school_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'family':
        return Icons.family_restroom_rounded;
      case 'interview':
        return Icons.record_voice_over_rounded;
      case 'phone':
        return Icons.phone_rounded;
      case 'friends':
        return Icons.people_rounded;
      case 'technology':
        return Icons.computer_rounded;
      case 'music':
        return Icons.music_note_rounded;
      case 'sports':
        return Icons.sports_soccer_rounded;
      case 'business':
        return Icons.business_center_rounded;
      default:
        return Icons.menu_book_rounded;
    }
  }

  Color get colorData {
    switch (color) {
      case 'blue':
        return Colors.blue;
      case 'green':
        return Colors.green;
      case 'orange':
        return Colors.orange;
      case 'red':
        return Colors.red;
      case 'purple':
        return Colors.purple;
      case 'pink':
        return Colors.pink;
      case 'teal':
        return Colors.teal;
      case 'indigo':
        return Colors.indigo;
      case 'cyan':
        return Colors.cyan;
      default:
        return Colors.blue;
    }
  }
}