import 'dart:async';

import 'package:flutter/material.dart';

class TimerChip extends StatefulWidget {
  const TimerChip({super.key, required this.timestamp});

  final DateTime timestamp;

  @override
  State<TimerChip> createState() => _TimerChipState();
}

class _TimerChipState extends State<TimerChip> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text(_label(widget.timestamp)));
  }

  String _label(DateTime timestamp) {
    final difference = DateTime.now().difference(timestamp);
    if (difference.inMinutes < 1) {
      return 'Just now';
    }
    if (difference.inHours < 1) {
      final minutes = difference.inMinutes;
      return '$minutes min ago';
    }
    if (difference.inDays < 1) {
      final hours = difference.inHours;
      return '$hours hr ago';
    }
    final days = difference.inDays;
    return '$days day${days == 1 ? '' : 's'} ago';
  }
}
