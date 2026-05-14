import 'package:flutter/material.dart';

class DeliveryUi {
  static const background = Color(0xFF0B1317);
  static const panel = Color(0xFF112028);
  static const panelAlt = Color(0xFF162A34);
  static const border = Color(0x214DE1E6);
  static const textPrimary = Color(0xFFF2FBFC);
  static const textSecondary = Color(0xCCE1F1F3);
  static const textMuted = Color(0x99D0E3E7);
  static const accent = Color(0xFF58D2BE);
  static const accentSoft = Color(0xFFB6FFF1);
  static const warning = Color(0xFFFFC76B);
  static const danger = Color(0xFFFF847D);
  static const success = Color(0xFF71E3A4);
  static const info = Color(0xFF7CC8FF);

  static BorderRadius get radiusLg => BorderRadius.circular(26);
  static BorderRadius get radiusMd => BorderRadius.circular(18);
  static BorderRadius get radiusSm => BorderRadius.circular(14);

  static List<BoxShadow> get shadow => const [
    BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 12)),
  ];

  static Color statusTone(String status) {
    switch (status) {
      case 'assigned':
        return warning;
      case 'accepted':
        return info;
      case 'picked_up':
        return accent;
      case 'on_the_way':
        return accentSoft;
      case 'delivered':
        return success;
      case 'cancelled':
        return danger;
      default:
        return textMuted;
    }
  }

  static String statusLabel(String status) {
    switch (status) {
      case 'assigned':
        return 'Assigned';
      case 'accepted':
        return 'Accepted';
      case 'picked_up':
        return 'Picked Up';
      case 'on_the_way':
        return 'On the Way';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status.replaceAll('_', ' ').trim();
    }
  }
}
