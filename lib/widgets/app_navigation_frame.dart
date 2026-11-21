import 'package:flutter/material.dart';
import 'game_art.dart';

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
  static const _labels = ['Beranda', 'Jelajah', 'Peringkat'];
  static const _icons = [
    Icons.home_outlined,
    Icons.explore_outlined,
    Icons.leaderboard_outlined,
  ];
  static const _selected = [
    Icons.home_rounded,
    Icons.explore_rounded,
    Icons.leaderboard_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return LayoutBuilder(
      builder: (context, box) {
        final rail = box.maxWidth >= 1000 && box.maxHeight >= 520;
        final extended = box.maxWidth >= 1280;
        return Scaffold(
          resizeToAvoidBottomInset: true,
          body: Row(
            children: [
              if (rail)
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(right: BorderSide(color: Color(0xFFE1E9E9))),
                  ),
                  child: SafeArea(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 28,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF147D78),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const GameArt(
                                  GameAssets.logo,
                                  width: 38,
                                  height: 38,
                                  label: 'GuessInChat',
                                ),
                              ),
                              if (extended) ...[
                                const SizedBox(width: 10),
                                const Text(
                                  'GuessInChat',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    letterSpacing: -0.5,
                                    color: Color(0xFF16343A),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Expanded(
                          child: NavigationRail(
                            key: const ValueKey('desktop-navigation'),
                            extended: extended,
                            minWidth: 84,
                            minExtendedWidth: 216,
                            backgroundColor: Colors.white,
                            selectedIndex: selectedIndex,
                            onDestinationSelected: onSelected,
                            indicatorColor: const Color(0xFFE3F1EC),
                            selectedIconTheme: const IconThemeData(
                              color: Color(0xFF147D78),
                            ),
                            selectedLabelTextStyle: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: Color(0xFF147D78),
                                  fontWeight: FontWeight.w700,
                                ),
                            unselectedLabelTextStyle: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(color: Color(0xFF63777C)),
                            labelType: extended
                                ? NavigationRailLabelType.none
                                : NavigationRailLabelType.all,
                            destinations: List.generate(
                              3,
                              (i) => NavigationRailDestination(
                                icon: Icon(_icons[i]),
                                selectedIcon: Icon(_selected[i]),
                                label: Text(_labels[i]),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(child: child),
            ],
          ),
          bottomNavigationBar: rail || keyboard
              ? null
              : NavigationBar(
                  key: const ValueKey('mobile-navigation'),
                  height: 72,
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onSelected,
                  backgroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  indicatorColor: const Color(0xFFE3F1EC),
                  destinations: List.generate(
                    3,
                    (i) => NavigationDestination(
                      icon: Icon(_icons[i]),
                      selectedIcon: Icon(
                        _selected[i],
                        color: const Color(0xFF147D78),
                      ),
                      label: _labels[i],
                    ),
                  ),
                ),
        );
      },
    );
  }
}
