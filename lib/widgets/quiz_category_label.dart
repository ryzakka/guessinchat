import 'package:flutter/material.dart';

/// The stored category label includes an emoji. Render it using bundled
/// icons so the picker works without downloading emoji fonts.
class QuizCategoryLabel extends StatelessWidget {
  const QuizCategoryLabel(this.label, {super.key, required this.style});

  final String label;
  final TextStyle style;

  static const _icons = {
    '🌍': Icons.public_rounded,
    '🔬': Icons.science_rounded,
    '🎬': Icons.movie_rounded,
    '⚽': Icons.sports_soccer_rounded,
    '🏛️': Icons.account_balance_rounded,
    '🇮🇩': Icons.flag_rounded,
    '🍔': Icons.lunch_dining_rounded,
    '🌿': Icons.spa_rounded,
    '🎮': Icons.sports_esports_rounded,
    '💻': Icons.laptop_rounded,
    '🎵': Icons.music_note_rounded,
    '📚': Icons.auto_stories_rounded,
    '🧠': Icons.psychology_rounded,
    '🌏': Icons.explore_rounded,
    '🎨': Icons.palette_rounded,
    '🚀': Icons.rocket_launch_rounded,
    '✏️': Icons.edit_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final symbol = label.split(' ').first;
    final icon = _icons[symbol];
    if (icon == null) return Text(label, style: style);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: style.color, size: 17),
        const SizedBox(width: 5),
        Flexible(
          child: Text(label.substring(symbol.length).trimLeft(), style: style),
        ),
      ],
    );
  }
}
