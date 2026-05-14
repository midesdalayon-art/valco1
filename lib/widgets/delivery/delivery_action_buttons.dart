import 'package:flutter/material.dart';

import '../../models/delivery_order.dart';
import '../../screens/delivery/delivery_ui.dart';

class DeliveryActionButtons extends StatelessWidget {
  const DeliveryActionButtons({
    super.key,
    required this.order,
    required this.isBusy,
    required this.onAccept,
    required this.onPickedUp,
    required this.onOnTheWay,
    required this.onDelivered,
    required this.onAddNotes,
  });

  final DeliveryOrder order;
  final bool isBusy;
  final Future<void> Function() onAccept;
  final Future<void> Function() onPickedUp;
  final Future<void> Function() onOnTheWay;
  final Future<void> Function() onDelivered;
  final Future<void> Function() onAddNotes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (order.canAccept)
          _ActionButton(
            label: 'Accept Delivery',
            icon: Icons.assignment_turned_in_outlined,
            color: DeliveryUi.info,
            onPressed: isBusy ? null : onAccept,
          ),
        if (order.canPickUp) ...[
          _ActionButton(
            label: 'Mark Picked Up',
            icon: Icons.shopping_bag_outlined,
            color: DeliveryUi.warning,
            onPressed: isBusy ? null : onPickedUp,
          ),
          const SizedBox(height: 10),
        ],
        if (order.canMarkOnTheWay) ...[
          _ActionButton(
            label: 'Mark On The Way',
            icon: Icons.two_wheeler_outlined,
            color: DeliveryUi.accent,
            onPressed: isBusy ? null : onOnTheWay,
          ),
          const SizedBox(height: 10),
        ],
        if (order.canMarkDelivered) ...[
          _ActionButton(
            label: 'Mark Delivered',
            icon: Icons.check_circle_outline,
            color: DeliveryUi.success,
            onPressed: isBusy ? null : onDelivered,
          ),
          const SizedBox(height: 10),
        ],
        _ActionButton(
          label: 'Update Delivery Notes',
          icon: Icons.edit_note_outlined,
          color: DeliveryUi.accentSoft,
          onPressed: isBusy || order.isDelivered || order.isCancelled
              ? null
              : onAddNotes,
          outlined: true,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.outlined = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Future<void> Function()? onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final button = outlined
        ? OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, color: color),
            label: Text(label),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: color,
              side: BorderSide(color: color.withValues(alpha: 0.35)),
              shape: RoundedRectangleBorder(
                borderRadius: DeliveryUi.radiusMd,
              ),
            ),
          )
        : FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(label),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              backgroundColor: color,
              foregroundColor: const Color(0xFF051011),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
              shape: RoundedRectangleBorder(
                borderRadius: DeliveryUi.radiusMd,
              ),
            ),
          );

    return button;
  }
}
