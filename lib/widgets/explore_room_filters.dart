import '../theme/arcade.dart';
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
    child: Container(
      decoration: Arcade.stage(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('room-name-search'),
            controller: controller,
            textInputAction: TextInputAction.search,
            onChanged: onSearchChanged,
            style: WD.typed(size: 14),
            decoration: InputDecoration(
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (_, value, _) => value.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          controller.clear();
                          onSearchChanged('');
                        },
                      ),
              ),
              filled: true,
              fillColor: WD.paperLight,
              labelText: 'Cari ruang',
              hintText: 'Nama ruang atau host',
              labelStyle: WD.typed(size: 13, color: WD.textMuted),
              hintStyle: WD.typed(size: 13, color: WD.textMuted),
              prefixIcon: const AppIcon(Icons.search_rounded, color: WD.ink),
              enabledBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(13)),
                borderSide: BorderSide(color: WD.edge, width: 1.2),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(13)),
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
                  selectedColor: Arcade.gold,
                  backgroundColor: Arcade.plum,
                  labelStyle: WD.heading(
                    size: 16,
                    color: selectedType == type.$1 ? Arcade.ink : Arcade.ice,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                    side: BorderSide(
                      color: selectedType == type.$1
                          ? Arcade.gold
                          : Arcade.edge,
                      width: selectedType == type.$1 ? 1.8 : 1.2,
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: onCategory,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Arcade.ice,
                  side: const BorderSide(color: WD.edge, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: Text(
                  category.isEmpty ? 'Kategori' : category,
                  overflow: TextOverflow.ellipsis,
                  style: Arcade.title(14, Arcade.ice),
                ),
              ),
              TextButton.icon(
                onPressed: onSort,
                style: TextButton.styleFrom(foregroundColor: Arcade.ice),
                icon: const Icon(Icons.swap_vert_rounded, size: 18),
                label: Text(sortLabel, style: Arcade.title(14, Arcade.ice)),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
