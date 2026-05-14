import 'package:flutter/material.dart';

import '../../models/delivery_order.dart';
import '../../screens/delivery/delivery_ui.dart';
import 'delivery_status_badge.dart';

class DeliveryOrderCard extends StatelessWidget {
  const DeliveryOrderCard({
    super.key,
    required this.order,
    required this.onTap,
  });

  final DeliveryOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: DeliveryUi.radiusLg,
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: DeliveryUi.panelAlt,
          borderRadius: DeliveryUi.radiusLg,
          border: Border.all(color: DeliveryUi.border),
          boxShadow: DeliveryUi.shadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.orderNumber,
                        style: const TextStyle(
                          color: DeliveryUi.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.customerName,
                        style: const TextStyle(
                          color: DeliveryUi.textSecondary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                DeliveryStatusBadge(status: order.deliveryStatus),
              ],
            ),
            const SizedBox(height: 12),
            _InfoLine(
              icon: Icons.phone_outlined,
              text: order.customerPhone ?? 'No phone provided',
            ),
            const SizedBox(height: 8),
            _InfoLine(
              icon: Icons.location_on_outlined,
              text: order.deliveryAddress ?? 'No delivery address provided',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Pill(
                  label: 'Total ${_peso(order.orderTotal)}',
                  tone: DeliveryUi.accentSoft,
                ),
                _Pill(
                  label: 'Payment ${_label(order.paymentStatus)}',
                  tone: order.paymentStatus == 'paid'
                      ? DeliveryUi.success
                      : DeliveryUi.warning,
                ),
                _Pill(
                  label: 'Order ${_label(order.orderStatus)}',
                  tone: DeliveryUi.info,
                ),
              ],
            ),
            if ((order.specialDeliveryNotes ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                order.specialDeliveryNotes!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: DeliveryUi.textMuted,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _peso(double value) => 'PHP ${value.toStringAsFixed(2)}';

  String _label(String? value) {
    if (value == null || value.isEmpty) return 'Unknown';
    return value.replaceAll('_', ' ');
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: DeliveryUi.textMuted, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: DeliveryUi.textSecondary, height: 1.4),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.tone});

  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tone.withValues(alpha: 0.24)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: tone,
          fontWeight: FontWeight.w700,
          fontSize: 11.6,
        ),
      ),
    );
  }
}
