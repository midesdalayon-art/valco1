import 'package:flutter/material.dart';

import '../../models/delivery_order.dart';
import '../../screens/delivery/delivery_ui.dart';

class DeliveryStatusTimeline extends StatelessWidget {
  const DeliveryStatusTimeline({super.key, required this.timeline});

  final List<DeliveryTimelinePoint> timeline;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: timeline.map((point) {
        final tone = DeliveryUi.statusTone(point.status);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      point.label,
                      style: const TextStyle(
                        color: DeliveryUi.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(point.timestamp),
                      style: const TextStyle(
                        color: DeliveryUi.textMuted,
                        fontSize: 12.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return 'Waiting for update';
    final local = value.toLocal();
    final hour = local.hour == 0
        ? 12
        : local.hour > 12
        ? local.hour - 12
        : local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final suffix = local.hour >= 12 ? 'PM' : 'AM';
    return '${local.month}/${local.day}/${local.year} $hour:$minute $suffix';
  }
}
