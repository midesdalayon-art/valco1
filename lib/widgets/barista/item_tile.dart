import 'package:flutter/material.dart';

import '../../models/barista_item.dart';

class ItemTile extends StatelessWidget {
  const ItemTile({
    super.key,
    required this.item,
    required this.isReady,
    required this.onToggle,
    this.onTap,
  });

  final BaristaItem item;
  final bool isReady;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text('${item.quantity} x ${item.name}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.notes.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(item.notes),
            ],
            if (item.modifications.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(item.modifications.join(', ')),
            ],
          ],
        ),
        trailing: Switch(
          value: isReady,
          onChanged: onToggle,
        ),
      ),
    );
  }
}
