// lib/widgets/game_feature_widgets.dart
// -----------------------------------------------------------------------------
// Reusable UI blocks for the gameplay feature pack.
// These widgets are intentionally small and dependency-light so they can be
// dropped into BasicChatScreen, TournamentScreen, RoomDetailSheet, or future UI.
// -----------------------------------------------------------------------------

import 'package:flutter/material.dart';
import 'package:guessinchat/widgets/game_art.dart';
import 'package:flutter/services.dart';
import 'package:guessinchat/app_theme.dart';

enum PlayerPresenceStatus { online, ready, answering, answered, idle, left }

class PlayerStatusChip extends StatelessWidget {
  final String status;
  final bool compact;
  const PlayerStatusChip({super.key, required this.status, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final data = switch (status) {
      'ready' => ('🔵', 'Siap', const Color(0xFF2563EB)),
      'answering' => ('🟡', 'Menjawab', const Color(0xFFF59E0B)),
      'answered' => ('🟣', 'Sudah jawab', const Color(0xFF7C3AED)),
      'idle' => ('⚪', 'Diam', const Color(0xFF64748B)),
      'left' => ('🔴', 'Keluar', const Color(0xFFEF4444)),
      _ => ('🟢', 'Online', const Color(0xFF10B981)),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: data.$3.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: data.$3.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          switch (status) {
            'idle' => UiIcon(UiIcons.tidur, size: compact ? 12 : 15),
            'left' => UiIcon(UiIcons.keluar, size: compact ? 12 : 15),
            'ready' || 'answering' || 'answered' =>
              Text(data.$1, style: TextStyle(fontSize: compact ? 9 : 11)),
            _ => UiIcon(UiIcons.online, size: compact ? 11 : 13),
          },
          const SizedBox(width: 4),
          Text(
            data.$2,
            style: TextStyle(
              fontSize: compact ? 9.5 : 11,
              fontWeight: FontWeight.w800,
              color: data.$3,
            ),
          ),
        ],
      ),
    );
  }
}

class RoomMoodChip extends StatelessWidget {
  final String mood;
  final bool compact;
  const RoomMoodChip({super.key, required this.mood, this.compact = false});

  static String emojiFor(String mood) => switch (mood) {
    'competitive' => '🔥',
    'study' => '🎓',
    'random' => '🎲',
    'spooky' => '👻',
    'scifi' => '🚀',
    _ => '🌊',
  };

  static String labelFor(String mood) => switch (mood) {
    'competitive' => 'Kompetitif',
    'study' => 'Belajar',
    'random' => 'Acak',
    'spooky' => 'Horor',
    'scifi' => 'Sci-fi',
    _ => 'Santai',
  };

  static Color colorFor(String mood) => switch (mood) {
    'competitive' => const Color(0xFFEF4444),
    'study' => const Color(0xFF2563EB),
    'random' => const Color(0xFF7C3AED),
    'spooky' => const Color(0xFF111827),
    'scifi' => const Color(0xFF0891B2),
    _ => const Color(0xFF10B981),
  };

  @override
  Widget build(BuildContext context) {
    final c = colorFor(mood);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 9, vertical: compact ? 3 : 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.24)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        EmojiArt(emojiFor(mood), size: compact ? 11 : 13),
        const SizedBox(width: 5),
        Text(
          labelFor(mood),
          style: TextStyle(
            fontSize: compact ? 10 : 11.5,
            fontWeight: FontWeight.w800,
            color: c,
          ),
        ),
      ]),
    );
  }
}

class PowerupBar extends StatelessWidget {
  final Map<String, int> amounts;
  final ValueChanged<String> onUse;
  const PowerupBar({super.key, required this.amounts, required this.onUse});

  @override
  Widget build(BuildContext context) {
    final items = const [
      ('fifty_fifty', '🧠', '50:50'),
      ('time_freeze', '⏳', '+Waktu'),
      ('double_point', '🔥', 'Dobelan'),
      ('shield', '🛡️', 'Tameng'),
    ];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemBuilder: (_, i) {
          final item = items[i];
          final amount = amounts[item.$1] ?? 0;
          final enabled = amount > 0;
          return GestureDetector(
            onTap: enabled
                ? () {
              HapticFeedback.lightImpact();
              onUse(item.$1);
            }
                : null,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: enabled ? 1 : 0.45,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: enabled
                        ? AppTheme.primary.withValues(alpha: 0.30)
                        : AppTheme.border,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 7,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  EmojiArt(item.$2, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    item.$3,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$amount',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemCount: items.length,
      ),
    );
  }
}

class RematchBanner extends StatelessWidget {
  final bool isHost;
  final VoidCallback onRequest;
  final VoidCallback? onStart;
  const RematchBanner({
    super.key,
    required this.isHost,
    required this.onRequest,
    this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFF59E0B).withValues(alpha: 0.16),
            const Color(0xFFEF4444).withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.30)),
      ),
      child: Row(children: [
        const EmojiText('🔁', style: TextStyle(fontSize: 22)),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Main lagi?', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
              SizedBox(height: 2),
              Text('Mulai ronde baru dengan momentum yang sama.', style: TextStyle(fontSize: 11, color: AppTheme.textHint)),
            ],
          ),
        ),
        TextButton(
          onPressed: isHost ? onStart : onRequest,
          child: isHost
              ? const TextBanner(TextBanners.mulai, width: 64, label: 'Mulai')
              : const Text('Minta'),
        ),
      ]),
    );
  }
}

class ReactionStrip extends StatelessWidget {
  final void Function(String emoji) onReact;
  const ReactionStrip({super.key, required this.onReact});

  @override
  Widget build(BuildContext context) {
    const emojis = ['😂', '🔥', '😭', '👀', '👍'];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: emojis.map((e) {
        return GestureDetector(
          onTap: () => onReact(e),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Text(e, style: const TextStyle(fontSize: 16)),
          ),
        );
      }).toList(),
    );
  }
}
