import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/arcade.dart';
import '../theme/arcade_motion.dart';
import 'chat_crew.dart';
import 'galaxy_crew.dart';

/// Keeps the indicator inside the chat tab even when the quiz hides the input.
class ChatTypingPane extends StatelessWidget {
  const ChatTypingPane({
    super.key,
    required this.child,
    required this.avatarFor,
    required this.scroll,
  });
  final Widget child;
  final String Function(String name) avatarFor;
  final ScrollController scroll;

  void _keepAtBottom(BuildContext context) {
    // Preserve the bottom edge without pulling people out of history.
    if (scroll.positions.length == 1 &&
        scroll.position.hasContentDimensions &&
        scroll.position.extentAfter < 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || scroll.positions.length != 1) {
          return;
        }
        final pos = scroll.position;
        if (pos.hasContentDimensions &&
            !pos.isScrollingNotifier.value &&
            pos.extentAfter > 0 &&
            pos.extentAfter <= 65) {
          pos.jumpTo(pos.maxScrollExtent);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = ChatCrewScope.of(context)?.chat;
    if (chat == null) return child;
    return LayoutBuilder(
      builder: (context, bounds) {
        final compact = bounds.maxHeight < 230 || bounds.maxWidth < 320;
        return Column(
          children: [
            Expanded(child: child),
            if (bounds.maxHeight >= 80 && bounds.maxWidth >= 170)
              ValueListenableBuilder(
                valueListenable: chat.typists,
                builder: (context, names, _) {
                  if (names.isEmpty) return const SizedBox.shrink();
                  _keepAtBottom(context);
                  final size = compact ? 31.0 : 42.0;
                  final limit = bounds.maxWidth < 250 ? 1 : 3;
                  final label = switch (names.length) {
                    1 => names.first,
                    2 => '${names.first} dan ${names.last}',
                    _ => '${names.first} dan ${names.length - 1} lainnya',
                  };
                  return Semantics(
                    label: '$label sedang mengetik',
                    liveRegion: true,
                    excludeSemantics: true,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          12,
                          2,
                          10,
                          compact ? 3 : 7,
                        ),
                        child: Row(
                          children: [
                            _portraits(names, size, limit),
                            const SizedBox(width: 8),
                            Flexible(
                              child: _bubble(label, size, bounds.maxWidth),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Widget _portraits(List<String> names, double size, int limit) {
    final count = math.min(names.length, limit);
    final gap = size * .78;
    return SizedBox(
      width: size + (count - 1) * gap,
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < count; i++)
            Positioned(
              key: ValueKey((i, names[i])),
              left: i * gap,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Arcade.plum,
                  border: Border.all(color: Arcade.mint, width: 1.4),
                  boxShadow: const [
                    BoxShadow(color: Color(0x4550e6db), blurRadius: 6),
                  ],
                ),
                child: PlayerPortrait(
                  avatarFor(names[i]),
                  size: size,
                  mood: CrewMood.typing,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bubble(String label, double size, double width) => Container(
    height: size,
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
    decoration: Arcade.stage(radius: 16, depth: 2).copyWith(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(16),
        topRight: Radius.circular(16),
        bottomRight: Radius.circular(16),
        bottomLeft: Radius.circular(4),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: math.min(350.0, width * .48),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Arcade.title(15, Arcade.mint),
                  ),
                  Text('sedang mengetik', style: Arcade.title(12, Arcade.ice)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        const _TypingDots(),
      ],
    ),
  );
}

class _TypingDots extends StatelessWidget {
  const _TypingDots();
  @override
  Widget build(BuildContext context) {
    final clock = ArcadeMotion.clock(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: clock,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < 3; i++)
            Transform.translate(
              offset: Offset(
                0,
                reduced
                    ? 0
                    : math.sin(clock.value * 24 * math.pi - i * 1.3) * 3,
              ),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 1.7),
                width: 5.5,
                height: 5.5,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Arcade.gold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
