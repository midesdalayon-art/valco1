import 'package:flutter/material.dart';

class BaristaUi {
  static const background = Color(0xFF140B08);
  static const panel = Color(0xFF22130E);
  static const panelAlt = Color(0xFF1B100C);
  static const border = Color(0x22F5EDE0);
  static const textPrimary = Color(0xFFF8EFE4);
  static const textSecondary = Color(0xCCF5EDE0);
  static const textMuted = Color(0x99F5EDE0);
  static const accent = Color(0xFFD8A251);
  static const warning = Color(0xFFFFC66B);
  static const success = Color(0xFF8BDB98);
  static const danger = Color(0xFFFF8E84);
  static const info = Color(0xFF84C1FF);

  static BorderRadius get radiusLg => BorderRadius.circular(24);
  static BorderRadius get radiusMd => BorderRadius.circular(18);
  static BorderRadius get radiusSm => BorderRadius.circular(14);

  static Color statusTone(String status) {
    switch (status) {
      case 'pending_payment':
      case 'paid':
        return warning;
      case 'preparing':
        return info;
      case 'ready':
        return success;
      case 'cancelled':
        return danger;
      default:
        return textMuted;
    }
  }

  static String statusLabel(String status) {
    if (status.isEmpty) return 'Unknown';
    return status
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }
}
