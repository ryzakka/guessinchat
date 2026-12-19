import 'package:flutter/material.dart';
import '../theme/arcade.dart';

class AppNavigationFrame extends StatelessWidget {
  const AppNavigationFrame({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.child,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Widget child;
  static const items = [
    ('Beranda', Icons.home_rounded),
    ('Jelajah', Icons.explore_rounded),
    ('Peringkat', Icons.leaderboard_rounded),
  ];

  Widget destination(BuildContext context, int index, {bool rail = false}) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final compact = !rail && MediaQuery.sizeOf(context).height < 480;
    final active = selectedIndex == index;
    final color = active ? Arcade.ink : Arcade.ice;
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        animationDuration: reduced
            ? Duration.zero
            : const Duration(milliseconds: 180),
        color: active ? Arcade.gold : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onSelected(index),
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: rail
                  ? 14
                  : compact
                  ? 10
                  : 7,
              horizontal: rail ? 18 : 4,
            ),
            child: Flex(
              direction: rail || compact ? Axis.horizontal : Axis.vertical,
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: active && !reduced ? 1.13 : 1,
                  duration: reduced
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
                  curve: Curves.easeOutBack,
                  child: Icon(items[index].$2, color: color, size: 24),
                ),
                SizedBox(
                  height: 2,
                  width: rail
                      ? 12
                      : compact
                      ? 9
                      : 0,
                ),
                if (rail || compact)
                  Flexible(
                    fit: rail ? FlexFit.tight : FlexFit.loose,
                    child: Text(
                      items[index].$1,
                      style: Arcade.title(compact ? 14 : 17, color),
                    ),
                  )
                else
                  FittedBox(
                    child: Text(
                      items[index].$1,
                      style: Arcade.title(13, color),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final rail = size.width >= 1000 && size.height >= 520;
    return Scaffold(
      backgroundColor: Arcade.night,
      body: Sky(
        child: Row(
          children: [
            if (rail)
              Container(
                key: const ValueKey('desktop-navigation'),
                width: 212,
                color: const Color(0x99121036),
                child: SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 36,
                    ),
                    children: [
                      const GameLogo(size: 32),
                      const SizedBox(height: 42),
                      for (int i = 0; i < items.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: destination(context, i, rail: true),
                        ),
                    ],
                  ),
                ),
              ),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: rail || MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Arcade.plum, Arcade.deep]),
                border: Border(top: BorderSide(color: Arcade.edge)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  key: const ValueKey('mobile-navigation'),
                  padding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: size.height < 480 ? 2 : 8,
                  ),
                  child: Row(
                    children: [
                      for (int i = 0; i < items.length; i++)
                        Expanded(child: destination(context, i)),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
