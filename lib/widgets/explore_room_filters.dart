import 'package:flutter/material.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';
import 'package:guessinchat/widgets/game_art.dart';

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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: PaperPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('FORMULIR PENCARIAN', style: WD.typed(size: 11, color: WD.textMuted)),
          const SizedBox(height: 6),
          const DottedDivider(),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('room-name-search'),
            controller: controller,
            textInputAction: TextInputAction.search,
            onChanged: onSearchChanged,
            style: WD.typed(size: 14),
            decoration: InputDecoration(
              filled: true,
              fillColor: WD.paperLight,
              labelText: 'Cari ruang',
              hintText: 'Nama ruang atau host',
              labelStyle: WD.typed(size: 13, color: WD.textMuted),
              hintStyle: WD.typed(size: 13, color: WD.textMuted),
              prefixIcon: const AppIcon(Icons.search_rounded, color: WD.ink),
              enabledBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(3)),
                borderSide: BorderSide(color: WD.edge, width: 1.2),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(3)),
                borderSide: BorderSide(color: WD.ink, width: 2),
              ),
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
                  selectedColor: const Color(0xFFDCE6C8),
                  backgroundColor: WD.paperLight,
                  labelStyle: WD.heading(
                    size: 16,
                    color: selectedType == type.$1 ? WD.ink : WD.textMuted,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(3),
                    side: BorderSide(
                      color: selectedType == type.$1 ? WD.sageDark : WD.edge,
                      width: selectedType == type.$1 ? 1.8 : 1.2,
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: onCategory,
                style: OutlinedButton.styleFrom(
                  foregroundColor: WD.ink,
                  side: const BorderSide(color: WD.edge, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                icon: const AppIcon(Icons.tune_rounded, size: 16),
                label: Text(
                  category.isEmpty ? 'Kategori' : category,
                  overflow: TextOverflow.ellipsis,
                  style: WD.heading(size: 16),
                ),
              ),
              TextButton.icon(
                onPressed: onSort,
                style: TextButton.styleFrom(foregroundColor: WD.ink),
                icon: const AppIcon(Icons.swap_vert_rounded, size: 18),
                label: Text(sortLabel, style: WD.heading(size: 16)),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}