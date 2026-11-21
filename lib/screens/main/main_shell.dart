// lib/screens/main/main_shell.dart
//
// MainShell v8 — Quiz Arena Chrome
// - Desktop/Windows: side rail lebih lega seperti dashboard kuis PC.
// - Mobile: bottom bar lebih ringan, jelas, dan nyaman disentuh.
// - Tidak mengubah logika page/profile; hanya UI shell.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/user_profile.dart';
import 'package:guessinchat/app_theme.dart';
import 'home_screen.dart';
import 'room_list_screen.dart';
import '../leaderboard/leaderboard_screen.dart';

const double _kNavH = 70.0;
const double _kDesktopBreakpoint = 1100.0; // rail penuh
const double _kRailBreakpoint = 760.0; // rail ringkas (tablet / jendela sempit)

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with TickerProviderStateMixin {
  int _idx = 0;
  UserProfile? _profile;

  late final List<AnimationController> _bounce;

  static const _tabs = [
    _TabData(icon: Icons.home_rounded, label: 'Beranda', emoji: '🏠'),
    _TabData(icon: Icons.explore_rounded, label: 'Jelajah', emoji: '🔍'),
    _TabData(icon: Icons.leaderboard_rounded, label: 'Peringkat', emoji: '🏆'),
  ];

  @override
  void initState() {
    super.initState();
    _bounce = List.generate(
      _tabs.length,
          (_) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 520),
        lowerBound: 0.78,
        upperBound: 1.0,
        value: 1.0,
      ),
    );
  }

  @override
  void dispose() {
    for (final c in _bounce) {
      c.dispose();
    }
    super.dispose();
  }

  void _go(int i) {
    if (i == _idx) return;
    HapticFeedback.selectionClick();
    _bounce[i]
      ..value = 0.78
      ..animateTo(1.0, curve: Curves.elasticOut);
    setState(() => _idx = i);
  }

  void _onProfile(UserProfile p) => setState(() => _profile = p);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final safeBot = mq.padding.bottom;
    final keyboardOpen = mq.viewInsets.bottom > 0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppTheme.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final useRail = constraints.maxWidth >= _kRailBreakpoint;
          final compactRail = constraints.maxWidth < _kDesktopBreakpoint;
          final navReserved = useRail || keyboardOpen ? 0.0 : (_kNavH + safeBot);

          final pages = [
            _Page(
              visible: _idx == 0,
              navReserved: navReserved,
              child: HomeScreen(
                sharedProfile: _profile,
                onProfileChanged: _onProfile,
              ),
            ),
            _Page(
              visible: _idx == 1,
              navReserved: navReserved,
              child: RoomListScreen(
                userProfile: _profile,
                onProfileChanged: _onProfile,
              ),
            ),
            _Page(
              visible: _idx == 2,
              navReserved: navReserved,
              child: const LeaderboardScreen(),
            ),
          ];

          if (useRail) {
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.dark,
              child: Row(
                children: [
                  _SideNav(
                    compact: compactRail,
                    idx: _idx,
                    bounce: _bounce,
                    tabs: _tabs,
                    onTap: _go,
                  ),
                  Expanded(
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFFF7FAFF),
                            Color(0xFFF3F8FB),
                            Color(0xFFEEF7F7),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Stack(children: pages),
                    ),
                  ),
                ],
              ),
            );
          }

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: Stack(
              children: [
                ...pages,
                if (!keyboardOpen) Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _NavBar(
                    idx: _idx,
                    bounce: _bounce,
                    tabs: _tabs,
                    onTap: _go,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Page extends StatelessWidget {
  final bool visible;
  final double navReserved;
  final Widget child;

  const _Page({
    required this.visible,
    required this.navReserved,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Visibility(
      visible: visible,
      maintainState: true,
      maintainAnimation: true,
      maintainSize: true,
      child: IgnorePointer(
        ignoring: !visible,
        child: MediaQuery(
          data: mq.copyWith(padding: mq.padding.copyWith(bottom: navReserved)),
          child: child,
        ),
      ),
    );
  }
}

class _SideNav extends StatelessWidget {
  final bool compact;
  final int idx;
  final List<AnimationController> bounce;
  final List<_TabData> tabs;
  final ValueChanged<int> onTap;

  const _SideNav({
    required this.compact,
    required this.idx,
    required this.bounce,
    required this.tabs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final h = MediaQuery.sizeOf(context).height;
    final railWidth = compact ? 96.0 : (w >= 1320 ? 132.0 : 112.0);
    final showBrandText = !compact && h >= 560;
    final showPromo = !compact && h >= 680;
    return Container(
      width: railWidth,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF082F34), Color(0xFF0B4247), Color(0xFF0F5F65)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border(
          right: BorderSide(
            color: Colors.white.withValues(alpha: 0.14),
            width: 1.2,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 26,
            offset: const Offset(8, 0),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        // Rail bisa di-scroll agar tidak overflow di jendela pendek
        child: LayoutBuilder(builder: (ctx, bc) => SingleChildScrollView(
            child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: bc.maxHeight),
                child: IntrinsicHeight(child: Column(
                  children: [
                    const SizedBox(height: 22),
                    Container(
                      width: railWidth >= 120 ? 76 : 64,
                      height: railWidth >= 120 ? 76 : 64,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFD166), Color(0xFFF97316)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.34)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFC857).withValues(alpha: 0.28),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text('🎯', style: TextStyle(fontSize: railWidth >= 120 ? 34 : 28)),
                      ),
                    ),
                    if (showBrandText) ...[
                      const SizedBox(height: 10),
                      Text(
                        'GuessIn\nChat',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.94),
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                        ),
                        child: Text(
                          'QUIZ HUB',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 34),
                    ...List.generate(
                      tabs.length,
                          (i) => Padding(
                        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14, vertical: 7),
                        child: _SideNavItem(
                          tab: tabs[i],
                          active: i == idx,
                          bounce: bounce[i],
                          onTap: () => onTap(i),
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (showPromo) Container(
                      margin: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Column(
                        children: [
                          const Text('⚡', style: TextStyle(fontSize: 22)),
                          const SizedBox(height: 6),
                          Text(
                            'Siap mulai\nronde baru?',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!showPromo) const SizedBox(height: 20),
                  ],
                ))))),
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  final _TabData tab;
  final bool active;
  final AnimationController bounce;
  final VoidCallback onTap;

  const _SideNavItem({
    required this.tab,
    required this.active,
    required this.bounce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ScaleTransition(
          scale: bounce,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            decoration: BoxDecoration(
              gradient: active
                  ? const LinearGradient(
                colors: [Colors.white, Color(0xFFEFFFFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
                  : null,
              color: active ? null : Colors.white.withValues(alpha: 0.065),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: active
                    ? Colors.white.withValues(alpha: 0.9)
                    : Colors.white.withValues(alpha: 0.10),
              ),
              boxShadow: active
                  ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 7),
                ),
              ]
                  : null,
            ),
            child: Column(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 190),
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: Tween<double>(begin: 0.74, end: 1.0).animate(
                      CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                    ),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: active
                      ? Text(
                    tab.emoji,
                    key: const ValueKey('emoji'),
                    style: const TextStyle(fontSize: 26),
                  )
                      : Icon(
                    tab.icon,
                    key: const ValueKey('icon'),
                    size: 24,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  tab.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: active ? AppTheme.primaryDeep : Colors.white.withValues(alpha: 0.76),
                    fontSize: 11,
                    fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                    letterSpacing: active ? 0.2 : 0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int idx;
  final List<AnimationController> bounce;
  final List<_TabData> tabs;
  final ValueChanged<int> onTap;

  const _NavBar({
    required this.idx,
    required this.bounce,
    required this.tabs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final safeBot = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 10 + safeBot),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppTheme.border.withValues(alpha: 0.85)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: SizedBox(
          height: _kNavH,
          child: Row(
            children: List.generate(
              tabs.length,
                  (i) => _NavItem(
                tab: tabs[i],
                active: i == idx,
                bounce: bounce[i],
                onTap: () => onTap(i),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final _TabData tab;
  final bool active;
  final AnimationController bounce;
  final VoidCallback onTap;

  const _NavItem({
    required this.tab,
    required this.active,
    required this.bounce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ScaleTransition(
          scale: bounce,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.symmetric(
                  horizontal: active ? 16 : 10,
                  vertical: active ? 7 : 6,
                ),
                decoration: BoxDecoration(
                  gradient: active ? AppTheme.primaryGradient : null,
                  color: active ? null : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: active
                      ? [
                    BoxShadow(
                      color: AppTheme.primaryDark.withValues(alpha: 0.36),
                      blurRadius: 0,
                      offset: const Offset(0, 3),
                    ),
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ]
                      : null,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: active
                      ? Text(
                    tab.emoji,
                    key: const ValueKey('emoji'),
                    style: const TextStyle(fontSize: 20),
                  )
                      : Icon(
                    tab.icon,
                    key: const ValueKey('icon'),
                    size: 20,
                    color: AppTheme.primaryDeep,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                  color: active ? AppTheme.primaryDeep : AppTheme.textSecondary,
                  height: 1,
                ),
                child: Text(tab.label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabData {
  final IconData icon;
  final String label;
  final String emoji;

  const _TabData({
    required this.icon,
    required this.label,
    required this.emoji,
  });
}