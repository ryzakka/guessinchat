import 'package:flutter/material.dart';

class ExploreRoomFilters extends StatelessWidget {
  const ExploreRoomFilters({
    super.key,
    required this.controller,
    required this.onSearchChanged,
    required this.selectedType,
    required this.onTypeChanged,
    required this.category,
    required this.onCategory,
    required this.sortLabel,
    required this.onSort,
  });
  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged, onTypeChanged;
  final String selectedType, category, sortLabel;
  final VoidCallback onCategory, onSort;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 20),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE1E9E9)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const ValueKey('room-name-search'),
          controller: controller,
          textInputAction: TextInputAction.search,
          onChanged: onSearchChanged,
          decoration: const InputDecoration(
            labelText: 'Cari ruang',
            hintText: 'Nama ruang atau host',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final type in [
              ('all', 'Semua'),
              ('regular', 'Biasa'),
              ('tournament', 'Turnamen'),
            ])
              ChoiceChip(
                label: Text(type.$2),
                selected: selectedType == type.$1,
                showCheckmark: false,
                onSelected: (_) => onTypeChanged(type.$1),
                selectedColor: const Color(0xFFE3F1EC),
                labelStyle: TextStyle(
                  color: selectedType == type.$1
                      ? const Color(0xFF147D78)
                      : const Color(0xFF63777C),
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                side: const BorderSide(color: Color(0xFFE1E9E9)),
              ),
            OutlinedButton.icon(
              onPressed: onCategory,
              icon: const Icon(Icons.tune_rounded, size: 16),
              label: Text(
                category.isEmpty ? 'Kategori' : category,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              onPressed: onSort,
              icon: const Icon(Icons.swap_vert_rounded, size: 18),
              label: Text(sortLabel),
            ),
          ],
        ),
      ],
    ),
  );
}
