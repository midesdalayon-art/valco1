import 'package:flutter/material.dart';

import '../../screens/delivery/delivery_ui.dart';

class DeliveryFilterTabs extends StatelessWidget {
  const DeliveryFilterTabs({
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
              labelStyle: TextStyle(
                color: selected
                    ? const Color(0xFF0A171A)
                    : DeliveryUi.textSecondary,
                fontWeight: FontWeight.w700,
              ),
              selectedColor: DeliveryUi.accentSoft,
              backgroundColor: DeliveryUi.panelAlt,
              side: const BorderSide(color: DeliveryUi.border),
            ),
          );
        }).toList(),
      ),
    );
  }
}
