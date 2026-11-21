import 'package:flutter/material.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';
import 'game_art.dart';

/// Kerangka navigasi gaya War Diary.
/// Desktop (≥1000px): menu strip kertas di sisi kiri, seperti menu utama.
/// Mobile: tab map arsip di bawah layar (disembunyikan saat keyboard terbuka).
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
        return Scaffold(
          backgroundColor: WD.wood,
          resizeToAvoidBottomInset: true,
          body: WoodBackground(
            child: Row(
              children: [
                if (rail) _sideMenu(),
                Expanded(child: child),
              ],
            ),
          ),
          bottomNavigationBar: rail || keyboard
              ? null
              : Container(
            key: const ValueKey('mobile-navigation'),
            color: WD.wood,
            padding: const EdgeInsets.only(left: 6, right: 6, top: 6),
            child: SafeArea(
              top: false,
              child: FolderTabBar(
                labels: _labels,
                icons: _icons,
                selectedIndex: selectedIndex,
                onSelected: onSelected,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sideMenu() => SizedBox(
    key: const ValueKey('desktop-navigation'),
    width: 248,
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 24, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 22, bottom: 28),
              child: Row(
                children: [
                  const GameArt(
                    GameAssets.logo,
                    width: 40,
                    height: 40,
                    label: 'GuessInChat',
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'GuessInChat',
                      overflow: TextOverflow.ellipsis,
                      style: WD.heading(
                        size: 26,
                        color: WD.paperLight,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < _labels.length; i++)
              PaperStripButton(
                label: _labels[i],
                icon: _icons[i],
                selected: i == selectedIndex,
                onTap: () => onSelected(i),
              ),
            const Spacer(),
            const Padding(
              padding: EdgeInsets.only(left: 22),
              child: KeyHint('A', 'Pilih'),
            ),
          ],
        ),
      ),
    ),
  );
}