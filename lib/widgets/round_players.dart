import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../services/arena_rules.dart';
import '../theme/arcade.dart';
import 'galaxy_crew.dart';

enum RoundStatus {
  thinking('Berpikir', CrewMood.focus, Arcade.ice),
  hurry('Hampir habis', CrewMood.hurry, Arcade.gold),
  locked('Terkunci', CrewMood.idle, Arcade.gold),
  correct('Benar', CrewMood.correct, Arcade.mint),
  wrong('Salah', CrewMood.wrong, Arcade.coral),
  timeout('Waktu habis', CrewMood.timeout, Arcade.gold),
  pending('Menunggu', CrewMood.idle, Arcade.ice);

  const RoundStatus(this.label, this.mood, this.color);
  final String label;
  final CrewMood mood;
  final Color color;
}

/// A public result carries no answer key or option. The viewer must already
/// have a recorded answer, or the round must be closed, to see correctness.
class RoundPlayer {
  const RoundPlayer(this.id, this.name, this.avatar, this.status);
  final String id, name, avatar;
  final RoundStatus status;

  static Map<String, RoundPlayer> resolve({
    required int sessionId,
    required List<ArenaRow> roster,
    required List<ArenaRow> answers,
    required Map<String, String> avatars,
    required int secondsLeft,
    required bool viewerAnswered,
    required bool closed,
    required bool finalAnswers,
    required bool expired,
  }) {
    final names = <String, String>{};
    final excluded = <String>{};
    for (final row in roster) {
      final id = row['user_id'];
      if (id is! String || id.isEmpty) continue;
      if (isParticipant(row)) {
        names[id] = row['player_name'] as String? ?? 'Pemain';
      } else {
        excluded.add(id);
      }
    }
    final results = <String, bool?>{};
    for (final answer in answers) {
      final id = answer['user_id'];
      if (id is! String ||
          id.isEmpty ||
          excluded.contains(id) ||
          answer['session_id'] != sessionId) {
        continue;
      }
      names.putIfAbsent(id, () => answer['player_name'] as String? ?? 'Pemain');
      results[id] = answer['is_correct'] as bool?;
    }
    RoundStatus state(String id) {
      if (results.containsKey(id)) {
        if ((!closed && !viewerAnswered) || results[id] == null) {
          return RoundStatus.locked;
        }
        return results[id]! ? RoundStatus.correct : RoundStatus.wrong;
      }
      if (closed && expired && finalAnswers) return RoundStatus.timeout;
      if (closed || secondsLeft <= 0) return RoundStatus.pending;
      return secondsLeft <= 5 ? RoundStatus.hurry : RoundStatus.thinking;
    }

    return {
      for (final entry in names.entries)
        entry.key: RoundPlayer(
          entry.key,
          entry.value,
          avatars[entry.key] ?? '',
          state(entry.key),
        ),
    };
  }
}

class RoundPortrait extends StatelessWidget {
  const RoundPortrait(this.player, {super.key, required this.size});
  final RoundPlayer player;
  final double size;
  @override
  Widget build(BuildContext context) {
    final status = player.status;
    final icon = switch (status) {
      RoundStatus.correct => Icons.check_rounded,
      RoundStatus.wrong => Icons.close_rounded,
      RoundStatus.timeout => Icons.timer_off_rounded,
      RoundStatus.locked => Icons.lock_rounded,
      _ => null,
    };
    return Semantics(
      label: '${player.name}, ${status.label}',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Arcade.deep,
                  shape: BoxShape.circle,
                  border: Border.all(color: status.color, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(1.5),
                  child: player.avatar.isEmpty
                      ? const Icon(
                          Icons.person_rounded,
                          color: Arcade.lilac,
                          size: 20,
                        )
                      : PlayerPortrait(
                          player.avatar,
                          key: ValueKey(player.id),
                          size: size,
                          mood: status.mood,
                        ),
                ),
              ),
            ),
            if (icon != null)
              Positioned(
                right: -2,
                bottom: -1,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: status.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Arcade.deep),
                  ),
                  child: Icon(icon, size: size * .28, color: Arcade.ink),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Compact while choosing, then expand into individual results as they arrive.
class RoundPlayers extends StatelessWidget {
  const RoundPlayers({
    super.key,
    required this.players,
    required this.reveal,
    required this.compact,
    required this.progress,
  });
  final List<RoundPlayer> players;
  final bool reveal, compact;
  final String progress;

  @override
  Widget build(BuildContext context) {
    if (!reveal) {
      final shown = players.take(4).toList();
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final p in shown)
            Padding(
              padding: const EdgeInsets.only(right: 5),
              child: Tooltip(
                key: ValueKey(p.id),
                message: '${p.name} · ${p.status.label}',
                excludeFromSemantics: true,
                child: RoundPortrait(p, size: compact ? 24 : 30),
              ),
            ),
          if (players.length > shown.length)
            Text('+${players.length - shown.length}', style: Arcade.title(12)),
          const SizedBox(width: 6),
          Flexible(
            child: Semantics(
              liveRegion: true,
              child: Text(
                progress,
                style: Arcade.title(13, Arcade.mint),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      );
    }
    final side = compact ? 32.0 : 43.0;
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {
          ...ScrollConfiguration.of(context).dragDevices,
          PointerDeviceKind.mouse,
        },
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final p in players)
              Container(
                key: ValueKey(p.id),
                width: compact ? 79 : 94,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
                decoration: Arcade.stage(
                  radius: 16,
                  depth: 2,
                  top: Color.lerp(Arcade.plum, p.status.color, .13)!,
                  bottom: Arcade.deep,
                  rim: p.status.color.withValues(alpha: .6),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RoundPortrait(p, size: side),
                    const SizedBox(height: 3),
                    ExcludeSemantics(
                      child: Text(
                        p.name,
                        style: Arcade.title(compact ? 12 : 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ExcludeSemantics(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          p.status.label,
                          style: Arcade.title(12, p.status.color),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
