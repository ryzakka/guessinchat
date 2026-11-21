// lib/screens/leaderboard/leaderboard_screen.dart
// 🏆 Papan Papan Peringkat v9 — "Unified" Redesign
//
// Filosofi desain:
//   • Satu bahasa visual: radius 14–16, shadow ringan+konsisten, spacing 12/16
//   • Header menyambung ke konten lewat curved bottom
//   • Semua elemen berbagi DNA visual yang sama (warna, radius, shadow)
//   • Filter pill tersedia sticky tapi tidak "mengapung" terputus
//   • RankRow bersih: cukup satu border, tidak ada side bar eksplisit
//   • Animasi subtil, tidak berlebihan

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/user_profile.dart';
import '../../app_theme.dart';
import '../shared/player_profile_sheet.dart';
import '../profile/edit_profile_screen.dart' show kFrames, kBadges, ProfileFramedAvatar;

// ══════════════════════════════════════════════════════════════
// ENUMS
// ══════════════════════════════════════════════════════════════

enum _Filter { score, accuracy, games, efficiency }

extension _FilterX on _Filter {
  String get label {
    switch (this) {
      case _Filter.score:      return 'Skor';
      case _Filter.accuracy:   return 'Akurasi';
      case _Filter.games:      return 'Game';
      case _Filter.efficiency: return 'Efisiensi';
    }
  }
  String get emoji {
    switch (this) {
      case _Filter.score:      return '🏆';
      case _Filter.accuracy:   return '🎯';
      case _Filter.games:      return '🎮';
      case _Filter.efficiency: return '⚡';
    }
  }
  Color get accent {
    switch (this) {
      case _Filter.score:      return AppTheme.primary;
      case _Filter.accuracy:   return AppTheme.emerald;
      case _Filter.games:      return AppTheme.slateIndigo;
      case _Filter.efficiency: return AppTheme.orange;
    }
  }
  String get unit {
    switch (this) {
      case _Filter.score:      return 'pts';
      case _Filter.accuracy:   return '%';
      case _Filter.games:      return 'game';
      case _Filter.efficiency: return 'pts/g';
    }
  }
}

// ══════════════════════════════════════════════════════════════
// LEVEL SYSTEM
// ══════════════════════════════════════════════════════════════

class _Level {
  final int min;
  final String emoji, title;
  final Color color;
  const _Level(this.min, this.emoji, this.title, this.color);
}

const _kLevels = [
  _Level(0,    '🌱', 'Rookie',       AppTheme.textHint),
  _Level(5,    '🎯', 'Kadet',        AppTheme.textSecondary),
  _Level(15,   '⚡', 'Rising Star',  AppTheme.sky),
  _Level(30,   '🔵', 'Skilled',      Color(0xFF3B82F6)),
  _Level(50,   '🟣', 'Expert',       AppTheme.purple),
  _Level(75,   '🌟', 'Ace',          AppTheme.warningAmber),
  _Level(100,  '🏅', 'Pro Player',   AppTheme.orange),
  _Level(150,  '💎', 'Elite',        AppTheme.cyan),
  _Level(200,  '👑', 'Quiz Master',  AppTheme.error),
  _Level(300,  '🔱', 'Grand Master', AppTheme.primaryDark),
  _Level(500,  '🏆', 'Champion',     AppTheme.warningAmber),
  _Level(1000, '🌌', 'Legendary',    AppTheme.primary),
];

_Level _levelOf(int n) {
  var r = _kLevels.first;
  for (final l in _kLevels) { if (n >= l.min) r = l; }
  return r;
}

// ══════════════════════════════════════════════════════════════
// CONSTANTS
// ══════════════════════════════════════════════════════════════

const _kGold    = Color(0xFFFBBF24);
const _kGoldLt  = Color(0xFFFEF3C7);

const _kHeaderA = Color(0xFF0C4A50);
const _kHeaderB = Color(0xFF157880);
const _kHeaderC = Color(0xFF2B9AA1);

const _kMedals  = ['🥇', '🥈', '🥉'];
const _kMedalC  = [Color(0xFFD97706), Color(0xFF64748B), Color(0xFFB45309)];

// ══════════════════════════════════════════════════════════════
// HELPERS
// ══════════════════════════════════════════════════════════════

extension _PX on UserProfile {
  double get efficiency => totalGames > 0 ? totalScore / totalGames : 0.0;
  String get effStr {
    final e = efficiency;
    return e >= 1000 ? '${(e / 1000).toStringAsFixed(1)}K' : e.toStringAsFixed(1);
  }
}

String _fmt(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000)    return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}

Color _hex(String h) {
  try { return Color(int.parse(h.replaceFirst('#', '0xFF'))); }
  catch (_) { return AppTheme.primary; }
}

Color _dk(Color c, [double a = 0.12]) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness((hsl.lightness - a).clamp(0.0, 1.0)).toColor();
}

// ══════════════════════════════════════════════════════════════
// SHIMMER
// ══════════════════════════════════════════════════════════════

class _Shimmer extends StatefulWidget {
  final double h, r;
  const _Shimmer({required this.h, this.r = 12});
  @override State<_Shimmer> createState() => _ShimmerState();
}
class _ShimmerState extends State<_Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();
  }
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, __) => Container(
      height: widget.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.r),
        gradient: LinearGradient(
          begin: Alignment.centerLeft, end: Alignment.centerRight,
          transform: _ST(_c.value),
          colors: const [Color(0xFFECF0F4), Color(0xFFF8FAFB), Color(0xFFECF0F4)],
          stops: const [0, 0.5, 1],
        ),
      ),
    ),
  );
}
class _ST extends GradientTransform {
  final double t; const _ST(this.t);
  @override Matrix4? transform(Rect b, {TextDirection? textDirection}) =>
      Matrix4.translationValues(b.width * (t * 2 - 0.5), 0, 0);
}

// ══════════════════════════════════════════════════════════════
// FILTER DELEGATE (sticky)
// ══════════════════════════════════════════════════════════════

class _FilterDelegate extends SliverPersistentHeaderDelegate {
  final _Filter selected;
  final ValueChanged<_Filter> onSelect;
  const _FilterDelegate({required this.selected, required this.onSelect});
  @override double get minExtent => 52;
  @override double get maxExtent => 52;
  @override bool shouldRebuild(_FilterDelegate o) => o.selected != selected;

  @override
  Widget build(BuildContext ctx, double shrinkOffset, bool overlaps) {
    return Container(
      color: AppTheme.background,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
          boxShadow: const [
            BoxShadow(color: AppTheme.border, blurRadius: 0, offset: Offset(0, 2)),
          ],
        ),
        padding: const EdgeInsets.all(3),
        child: Row(
          children: _Filter.values.map((f) {
            final on = f == selected;
            return Expanded(
              child: GestureDetector(
                onTap: () { HapticFeedback.lightImpact(); onSelect(f); },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: on ? f.accent : null,
                    borderRadius: BorderRadius.circular(17),
                    boxShadow: on ? [
                      BoxShadow(color: _dk(f.accent).withValues(alpha: 0.45),
                          blurRadius: 0, offset: const Offset(0, 1)),
                    ] : null,
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(f.emoji, style: TextStyle(fontSize: on ? 12 : 11)),
                    const SizedBox(width: 4),
                    Text(f.label, style: TextStyle(
                        fontSize: 10.5, fontWeight: FontWeight.w700,
                        color: on ? Colors.white : AppTheme.textSecondary)),
                  ]),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// LIST ITEM TYPES
// ══════════════════════════════════════════════════════════════

abstract class _Item {}
class _PItem extends _Item { final UserProfile p; final int rank; _PItem(this.p, this.rank); }
class _GItem extends _Item { final int count, startRank; final bool above; _GItem(this.count, this.startRank, this.above); }

// ══════════════════════════════════════════════════════════════
// MAIN SCREEN
// ══════════════════════════════════════════════════════════════

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});
  @override State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with TickerProviderStateMixin {
  final _db = Supabase.instance.client;

  _Filter _filter   = _Filter.score;
  List<UserProfile> _players = [];
  bool _loading     = true;
  bool _refreshing  = false;
  bool _showAll     = false;
  String? _myId;
  Map<String, int> _prevRanks = {};

  late final TabController _tab;
  int _tabIdx = 0;

  int _selectedTierIdx = 0;
  final ScrollController _tierScroll = ScrollController();

  static const _kRefresh = 30;
  int _countdown = _kRefresh;
  Timer? _timer;

  late final AnimationController _entryCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _floatCtrl;
  late final Animation<double> _floatAnim;

  @override
  void initState() {
    super.initState();
    _myId = _db.auth.currentUser?.id;

    _tab = TabController(length: 2, vsync: this)
      ..addListener(() {
        if (_tab.indexIsChanging) return;
        setState(() { _tabIdx = _tab.index; _showAll = false; });
        _entryCtrl.forward(from: 0);
      });

    _entryCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 600));
    _pulseCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
    _floatCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 3200))..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -4.0, end: 4.0)
        .animate(CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));

    _load(); _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel(); _tab.dispose(); _tierScroll.dispose();
    _entryCtrl.dispose(); _pulseCtrl.dispose(); _floatCtrl.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel(); _countdown = _kRefresh;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _countdown--);
      if (_countdown <= 0) { _countdown = _kRefresh; _load(silent: true); }
    });
  }

  Future<void> _load({bool silent = false}) async {
    if (!mounted) return;
    setState(() => silent ? _refreshing = true : _loading = true);
    try {
      final raw = await _db.from('profiles').select()
          .order('total_score', ascending: false).limit(200);
      final all = (raw as List).map((e) => UserProfile.fromJson(e))
          .where((p) => p.displayName != 'Pemain Baru').toList();
      final byScore = List<UserProfile>.from(all)
        ..sort((a, b) => b.totalScore.compareTo(a.totalScore));
      final newRanks = <String, int>{};
      for (int i = 0; i < byScore.length; i++) newRanks[byScore[i].userId] = i + 1;
      if (!mounted) return;
      setState(() {
        if (_prevRanks.isEmpty) _prevRanks = newRanks;
        _players = all; _loading = false; _refreshing = false; _countdown = _kRefresh;
      });
      _autoTier(); _entryCtrl.forward(from: 0);
    } catch (_) {
      if (mounted) setState(() { _loading = false; _refreshing = false; });
    }
  }

  List<UserProfile> _sorted([List<UserProfile>? src]) {
    final list = List<UserProfile>.from(src ?? _players);
    switch (_filter) {
      case _Filter.score:      list.sort((a, b) => b.totalScore.compareTo(a.totalScore));
      case _Filter.accuracy:   list.sort((a, b) => (b.accuracy ?? 0).compareTo(a.accuracy ?? 0));
      case _Filter.games:      list.sort((a, b) => b.totalGames.compareTo(a.totalGames));
      case _Filter.efficiency: list.sort((a, b) => b.efficiency.compareTo(a.efficiency));
    }
    return list;
  }

  List<UserProfile> get _byScore => List<UserProfile>.from(_players)
    ..sort((a, b) => b.totalScore.compareTo(a.totalScore));

  String _val(UserProfile p) {
    switch (_filter) {
      case _Filter.score:      return _fmt(p.totalScore);
      case _Filter.accuracy:   final a = p.accuracy; return a != null ? '${a.toStringAsFixed(1)}%' : '-';
      case _Filter.games:      return '${p.totalGames}';
      case _Filter.efficiency: return p.effStr;
    }
  }

  void _autoTier() {
    try {
      final me  = _players.firstWhere((p) => p.userId == _myId);
      final idx = _kLevels.indexOf(_levelOf(me.totalCorrect));
      if (idx >= 0 && idx != _selectedTierIdx) {
        setState(() => _selectedTierIdx = idx);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_tierScroll.hasClients) {
            _tierScroll.animateTo((idx * 100.0 - 40).clamp(0.0, double.infinity),
                duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
          }
        });
      }
    } catch (_) {}
  }

  List<UserProfile> _tierPlayers(int idx) {
    final t = _kLevels[idx];
    final n = idx + 1 < _kLevels.length ? _kLevels[idx + 1].min : null;
    return _players.where((p) =>
    p.totalCorrect >= t.min && (n == null || p.totalCorrect < n)).toList();
  }

  String _tierRange(int idx) {
    final t = _kLevels[idx];
    final n = idx + 1 < _kLevels.length ? _kLevels[idx + 1].min : null;
    return n != null ? '${t.min}–${n - 1} jawaban benar' : '${t.min}+ jawaban benar';
  }

  Widget _s(int i, Widget child) {
    final s = (i * 0.07).clamp(0.0, 0.60);
    final e = (s + 0.45).clamp(0.0, 1.0);
    return FadeTransition(
      opacity: CurvedAnimation(parent: _entryCtrl,
          curve: Interval(s, e, curve: Curves.easeOut)),
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
            .animate(CurvedAnimation(parent: _entryCtrl,
            curve: Interval(s, e, curve: Curves.easeOutCubic))),
        child: child,
      ),
    );
  }

  void _openProfile(UserProfile p) {
    if (p.userId.isEmpty) return;
    showPlayerProfile(context: context, playerName: p.displayName,
        senderId: p.userId, fallbackColor: _hex(p.avatarColor),
        fallbackInitials: p.avatarEmoji);
  }

  // ══════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppTheme.background,
        body: _loading ? _shimmer() : _body(),
      ),
    );
  }

  /// Batasi lebar konten agar tetap nyaman dibaca di layar lebar.
  Widget _centerCol(Widget w) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 860),
      child: w,
    ),
  );

  Widget _body() {
    return Stack(children: [
      Column(children: [
        _header(),
        Expanded(child: TabBarView(
          controller: _tab,
          children: [_centerCol(_globalTab()), _centerCol(_tierTab())],
        )),
      ]),
      if (_refreshing)
        Positioned(
          top: MediaQuery.of(context).padding.top + 10, right: 16,
          child: SizedBox(width: 18, height: 18,
              child: CircularProgressIndicator(strokeWidth: 2,
                  color: Colors.white.withValues(alpha: 0.65))),
        ),
    ]);
  }

  // ══════════════════════════════════════════════════════════════
  // HEADER
  // ══════════════════════════════════════════════════════════════
  Widget _header() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kHeaderA, _kHeaderB, _kHeaderC],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 16, 0),
                  child: Row(children: [
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (_, child) => Transform.scale(
                          scale: 1 + _pulseCtrl.value * 0.04, child: child),
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                        ),
                        child: const Center(child: Text('🏆', style: TextStyle(fontSize: 20))),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min, children: [
                      const Text('Papan Peringkat',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900,
                              color: Colors.white, letterSpacing: -0.5)),
                      if (_players.isNotEmpty)
                        Text('${_players.length} pemain terdaftar',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.62))),
                    ])),
                    GestureDetector(
                      onTap: () { HapticFeedback.mediumImpact(); _load(); _startTimer(); },
                      child: _CountdownRing(countdown: _countdown, total: _kRefresh),
                    ),
                  ]),
                ),

                // Stat strip
                if (_players.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _statStrip(),
                ],

                const SizedBox(height: 10),

                // Tab bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: TabBar(
                      controller: _tab,
                      indicator: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: const [
                          BoxShadow(color: Color(0x1A000000), blurRadius: 0, offset: Offset(0, 1)),
                        ],
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      labelPadding: EdgeInsets.zero,
                      tabs: [
                        _TabItem(emoji: '🌍', label: 'Global', active: _tabIdx == 0),
                        _TabItem(emoji: '🎖️', label: 'Per Tier', active: _tabIdx == 1),
                      ],
                    ),
                  ),
                ),

              ]))),

          // Curved connector: header → konten
          Container(
            height: 18,
            decoration: const BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(18), topRight: Radius.circular(18),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _statStrip() {
    final bs  = _byScore;
    final top = bs.isNotEmpty ? bs.first : null;
    final tot = _players.fold<int>(0, (s, p) => s + p.totalScore);
    final v   = _players.where((p) => p.accuracy != null).toList();
    final avg = v.isNotEmpty
        ? v.map((p) => p.accuracy!).reduce((a, b) => a + b) / v.length : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        if (top != null) ...[
          Expanded(child: _HeaderStat(
              icon: top.avatarEmoji, value: top.displayName,
              label: 'Juara Saat Ini', gold: true)),
          const SizedBox(width: 8),
        ],
        Expanded(child: _HeaderStat(icon: '🏆', value: _fmt(tot), label: 'Total Skor')),
        const SizedBox(width: 8),
        Expanded(child: _HeaderStat(
            icon: '🎯', value: '${avg.toStringAsFixed(1)}%', label: 'Rata Akurasi')),
      ]),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // GLOBAL TAB
  // ══════════════════════════════════════════════════════════════
  Widget _globalTab() {
    final sorted  = _sorted();
    final byScr   = _byScore;
    final top3    = sorted.take(3).toList();
    final rest    = sorted.length > 3 ? sorted.sublist(3) : <UserProfile>[];
    final myIdx   = sorted.indexWhere((p) => p.userId == _myId);
    final me      = myIdx >= 0 ? sorted[myIdx] : null;
    final myRank  = myIdx >= 0 ? myIdx + 1 : null;
    final above   = myIdx > 0 ? sorted[myIdx - 1] : null;
    final myRestIdx = myIdx >= 3 ? myIdx - 3 : -1;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        if (top3.isNotEmpty)
          SliverToBoxAdapter(child: _s(0, Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: _Podium(
              top3: top3, myId: _myId, filterVal: _val,
              pulseCtrl: _pulseCtrl, floatAnim: _floatAnim, onTap: _openProfile,
            ),
          ))),

        if (me != null && myRank != null && myRank > 3)
          SliverToBoxAdapter(child: _s(1, Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: _MyRankCard(
              player: me, rank: myRank, filter: _filter,
              filterVal: _val(me), above: above, byScore: byScr,
            ),
          ))),

        SliverPersistentHeader(pinned: true,
            delegate: _FilterDelegate(selected: _filter,
                onSelect: (f) { setState(() => _filter = f); _entryCtrl.forward(from: 0); })),

        if (rest.isNotEmpty)
          SliverToBoxAdapter(child: _s(2, _SectionRow(
            count: rest.length, myRank: myRank, showAll: _showAll,
            accent: _filter.accent,
            onToggle: () { HapticFeedback.mediumImpact();
            setState(() => _showAll = !_showAll); _entryCtrl.forward(from: 0); },
          ))),

        if (rest.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).padding.bottom + 32),
            sliver: _showAll || myRestIdx < 0
                ? _fullList(rest, byScr, startRank: 4)
                : _ctxList(rest, myRestIdx, byScr, startRankBase: 4),
          ),

        if (rest.isEmpty)
          SliverToBoxAdapter(child: _EmptyState()),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // TIER TAB
  // ══════════════════════════════════════════════════════════════
  Widget _tierTab() {
    final tier       = _kLevels[_selectedTierIdx];
    final tierAll    = _tierPlayers(_selectedTierIdx);
    final tierSorted = _sorted(tierAll);
    final myIdx      = tierSorted.indexWhere((p) => p.userId == _myId);
    final me         = myIdx >= 0 ? tierSorted[myIdx] : null;
    final myTierRank = myIdx >= 0 ? myIdx + 1 : null;
    final above      = myIdx > 0 ? tierSorted[myIdx - 1] : null;
    final byScr      = List<UserProfile>.from(tierAll)
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));

    UserProfile? meG;
    try { meG = _players.firstWhere((p) => p.userId == _myId); } catch (_) {}
    final myLevel  = meG != null ? _levelOf(meG.totalCorrect) : null;
    final isMyTier = myLevel != null && _kLevels[_selectedTierIdx] == myLevel;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        SliverToBoxAdapter(child: _s(0, _TierPicker(
          levels: _kLevels, selectedIdx: _selectedTierIdx, myLevel: myLevel,
          counts: List.generate(_kLevels.length, (i) => _tierPlayers(i).length),
          scrollCtrl: _tierScroll,
          onSelect: (i) { HapticFeedback.lightImpact();
          setState(() { _selectedTierIdx = i; _showAll = false; });
          _entryCtrl.forward(from: 0); },
        ))),

        SliverToBoxAdapter(child: _s(1, Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          child: _TierInfoCard(
            tier: tier, range: _tierRange(_selectedTierIdx),
            count: tierSorted.length, isMyTier: isMyTier,
            nextTier: _selectedTierIdx + 1 < _kLevels.length
                ? _kLevels[_selectedTierIdx + 1] : null,
          ),
        ))),

        if (me != null && myTierRank != null)
          SliverToBoxAdapter(child: _s(2, Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: _MyRankCard(
              player: me, rank: myTierRank, filter: _filter,
              filterVal: _val(me), above: above, byScore: byScr,
              tierLabel: '${tier.emoji} ${tier.title}',
            ),
          ))),

        SliverPersistentHeader(pinned: true,
            delegate: _FilterDelegate(selected: _filter,
                onSelect: (f) { setState(() => _filter = f); _entryCtrl.forward(from: 0); })),

        if (tierSorted.isNotEmpty)
          SliverToBoxAdapter(child: _s(3, _SectionRow(
            count: tierSorted.length, myRank: myTierRank, showAll: _showAll,
            accent: _filter.accent,
            onToggle: () { HapticFeedback.mediumImpact();
            setState(() => _showAll = !_showAll); _entryCtrl.forward(from: 0); },
          ))),

        if (tierSorted.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).padding.bottom + 32),
            sliver: (!isMyTier || _showAll || myIdx < 0)
                ? _fullList(tierSorted, byScr, startRank: 1)
                : _ctxList(tierSorted, myIdx, byScr, startRankBase: 1),
          ),

        if (tierSorted.isEmpty)
          SliverToBoxAdapter(child: _EmptyTier(tier: tier)),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // LIST BUILDERS
  // ══════════════════════════════════════════════════════════════
  SliverList _fullList(List<UserProfile> list, List<UserProfile> byScr,
      {required int startRank}) {
    return SliverList(delegate: SliverChildBuilderDelegate((_, i) {
      final p     = list[i];
      final rank  = startRank + i;
      final sRank = byScr.indexWhere((x) => x.userId == p.userId) + 1;
      final delta = _prevRanks[p.userId] != null ? (_prevRanks[p.userId]! - sRank) : 0;
      return _s(4 + (i % 6), _RankRow(
        player: p, rank: rank, filter: _filter,
        isMe: p.userId == _myId, delta: delta,
        val: _val(p), onTap: () => _openProfile(p),
      ));
    }, childCount: list.length));
  }

  SliverList _ctxList(List<UserProfile> list, int myIdx, List<UserProfile> byScr,
      {required int startRankBase}) {
    const r     = 3;
    final start = (myIdx - r).clamp(0, list.length - 1);
    final end   = (myIdx + r).clamp(0, list.length - 1);
    final slice = list.sublist(start, end + 1);
    final gapA  = start;
    final gapB  = list.length - 1 - end;

    final items = <_Item>[];
    if (gapA > 0) items.add(_GItem(gapA, startRankBase, true));
    for (int i = 0; i < slice.length; i++)
      items.add(_PItem(slice[i], startRankBase + start + i));
    if (gapB > 0) items.add(_GItem(gapB, startRankBase + end + 1, false));

    return SliverList(delegate: SliverChildBuilderDelegate((_, i) {
      final item = items[i];
      if (item is _GItem) {
        return _s(4 + i, _GapRow(
          count: item.count, startRank: item.startRank, above: item.above,
          accent: _filter.accent,
          onExpand: () { HapticFeedback.mediumImpact();
          setState(() => _showAll = true); _entryCtrl.forward(from: 0); },
        ));
      }
      final pi    = item as _PItem;
      final sRank = byScr.indexWhere((x) => x.userId == pi.p.userId) + 1;
      final delta = _prevRanks[pi.p.userId] != null ? (_prevRanks[pi.p.userId]! - sRank) : 0;
      return _s(4 + i, _RankRow(
        player: pi.p, rank: pi.rank, filter: _filter,
        isMe: pi.p.userId == _myId, delta: delta,
        val: _val(pi.p), onTap: () => _openProfile(pi.p),
      ));
    }, childCount: items.length));
  }

  Widget _shimmer() {
    final top = MediaQuery.of(context).padding.top;
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(children: [
        _Shimmer(h: 175 + top, r: 0),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: _Shimmer(h: 130)),
            const SizedBox(width: 8),
            Expanded(child: _Shimmer(h: 164)),
            const SizedBox(width: 8),
            Expanded(child: _Shimmer(h: 110)),
          ]),
        ),
        const SizedBox(height: 10),
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: _Shimmer(h: 78)),
        const SizedBox(height: 8),
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: _Shimmer(h: 40, r: 20)),
        const SizedBox(height: 10),
        for (int i = 0; i < 7; i++)
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: _Shimmer(h: 56)),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// HEADER STAT
// ══════════════════════════════════════════════════════════════

class _HeaderStat extends StatelessWidget {
  final String icon, value, label;
  final bool gold;
  const _HeaderStat({required this.icon, required this.value, required this.label, this.gold = false});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: gold
          ? _kGold.withValues(alpha: 0.15)
          : Colors.white.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: gold ? _kGold.withValues(alpha: 0.30) : Colors.white.withValues(alpha: 0.15),
      ),
    ),
    child: Row(children: [
      Text(icon, style: const TextStyle(fontSize: 14)),
      const SizedBox(width: 7),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, children: [
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800,
                    color: gold ? _kGoldLt : Colors.white, letterSpacing: -0.2)),
            Text(label, style: TextStyle(fontSize: 8,
                color: Colors.white.withValues(alpha: 0.52))),
          ])),
    ]),
  );
}

// ══════════════════════════════════════════════════════════════
// TAB ITEM
// ══════════════════════════════════════════════════════════════

class _TabItem extends StatelessWidget {
  final String emoji, label; final bool active;
  const _TabItem({required this.emoji, required this.label, required this.active});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(emoji, style: TextStyle(fontSize: active ? 13 : 12)),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800,
          color: active ? AppTheme.primaryDark : Colors.white.withValues(alpha: 0.75))),
    ],
  );
}

// ══════════════════════════════════════════════════════════════
// COUNTDOWN RING
// ══════════════════════════════════════════════════════════════

class _CountdownRing extends StatelessWidget {
  final int countdown, total;
  const _CountdownRing({required this.countdown, required this.total});

  @override
  Widget build(BuildContext context) {
    final frac   = countdown / total;
    final urgent = frac < 0.25;
    final col    = urgent ? const Color(0xFFFCA5A5) : Colors.white.withValues(alpha: 0.75);
    return SizedBox(width: 36, height: 36,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox(width: 32, height: 32, child: CircularProgressIndicator(
          value: frac, strokeWidth: 2, strokeCap: StrokeCap.round,
          color: col, backgroundColor: Colors.white.withValues(alpha: 0.12),
        )),
        Icon(Icons.refresh_rounded, size: 13, color: col),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// PODIUM — "Ribbon Stage" v5
//
// Konsep: Banner/ribbon horizontal tiga lapis.
// • Tidak ada podium bertingkat → tidak ada height mismatch
// • Setiap pemain tampil di "ribbon card" penuh lebar
// • #1 di paling atas (lebih besar, gold accent)
// • #2 dan #3 di bawahnya berdampingan (lebih kecil)
// • Semua ukuran di-measure dari MediaQuery → 0% overflow risk
// • Animasi hanya visual (shimmer, pulse, halo) tidak mengubah layout
// ══════════════════════════════════════════════════════════════

class _Podium extends StatefulWidget {
  final List<UserProfile> top3;
  final String? myId;
  final String Function(UserProfile) filterVal;
  final AnimationController pulseCtrl;
  final Animation<double> floatAnim;
  final void Function(UserProfile) onTap;
  const _Podium({
    required this.top3, required this.myId, required this.filterVal,
    required this.pulseCtrl, required this.floatAnim, required this.onTap,
  });
  @override State<_Podium> createState() => _PodiumState();
}

class _PodiumState extends State<_Podium> with TickerProviderStateMixin {
  late final AnimationController _shimCtrl;
  late final AnimationController _haloCtrl;

  @override
  void initState() {
    super.initState();
    _shimCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 1800))..repeat();
    _haloCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 2800))..repeat();
  }

  @override
  void dispose() {
    _shimCtrl.dispose();
    _haloCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p1 = widget.top3.isNotEmpty ? widget.top3[0] : null;
    final p2 = widget.top3.length > 1  ? widget.top3[1] : null;
    final p3 = widget.top3.length > 2  ? widget.top3[2] : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Rank #1 ribbon (full width) ──
          if (p1 != null)
            _RibbonCard(
              player: p1, rank: 1,
              isMe: p1.userId == widget.myId,
              val: widget.filterVal(p1),
              shimCtrl: _shimCtrl,
              haloCtrl: _haloCtrl,
              pulseCtrl: widget.pulseCtrl,
              onTap: widget.onTap,
            ),

          if (p1 != null && (p2 != null || p3 != null))
            const SizedBox(height: 8),

          // ── Rank #2 and #3 side by side ──
          if (p2 != null || p3 != null)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (p2 != null)
                    Expanded(child: _RibbonCard(
                      player: p2, rank: 2,
                      isMe: p2.userId == widget.myId,
                      val: widget.filterVal(p2),
                      shimCtrl: _shimCtrl,
                      haloCtrl: _haloCtrl,
                      pulseCtrl: widget.pulseCtrl,
                      onTap: widget.onTap,
                    )),
                  if (p2 != null && p3 != null)
                    const SizedBox(width: 8),
                  if (p3 != null)
                    Expanded(child: _RibbonCard(
                      player: p3, rank: 3,
                      isMe: p3.userId == widget.myId,
                      val: widget.filterVal(p3),
                      shimCtrl: _shimCtrl,
                      haloCtrl: _haloCtrl,
                      pulseCtrl: widget.pulseCtrl,
                      onTap: widget.onTap,
                    )),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── Ribbon card ───────────────────────────────────────────────

// Theme data per rank
const _kRibbonTheme = <Map<String, dynamic>>[
  // rank 1
  {
    'gradA':   Color(0xFFFFFBEB),
    'gradB':   Color(0xFFFEF3C7),
    'accent':  Color(0xFFD97706),
    'accentL': Color(0xFFFDE68A),
    'text':    Color(0xFF78350F),
    'shimmer': Color(0xFFFFE566),
    'border':  Color(0xFFFBBF24),
  },
  // rank 2
  {
    'gradA':   Color(0xFFF8FAFC),
    'gradB':   Color(0xFFF1F5F9),
    'accent':  Color(0xFF64748B),
    'accentL': Color(0xFFE2E8F0),
    'text':    Color(0xFF334155),
    'shimmer': Color(0xFFFFFFFF),
    'border':  Color(0xFFCBD5E1),
  },
  // rank 3
  {
    'gradA':   Color(0xFFFFFAF5),
    'gradB':   Color(0xFFFFF7ED),
    'accent':  Color(0xFFB45309),
    'accentL': Color(0xFFE8C9A0),
    'text':    Color(0xFF7C2D12),
    'shimmer': Color(0xFFE8C9A0),
    'border':  Color(0xFFCD9060),
  },
];

const _kRankLabel = ['JUARA 1', 'JUARA 2', 'JUARA 3'];
const _kMedalBig  = ['🥇', '🥈', '🥉'];

class _RibbonCard extends StatelessWidget {
  final UserProfile player;
  final int rank;
  final bool isMe;
  final String val;
  final AnimationController shimCtrl, haloCtrl, pulseCtrl;
  final void Function(UserProfile) onTap;

  const _RibbonCard({
    required this.player, required this.rank, required this.isMe,
    required this.val, required this.shimCtrl, required this.haloCtrl,
    required this.pulseCtrl, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t       = _kRibbonTheme[rank - 1];
    final lv      = _levelOf(player.totalCorrect);
    final isFirst = rank == 1;
    final avSz    = isFirst ? 56.0 : 44.0;

    return GestureDetector(
      onTap: () => onTap(player),
      child: AnimatedBuilder(
        animation: shimCtrl,
        builder: (_, child) => _ShimCard(
          t: shimCtrl.value,
          shimColor: t['shimmer'] as Color,
          gradA: t['gradA'] as Color,
          gradB: t['gradB'] as Color,
          border: t['border'] as Color,
          accent: t['accent'] as Color,
          isFirst: isFirst,
          child: child!,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isFirst ? 16 : 12,
            vertical:   isFirst ? 14 : 11,
          ),
          child: isFirst
              ? _FirstLayout(
            player: player, rank: rank, isMe: isMe, val: val,
            lv: lv, t: t, avSz: avSz,
            haloCtrl: haloCtrl, pulseCtrl: pulseCtrl,
          )
              : _OtherLayout(
            player: player, rank: rank, isMe: isMe, val: val,
            lv: lv, t: t, avSz: avSz,
            haloCtrl: haloCtrl,
          ),
        ),
      ),
    );
  }
}

// ── Shimmer card painter ──────────────────────────────────────

class _ShimCard extends StatelessWidget {
  final double t;
  final Color shimColor, gradA, gradB, border, accent;
  final bool isFirst;
  final Widget child;
  const _ShimCard({
    required this.t, required this.shimColor,
    required this.gradA, required this.gradB,
    required this.border, required this.accent,
    required this.isFirst, required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final radius = isFirst ? 20.0 : 16.0;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          colors: [gradA, gradB],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        border: Border.all(color: border.withValues(alpha: 0.55), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isFirst ? 0.22 : 0.12),
            blurRadius: isFirst ? 16 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(children: [
        // shimmer sweep — purely visual, zero layout impact
        Positioned.fill(child: IgnorePointer(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1.5 + t * 3.5, -0.5),
                end:   Alignment(-0.5 + t * 3.5,  0.5),
                colors: [
                  shimColor.withValues(alpha: 0),
                  shimColor.withValues(alpha: 0.22),
                  shimColor.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        )),
        child,
      ]),
    );
  }
}

// ── #1 layout: horizontal, avatar kiri, info kanan ───────────

class _FirstLayout extends StatelessWidget {
  final UserProfile player;
  final int rank;
  final bool isMe;
  final String val;
  final _Level lv;
  final Map<String, dynamic> t;
  final double avSz;
  final AnimationController haloCtrl, pulseCtrl;
  const _FirstLayout({
    required this.player, required this.rank, required this.isMe,
    required this.val, required this.lv, required this.t,
    required this.avSz, required this.haloCtrl, required this.pulseCtrl,
  });

  @override
  Widget build(BuildContext context) {
    final accent  = t['accent']  as Color;
    final accentL = t['accentL'] as Color;
    final text    = t['text']    as Color;

    return Row(children: [
      // ── Left: avatar + halo ──
      _HaloAvatar(
        player: player, isMe: isMe, isChamp: true,
        avSz: avSz, accent: accent, accentL: accentL,
        haloCtrl: haloCtrl, pulseCtrl: pulseCtrl,
      ),

      const SizedBox(width: 14),

      // ── Right: info ──
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // rank badge row
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(_kMedalBig[0], style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 5),
                Text(_kRankLabel[0], style: TextStyle(
                    fontSize: 8.5, fontWeight: FontWeight.w900,
                    color: text, letterSpacing: 1.0)),
              ]),
            ),
            const SizedBox(width: 6),
            // animated crown pulse
            AnimatedBuilder(
              animation: pulseCtrl,
              builder: (_, __) => Transform.translate(
                offset: Offset(0, -1 + pulseCtrl.value * 3),
                child: Text('👑', style: TextStyle(
                    fontSize: 16 + pulseCtrl.value * 2)),
              ),
            ),
          ]),

          const SizedBox(height: 7),

          // name
          Text(
            isMe ? '${player.displayName} ✦' : player.displayName,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w900,
                color: text, letterSpacing: -0.3),
          ),

          const SizedBox(height: 6),

          // score + level row
          Row(children: [
            // score pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [accent, accent.withValues(alpha: 0.75)]),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 0, offset: const Offset(0, 2))],
              ),
              child: Text(val, style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w900,
                  color: Colors.white, letterSpacing: -0.3)),
            ),
            const SizedBox(width: 8),
            // level chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: lv.color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: lv.color.withValues(alpha: 0.28)),
              ),
              child: Text('${lv.emoji} ${lv.title}', style: TextStyle(
                  fontSize: 8, fontWeight: FontWeight.w700, color: lv.color)),
            ),
          ]),
        ],
      )),
    ]);
  }
}

// ── #2 #3 layout: vertical, avatar atas, info bawah ──────────

class _OtherLayout extends StatelessWidget {
  final UserProfile player;
  final int rank;
  final bool isMe;
  final String val;
  final _Level lv;
  final Map<String, dynamic> t;
  final double avSz;
  final AnimationController haloCtrl;
  const _OtherLayout({
    required this.player, required this.rank, required this.isMe,
    required this.val, required this.lv, required this.t,
    required this.avSz, required this.haloCtrl,
  });

  @override
  Widget build(BuildContext context) {
    final accent  = t['accent']  as Color;
    final accentL = t['accentL'] as Color;
    final text    = t['text']    as Color;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // medal
        Text(_kMedalBig[rank - 1], style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 6),

        // avatar + halo
        _HaloAvatar(
          player: player, isMe: isMe, isChamp: false,
          avSz: avSz, accent: accent, accentL: accentL,
          haloCtrl: haloCtrl, pulseCtrl: null,
        ),

        const SizedBox(height: 8),

        // name
        Text(
          isMe ? '${player.displayName} ✦' : player.displayName,
          maxLines: 1, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w800,
              color: text, letterSpacing: -0.2),
        ),

        const SizedBox(height: 5),

        // score pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [accent, accent.withValues(alpha: 0.75)]),
            borderRadius: BorderRadius.circular(9),
            boxShadow: [BoxShadow(
                color: accent.withValues(alpha: 0.30),
                blurRadius: 0, offset: const Offset(0, 2))],
          ),
          child: Text(val, style: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.w900,
              color: Colors.white, letterSpacing: -0.3)),
        ),

        const SizedBox(height: 4),

        // rank badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: accent.withValues(alpha: 0.28)),
          ),
          child: Text(_kRankLabel[rank - 1], style: TextStyle(
              fontSize: 7, fontWeight: FontWeight.w900,
              color: text, letterSpacing: 0.8)),
        ),

        const SizedBox(height: 4),

        // level
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: lv.color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: lv.color.withValues(alpha: 0.20)),
          ),
          child: Text('${lv.emoji} ${lv.title}', style: TextStyle(
              fontSize: 7, fontWeight: FontWeight.w700, color: lv.color)),
        ),
      ],
    );
  }
}

// ── Halo + Avatar widget ──────────────────────────────────────

class _HaloAvatar extends StatelessWidget {
  final UserProfile player;
  final bool isMe, isChamp;
  final double avSz;
  final Color accent, accentL;
  final AnimationController haloCtrl;
  final AnimationController? pulseCtrl;
  const _HaloAvatar({
    required this.player, required this.isMe, required this.isChamp,
    required this.avSz, required this.accent, required this.accentL,
    required this.haloCtrl, required this.pulseCtrl,
  });

  @override
  Widget build(BuildContext context) {
    // Total widget size is fixed — halo arcs drawn inside this box
    final boxSz = avSz + (isChamp ? 26.0 : 20.0);

    return SizedBox(
      width: boxSz, height: boxSz,
      child: Stack(alignment: Alignment.center, children: [
        // glow ring (pulse, purely decorative)
        if (pulseCtrl != null)
          AnimatedBuilder(
            animation: pulseCtrl!,
            builder: (_, __) => Container(
              width: avSz + 18,
              height: avSz + 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(
                  color: accent.withValues(alpha: 0.18 + pulseCtrl!.value * 0.18),
                  blurRadius: 16, spreadRadius: 2,
                )],
              ),
            ),
          ),

        // spinning halo arcs — painted inside fixed Positioned.fill
        Positioned.fill(child: AnimatedBuilder(
          animation: haloCtrl,
          builder: (_, __) => CustomPaint(
            painter: _ArcHaloPainter(
                haloCtrl.value, accent, accentL, isChamp: isChamp),
          ),
        )),

        // white disc
        Container(
          width: avSz + 8,
          height: avSz + 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [BoxShadow(
                color: accent.withValues(alpha: 0.18), blurRadius: 8)],
          ),
        ),

        // avatar
        ProfileFramedAvatar(
          emoji: player.avatarEmoji,
          color: _hex(player.avatarColor),
          frame: kFrames.firstWhere(
                  (f) => f.id == player.avatarFrame, orElse: () => kFrames[0]),
          size: avSz,
        ),

        // "ME" dot
        if (isMe)
          Positioned(
            right: isChamp ? 3 : 1,
            top:   isChamp ? 3 : 1,
            child: Container(
              width: 17, height: 17,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFFF6B9D), Color(0xFF7C3AED)]),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Center(child: Text('✦',
                  style: TextStyle(fontSize: 8, color: Colors.white))),
            ),
          ),
      ]),
    );
  }
}

// ── Arc halo painter ──────────────────────────────────────────

class _ArcHaloPainter extends CustomPainter {
  final double t;
  final Color accent, accentL;
  final bool isChamp;
  const _ArcHaloPainter(this.t, this.accent, this.accentL,
      {this.isChamp = false});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final r  = math.min(cx, cy) - 2;
    final n  = isChamp ? 3 : 2;
    for (int i = 0; i < n; i++) {
      final start = t * math.pi * (isChamp ? 3 : 2) + i * math.pi * 2 / n;
      final sweep = math.pi * 0.85;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        start, sweep, false,
        Paint()
          ..shader = SweepGradient(
            colors: [
              accentL.withValues(alpha: 0.0),
              accentL,
              accent,
              accentL.withValues(alpha: 0.0),
            ],
            transform: GradientRotation(start),
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r))
          ..style = PaintingStyle.stroke
          ..strokeWidth = isChamp ? 3.0 : 2.0
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcHaloPainter o) =>
      o.t != t || o.isChamp != isChamp;
}


// ══════════════════════════════════════════════════════════════
// MY RANK CARD
// ══════════════════════════════════════════════════════════════

class _MyRankCard extends StatefulWidget {
  final UserProfile player; final int rank; final _Filter filter;
  final String filterVal; final UserProfile? above; final List<UserProfile> byScore;
  final String? tierLabel;
  const _MyRankCard({required this.player, required this.rank, required this.filter,
    required this.filterVal, required this.above, required this.byScore, this.tierLabel});
  @override State<_MyRankCard> createState() => _MyRankCardState();
}

class _MyRankCardState extends State<_MyRankCard> with TickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _expCtrl, _glowCtrl, _barCtrl;
  late final Animation<double> _expAnim, _glowAnim, _barAnim;
  int? _gap; double _prog = 0.0;

  @override
  void initState() {
    super.initState();
    _expCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
    _glowCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
    _barCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _expAnim  = CurvedAnimation(parent: _expCtrl,  curve: Curves.easeOutCubic);
    _glowAnim = CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut);
    _barAnim  = CurvedAnimation(parent: _barCtrl,  curve: Curves.easeOutCubic);
    _compute();
  }

  @override
  void didUpdateWidget(_MyRankCard old) {
    super.didUpdateWidget(old);
    if (widget.player.totalScore != old.player.totalScore || widget.filter != old.filter) {
      _compute(); _barCtrl.forward(from: 0);
    }
  }

  void _compute() {
    final idx = widget.byScore.indexWhere((p) => p.userId == widget.player.userId);
    if (idx > 0) {
      _gap  = widget.byScore[idx - 1].totalScore - widget.player.totalScore;
      _prog = widget.byScore[idx - 1].totalScore > 0
          ? (widget.player.totalScore / widget.byScore[idx - 1].totalScore).clamp(0.0, 1.0) : 0.0;
    } else { _gap = null; _prog = 1.0; }
  }

  @override
  void dispose() { _expCtrl.dispose(); _glowCtrl.dispose(); _barCtrl.dispose(); super.dispose(); }

  void _toggle() {
    HapticFeedback.lightImpact();
    setState(() => _expanded = !_expanded);
    if (_expanded) {
      _expCtrl.forward();
      Future.delayed(const Duration(milliseconds: 140), () { if (mounted) _barCtrl.forward(from: 0); });
    } else { _expCtrl.reverse(); }
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.filter.accent;
    final lv     = _levelOf(widget.player.totalCorrect);
    final isTop3 = widget.rank <= 3;

    return AnimatedBuilder(
      animation: _glowAnim,
      builder: (_, child) => Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: accent.withValues(alpha: 0.20 + _glowAnim.value * 0.12), width: 1.5),
          boxShadow: [BoxShadow(
              color: accent.withValues(alpha: 0.07 + _glowAnim.value * 0.05),
              blurRadius: 10, offset: const Offset(0, 3))],
        ),
        clipBehavior: Clip.hardEdge,
        child: child,
      ),
      child: Column(children: [
        // accent top bar
        Container(height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [accent, _dk(accent)]),
              borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16), topRight: Radius.circular(16)),
            )),

        GestureDetector(
          onTap: _toggle,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(children: [
              Container(
                decoration: BoxDecoration(shape: BoxShape.circle,
                    border: Border.all(color: accent.withValues(alpha: 0.35), width: 2)),
                child: ProfileFramedAvatar(
                  emoji: widget.player.avatarEmoji, color: _hex(widget.player.avatarColor),
                  frame: kFrames.firstWhere((f) => f.id == widget.player.avatarFrame, orElse: () => kFrames[0]),
                  size: 38,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min, children: [
                    Row(children: [
                      Text('Posisiku', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600,
                          color: accent.withValues(alpha: 0.52), letterSpacing: 0.2)),
                      if (widget.tierLabel != null) ...[ const SizedBox(width: 4),
                        Text('· ${widget.tierLabel}', style: TextStyle(
                            fontSize: 9, color: accent.withValues(alpha: 0.38))),
                      ],
                    ]),
                    const SizedBox(height: 2),
                    Row(children: [
                      Flexible(child: Text(widget.player.displayName, maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
                              color: accent, letterSpacing: -0.3))),
                      const SizedBox(width: 5),
                      _LvBadge(lv),
                    ]),
                  ])),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(8),
                          boxShadow: [BoxShadow(color: _dk(accent).withValues(alpha: 0.50),
                              blurRadius: 0, offset: const Offset(0, 1.5))]),
                      child: Text(isTop3 ? '${_kMedals[widget.rank - 1]} #${widget.rank}' : '#${widget.rank}',
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900,
                              color: Colors.white, letterSpacing: -0.2)),
                    ),
                    const SizedBox(height: 3),
                    Text(widget.filterVal, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900,
                        color: accent, letterSpacing: -0.5)),
                    Text(widget.filter.unit, style: TextStyle(fontSize: 8,
                        color: accent.withValues(alpha: 0.48), fontWeight: FontWeight.w600)),
                  ]),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: _expanded ? 0.5 : 0, duration: const Duration(milliseconds: 220),
                child: Icon(Icons.keyboard_arrow_down_rounded, size: 16,
                    color: accent.withValues(alpha: 0.50)),
              ),
            ]),
          ),
        ),

        SizeTransition(
          sizeFactor: _expAnim,
          child: Column(children: [
            Divider(height: 1, color: accent.withValues(alpha: 0.08)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(children: [
                Row(children: [
                  _mStat('🏆', _fmt(widget.player.totalScore), 'Skor', AppTheme.primary),
                  const SizedBox(width: 6),
                  _mStat('🎯',
                      widget.player.accuracy != null
                          ? '${widget.player.accuracy!.toStringAsFixed(1)}%' : '-',
                      'Akurasi', AppTheme.emerald),
                  const SizedBox(width: 6),
                  _mStat('🎮', '${widget.player.totalGames}', 'Game', AppTheme.slateIndigo),
                  const SizedBox(width: 6),
                  _mStat('✅', '${widget.player.totalCorrect}', 'Benar', AppTheme.warningAmber),
                ]),
                if (widget.filter == _Filter.score) ...[ const SizedBox(height: 10),
                  if (_gap != null && widget.above != null)
                    _GapBar(gap: _gap!, myScore: widget.player.totalScore,
                        aboveName: widget.above!.displayName,
                        accent: accent, progress: _prog, barAnim: _barAnim)
                  else
                    Row(children: [
                      const Text('🏆 ', style: TextStyle(fontSize: 13)),
                      Text('Kamu di puncak — pertahankan!', style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700,
                          color: AppTheme.warningAmber)),
                    ]),
                ],
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// RANK ROW
// ══════════════════════════════════════════════════════════════

class _RankRow extends StatefulWidget {
  final UserProfile player; final int rank; final _Filter filter;
  final bool isMe; final int delta; final String val; final VoidCallback onTap;
  const _RankRow({required this.player, required this.rank, required this.filter,
    required this.isMe, required this.delta, required this.val, required this.onTap});
  @override State<_RankRow> createState() => _RankRowState();
}

class _RankRowState extends State<_RankRow> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 90));
    _scale = Tween<double>(begin: 1.0, end: 0.97)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final accent = widget.filter.accent;
    final lv     = _levelOf(widget.player.totalCorrect);
    final isTop3 = widget.rank <= 3;

    final Color rankC;
    if (widget.isMe)         rankC = accent;
    else if (widget.rank == 1) rankC = _kMedalC[0];
    else if (widget.rank == 2) rankC = _kMedalC[1];
    else if (widget.rank == 3) rankC = _kMedalC[2];
    else                     rankC = AppTheme.textHint;

    return GestureDetector(
      onTapDown:   (_) { if (!_pressed) { _pressed = true; _ctrl.forward(); } },
      onTapUp:     (_) async { _pressed = false; await _ctrl.reverse(); widget.onTap(); },
      onTapCancel: () { _pressed = false; _ctrl.reverse(); },
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
        child: Container(
          margin: const EdgeInsets.only(bottom: 5),
          decoration: BoxDecoration(
            color: widget.isMe ? accent.withValues(alpha: 0.05) : AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.isMe
                  ? accent.withValues(alpha: 0.26)
                  : isTop3 ? rankC.withValues(alpha: 0.14) : AppTheme.border,
              width: widget.isMe ? 1.5 : 1.0,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              // Rank
              SizedBox(width: 32,
                child: isTop3
                    ? Text(_kMedals[widget.rank - 1], textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18))
                    : Text('${widget.rank}', textAlign: TextAlign.center,
                    style: TextStyle(fontSize: widget.rank < 10 ? 13 : 11,
                        fontWeight: FontWeight.w900, color: rankC)),
              ),
              const SizedBox(width: 8),
              ProfileFramedAvatar(
                emoji: widget.player.avatarEmoji, color: _hex(widget.player.avatarColor),
                frame: kFrames.firstWhere((f) => f.id == widget.player.avatarFrame, orElse: () => kFrames[0]),
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min, children: [
                    Row(children: [
                      Flexible(child: Text(widget.player.displayName, maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800,
                              color: widget.isMe ? accent : AppTheme.textPrimary,
                              letterSpacing: -0.2))),
                      if (widget.isMe) ...[ const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                              color: accent, borderRadius: BorderRadius.circular(4)),
                          child: const Text('kamu', style: TextStyle(
                              fontSize: 6.5, fontWeight: FontWeight.w900, color: Colors.white)),
                        ),
                      ],
                      if (widget.delta != 0) ...[ const SizedBox(width: 4),
                        _DeltaChip(delta: widget.delta),
                      ],
                    ]),
                    const SizedBox(height: 3),
                    Row(children: [
                      _LvBadge(lv),
                      if (widget.player.badgeId != 'none') ...() {
                        final bd = kBadges.firstWhere((b) => b.id == widget.player.badgeId, orElse: () => kBadges[0]);
                        return [ const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: bd.color.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(color: bd.color.withValues(alpha: 0.20)),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Text(bd.emoji, style: const TextStyle(fontSize: 7)),
                              const SizedBox(width: 2),
                              Text(bd.label, style: TextStyle(fontSize: 7,
                                  fontWeight: FontWeight.w800, color: bd.color)),
                            ]),
                          ),
                        ];
                      }(),
                      if (widget.player.tagline.isNotEmpty) ...[ const SizedBox(width: 5),
                        Expanded(child: Text('· ${widget.player.tagline}',
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 9, fontStyle: FontStyle.italic,
                                color: AppTheme.textHint.withValues(alpha: 0.85)))),
                      ],
                    ]),
                  ])),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min, children: [
                    Text(widget.val, style: TextStyle(
                        fontSize: widget.isMe ? 16 : isTop3 ? 14 : 13.5,
                        fontWeight: FontWeight.w900,
                        color: widget.isMe ? accent : isTop3 ? rankC : AppTheme.textPrimary,
                        letterSpacing: -0.4)),
                    Text(widget.filter.unit, style: const TextStyle(fontSize: 7.5,
                        fontWeight: FontWeight.w600, color: AppTheme.textHint)),
                  ]),
            ]),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// SECTION ROW
// ══════════════════════════════════════════════════════════════

class _SectionRow extends StatelessWidget {
  final int count; final int? myRank;
  final bool showAll; final Color accent; final VoidCallback onToggle;
  const _SectionRow({required this.count, required this.myRank, required this.showAll,
    required this.accent, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final canToggle = count > 7;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 16, 4),
      child: Row(children: [
        Text('$count pemain', style: const TextStyle(fontSize: 11,
            fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
        const Spacer(),
        if (canToggle)
          GestureDetector(
            onTap: onToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: showAll ? accent : AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: showAll ? _dk(accent) : AppTheme.border),
                boxShadow: [BoxShadow(color: showAll ? _dk(accent) : AppTheme.border,
                    blurRadius: 0, offset: const Offset(0, 1.5))],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(showAll ? Icons.compress_rounded : Icons.expand_rounded,
                    size: 11, color: showAll ? Colors.white : accent),
                const SizedBox(width: 4),
                Text(showAll ? 'Ringkas' : 'Lihat Semua',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                        color: showAll ? Colors.white : accent)),
              ]),
            ),
          ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// TIER PICKER
// ══════════════════════════════════════════════════════════════

class _TierPicker extends StatelessWidget {
  final List<_Level> levels; final int selectedIdx; final _Level? myLevel;
  final List<int> counts; final ScrollController scrollCtrl; final ValueChanged<int> onSelect;
  const _TierPicker({required this.levels, required this.selectedIdx, required this.myLevel,
    required this.counts, required this.scrollCtrl, required this.onSelect});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: ListView.builder(
      controller: scrollCtrl, scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: levels.length,
      itemBuilder: (_, i) {
        final lv    = levels[i];
        final isOn  = i == selectedIdx;
        final isMe  = lv == myLevel;
        final count = counts[i];
        return GestureDetector(
          onTap: () => onSelect(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180), curve: Curves.easeOutCubic,
            margin: const EdgeInsets.only(right: 8, top: 7, bottom: 5),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isOn ? lv.color : AppTheme.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isOn ? _dk(lv.color, 0.08)
                    : isMe ? lv.color.withValues(alpha: 0.42) : AppTheme.border,
                width: isMe && !isOn ? 1.5 : 1.0,
              ),
              boxShadow: isOn ? [
                BoxShadow(color: _dk(lv.color).withValues(alpha: 0.45),
                    blurRadius: 0, offset: const Offset(0, 2)),
              ] : [const BoxShadow(color: AppTheme.border, blurRadius: 0, offset: Offset(0, 1))],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(lv.emoji, style: TextStyle(fontSize: isOn ? 14 : 13)),
              const SizedBox(width: 5),
              Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(lv.title, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800,
                    color: isOn ? Colors.white : AppTheme.textPrimary)),
                Row(children: [
                  Text('$count', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w600,
                      color: isOn ? Colors.white.withValues(alpha: 0.68) : AppTheme.textHint)),
                  if (isMe) ...[ const SizedBox(width: 3),
                    Text('· kamu', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700,
                        color: isOn ? Colors.white.withValues(alpha: 0.72) : lv.color)),
                  ],
                ]),
              ]),
            ]),
          ),
        );
      },
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// TIER INFO CARD
// ══════════════════════════════════════════════════════════════

class _TierInfoCard extends StatelessWidget {
  final _Level tier; final String range; final int count;
  final bool isMyTier; final _Level? nextTier;
  const _TierInfoCard({required this.tier, required this.range, required this.count,
    required this.isMyTier, this.nextTier});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 2),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppTheme.surface, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: isMyTier
          ? tier.color.withValues(alpha: 0.28) : AppTheme.border),
      boxShadow: [BoxShadow(
        color: isMyTier ? tier.color.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.02),
        blurRadius: 8, offset: const Offset(0, 2),
      )],
    ),
    child: Row(children: [
      Container(width: 46, height: 46,
          decoration: BoxDecoration(
            color: tier.color.withValues(alpha: 0.09), shape: BoxShape.circle,
            border: Border.all(color: tier.color.withValues(alpha: 0.20)),
          ),
          child: Center(child: Text(tier.emoji, style: const TextStyle(fontSize: 24)))),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(tier.title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900,
              color: tier.color, letterSpacing: -0.3)),
          if (isMyTier) ...[ const SizedBox(width: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: tier.color.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: tier.color.withValues(alpha: 0.22)),
              ),
              child: Text('Tier Kamu', style: TextStyle(fontSize: 8,
                  fontWeight: FontWeight.w800, color: tier.color)),
            ),
          ],
        ]),
        const SizedBox(height: 2),
        Text(range, style: const TextStyle(fontSize: 10,
            color: AppTheme.textSecondary, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        Row(children: [
          _TBadge('👥 $count pemain', tier.color),
          if (nextTier != null) ...[ const SizedBox(width: 6),
            _TBadge('${nextTier!.emoji} ${nextTier!.title} →', nextTier!.color),
          ],
        ]),
      ])),
    ]),
  );
}

class _TBadge extends StatelessWidget {
  final String label; final Color color;
  const _TBadge(this.label, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(7)),
    child: Text(label, style: TextStyle(fontSize: 9,
        fontWeight: FontWeight.w700, color: color)),
  );
}

// ══════════════════════════════════════════════════════════════
// SHARED SMALL COMPONENTS
// ══════════════════════════════════════════════════════════════

class _LvBadge extends StatelessWidget {
  final _Level lv; const _LvBadge(this.lv);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    decoration: BoxDecoration(
      color: lv.color.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: lv.color.withValues(alpha: 0.18)),
    ),
    child: Text('${lv.emoji} ${lv.title}', style: TextStyle(fontSize: 7.5,
        fontWeight: FontWeight.w700, color: lv.color)),
  );
}

Widget _mStat(String emoji, String val, String label, Color color) =>
    Expanded(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(emoji, style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 2),
        Text(val, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900,
            color: color, letterSpacing: -0.3)),
        Text(label, style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.w600,
            color: color.withValues(alpha: 0.55))),
      ]),
    ));

// ══════════════════════════════════════════════════════════════
// GAP ROW
// ══════════════════════════════════════════════════════════════

class _GapRow extends StatelessWidget {
  final int count, startRank; final bool above;
  final Color accent; final VoidCallback onExpand;
  const _GapRow({required this.count, required this.startRank, required this.above,
    required this.accent, required this.onExpand});

  @override
  Widget build(BuildContext context) {
    final label = above
        ? '$count peringkat di atas  (#$startRank–#${startRank + count - 1})'
        : '$count peringkat di bawah  (#$startRank–#${startRank + count - 1})';
    return GestureDetector(
      onTap: onExpand,
      child: Container(
        margin: const EdgeInsets.only(bottom: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accent.withValues(alpha: 0.13)),
        ),
        child: Row(children: [
          Column(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) =>
              Container(width: 3, height: 3,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.25 + i * 0.12),
                    shape: BoxShape.circle,
                  )))),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: TextStyle(fontSize: 10.5,
              fontWeight: FontWeight.w700, color: accent.withValues(alpha: 0.75)))),
          Icon(Icons.keyboard_arrow_down_rounded, size: 15,
              color: accent.withValues(alpha: 0.50)),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// GAP BAR
// ══════════════════════════════════════════════════════════════

class _GapBar extends StatelessWidget {
  final int gap, myScore; final String aboveName;
  final Color accent; final double progress; final Animation<double> barAnim;
  const _GapBar({required this.gap, required this.myScore, required this.aboveName,
    required this.accent, required this.progress, required this.barAnim});

  @override
  Widget build(BuildContext context) => Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
    RichText(text: TextSpan(
      style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
      children: [
        const TextSpan(text: 'Butuh '),
        TextSpan(text: '+${_fmt(gap)} pts ',
            style: TextStyle(fontWeight: FontWeight.w900, color: accent)),
        const TextSpan(text: 'untuk salip '),
        TextSpan(text: aboveName, style: const TextStyle(
            fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
      ],
    )),
    const SizedBox(height: 8),
    LayoutBuilder(builder: (_, box) => Stack(clipBehavior: Clip.none, children: [
      Container(height: 6, width: box.maxWidth,
          decoration: BoxDecoration(color: AppTheme.border,
              borderRadius: BorderRadius.circular(6))),
      AnimatedBuilder(animation: barAnim, builder: (_, __) =>
          Container(height: 6, width: box.maxWidth * progress * barAnim.value,
              decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_dk(accent, 0.06), accent]),
                  borderRadius: BorderRadius.circular(6)))),
      AnimatedBuilder(animation: barAnim, builder: (_, __) {
        final x = box.maxWidth * progress * barAnim.value;
        return Positioned(left: (x - 5).clamp(0.0, box.maxWidth - 10), top: -2,
            child: Container(width: 10, height: 10,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5))));
      }),
    ])),
    const SizedBox(height: 5),
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text('${_fmt(myScore)} pts',
          style: TextStyle(fontSize: 8.5, color: accent, fontWeight: FontWeight.w700)),
      Text('${_fmt(myScore + gap)} pts',
          style: const TextStyle(fontSize: 8.5, color: AppTheme.textHint)),
    ]),
  ]);
}

// ══════════════════════════════════════════════════════════════
// DELTA CHIP
// ══════════════════════════════════════════════════════════════

class _DeltaChip extends StatefulWidget {
  final int delta; const _DeltaChip({required this.delta});
  @override State<_DeltaChip> createState() => _DeltaChipState();
}
class _DeltaChipState extends State<_DeltaChip> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  @override void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
    _scale = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _ctrl.forward();
  }
  @override void didUpdateWidget(covariant _DeltaChip old) {
    super.didUpdateWidget(old);
    if (widget.delta != old.delta) _ctrl.forward(from: 0);
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (widget.delta == 0) return const SizedBox.shrink();
    final up  = widget.delta > 0;
    final col = up ? AppTheme.emerald : AppTheme.error;
    return ScaleTransition(
      scale: _scale,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: col.withValues(alpha: up ? 1.0 : 0.09),
          borderRadius: BorderRadius.circular(5),
          boxShadow: up ? [BoxShadow(color: _dk(col).withValues(alpha: 0.45),
              blurRadius: 0, offset: const Offset(0, 1))] : null,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
              size: 9, color: up ? Colors.white : col),
          const SizedBox(width: 1),
          Text('${widget.delta.abs()}', style: TextStyle(fontSize: 8.5,
              fontWeight: FontWeight.w900, color: up ? Colors.white : col)),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// EMPTY STATES
// ══════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('🏜️', style: TextStyle(fontSize: 40)),
      const SizedBox(height: 12),
      const Text('Masih sepi', style: TextStyle(
          fontSize: 14, color: AppTheme.textHint, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text('Jadilah yang pertama masuk podium!',
          style: TextStyle(fontSize: 11, color: AppTheme.textHint.withValues(alpha: 0.65))),
    ])),
  );
}

class _EmptyTier extends StatelessWidget {
  final _Level tier; const _EmptyTier({required this.tier});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(tier.emoji, style: const TextStyle(fontSize: 40)),
      const SizedBox(height: 12),
      Text('Belum ada pemain ${tier.title}', style: const TextStyle(
          fontSize: 13, color: AppTheme.textHint, fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text('Terus main untuk naik tier!',
          style: TextStyle(fontSize: 11, color: AppTheme.textHint.withValues(alpha: 0.65))),
    ])),
  );
}