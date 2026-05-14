import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (status) {
      'pending_payment' ||
      'paid' => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      'preparing' => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      'ready' => (scheme.primaryContainer, scheme.onPrimaryContainer),
      'completed' => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      _ => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    };

    return Chip(
      label: Text(_format(status)),
      backgroundColor: background,
      labelStyle: TextStyle(color: foreground, fontWeight: FontWeight.w600),
      side: BorderSide.none,
    );
  }

  String _format(String value) {
    return value
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }
}
