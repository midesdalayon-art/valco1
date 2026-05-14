import 'package:flutter/material.dart';

import '../../screens/barista/barista_ui.dart';

class BaristaFilterTabs extends StatelessWidget {
  const BaristaFilterTabs({
    super.key,
    required this.filters,
    required this.selectedFilter,
    required this.onSelected,
  });

  final List<String> filters;
  final String selectedFilter;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = filter == selectedFilter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: selected,
              onSelected: (_) => onSelected(filter),
              selectedColor: const Color(0xFFF0D4A3),
              backgroundColor: BaristaUi.panelAlt,
              side: const BorderSide(color: BaristaUi.border),
              labelStyle: TextStyle(
                color: selected ? const Color(0xFF1A100A) : BaristaUi.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
