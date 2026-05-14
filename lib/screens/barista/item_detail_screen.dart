import 'package:flutter/material.dart';

import '../../models/barista_item.dart';

class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.item});

  final BaristaItem item;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(item.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text('Quantity: ${item.quantity}'),
                  const SizedBox(height: 12),
                  Text(
                    item.notes.isNotEmpty == true ? item.notes : 'No special notes.',
                  ),
                  if (item.modifications.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Modifications',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    ...item.modifications.map(Text.new),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
