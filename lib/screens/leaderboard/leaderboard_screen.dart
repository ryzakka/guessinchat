import '../../theme/arcade_motion.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/user_profile.dart';
import '../../app_theme.dart';
import '../../theme/arcade.dart';
import '../../theme/war_diary_theme.dart';
import '../shared/player_profile_sheet.dart';
import '../profile/edit_profile_screen.dart' show kFrames, ProfileFramedAvatar;
import 'package:guessinchat/widgets/game_art.dart';

// ══════════════════════════════════════════════════════════════
// ENUMS
// ══════════════════════════════════════════════════════════════

enum _Filter { score, accuracy, games, efficiency }

extension _FilterX on _Filter {
  String get label {
    switch (this) {
      case _Filter.score:
        return 'Skor';
      case _Filter.accuracy:
        return 'Akurasi';
      case _Filter.games:
        return 'Game';
      case _Filter.efficiency:
        return 'Efisiensi';
    }
  }

  String get asset {
    switch (this) {
      case _Filter.score:
        return UiIcons.poinPts;
      case _Filter.accuracy:
        return UiIcons.akurasi;
      case _Filter.games:
        return UiIcons.stik2;
      case _Filter.efficiency:
        return UiIcons.efisiensi;
    }
  }

  Color get accent {
    switch (this) {
      case _Filter.score:
        return AppTheme.primary;
      case _Filter.accuracy:
        return AppTheme.emerald;
      case _Filter.games:
        return AppTheme.slateIndigo;
      case _Filter.efficiency:
        return AppTheme.orange;
    }
  }

  String get unit {
    switch (this) {
      case _Filter.score:
        return 'pts';
      case _Filter.accuracy:
        return '%';
      case _Filter.games:
        return 'game';
      case _Filter.efficiency:
        return 'pts/g';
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
  _Level(0, '🌱', 'Rookie', AppTheme.textHint),
  _Level(5, '🎯', 'Kadet', AppTheme.textSecondary),
  _Level(15, '⚡', 'Rising Star', AppTheme.sky),
  _Level(30, '🔵', 'Skilled', Color(0xFF3B82F6)),
  _Level(50, '🟣', 'Expert', AppTheme.purple),
  _Level(75, '🌟', 'Ace', AppTheme.warningAmber),
  _Level(100, '🏅', 'Pro Player', AppTheme.orange),
  _Level(150, '💎', 'Elite', AppTheme.cyan),
  _Level(200, '👑', 'Quiz Master', AppTheme.error),
  _Level(300, '🔱', 'Grand Master', AppTheme.primaryDark),
  _Level(500, '🏆', 'Champion', AppTheme.warningAmber),
  _Level(1000, '🌌', 'Legendary', AppTheme.primary),
];

_Level _levelOf(int n) {
  var r = _kLevels.first;
  for (final l in _kLevels) {
    if (n >= l.min) r = l;
  }
  return r;
}

// ══════════════════════════════════════════════════════════════
// CONSTANTS
// ══════════════════════════════════════════════════════════════

// ══════════════════════════════════════════════════════════════
// HELPERS
// ══════════════════════════════════════════════════════════════

extension _PX on UserProfile {
  double get efficiency => totalGames > 0 ? totalScore / totalGames : 0.0;
  String get effStr {
    final e = efficiency;
    return e >= 1000
        ? '${(e / 1000).toStringAsFixed(1)}K'
        : e.toStringAsFixed(1);
  }
}

String _fmt(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}

Color _hex(String h) {
  try {
    return Color(int.parse(h.replaceFirst('#', '0xFF')));
  } catch (_) {
    return AppTheme.primary;
  }
}

// ══════════════════════════════════════════════════════════════
// LIST ITEM TYPES
// ══════════════════════════════════════════════════════════════

abstract class _Item {}

class _PItem extends _Item {
  final UserProfile p;
  final int rank;
  _PItem(this.p, this.rank);
}

class _GItem extends _Item {
  final int count, startRank;
  final bool above;
  _GItem(this.count, this.startRank, this.above);
}

// ══════════════════════════════════════════════════════════════
// MAIN SCREEN
// ══════════════════════════════════════════════════════════════

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});
  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with TickerProviderStateMixin {
  final _db = Supabase.instance.client;

  _Filter _filter = _Filter.score;
  List<UserProfile> _players = [];
  bool _loading = true;
  bool _refreshing = false;
  String? _loadError;
  bool _showAll = false;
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

  @override
  void initState() {
    super.initState();
    _myId = _db.auth.currentUser?.id;

    _tab = TabController(length: 2, vsync: this)
      ..addListener(() {
        if (_tab.indexIsChanging) return;
        setState(() {
          _tabIdx = _tab.index;
          _showAll = false;
        });
        if (_tabIdx == 1) _revealTier();
        _entryCtrl.forward(from: 0);
      });

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _load();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tab.dispose();
    _tierScroll.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _countdown = _kRefresh;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _countdown--);
      if (_countdown <= 0) {
        _countdown = _kRefresh;
        _load(silent: true);
      }
    });
  }

  Future<void> _load({bool silent = false}) async {
    if (!mounted) return;
    setState(() {
      _loadError = null;
      if (silent) {
        _refreshing = true;
      } else {
        _loading = true;
      }
    });
    try {
      final raw = await _db
          .from('profiles')
          .select()
          .order('total_score', ascending: false)
          .limit(200);
      final all = (raw as List)
          .map((e) => UserProfile.fromJson(e))
          .where((p) => p.displayName != 'Pemain Baru')
          .toList();
      final byScore = List<UserProfile>.from(all)
        ..sort((a, b) => b.totalScore.compareTo(a.totalScore));
      final newRanks = <String, int>{};
      for (int i = 0; i < byScore.length; i++) {
        newRanks[byScore[i].userId] = i + 1;
      }
      if (!mounted) return;
      setState(() {
        if (_prevRanks.isEmpty) _prevRanks = newRanks;
        _players = all;
        _loading = false;
        _refreshing = false;
        _countdown = _kRefresh;
      });
      _autoTier();
      _entryCtrl.forward(from: 0);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _refreshing = false;
          _loadError =
              'Peringkat belum bisa dimuat. Periksa koneksi lalu coba lagi.';
        });
      }
    }
  }

  List<UserProfile> _sorted([List<UserProfile>? src]) {
    final list = List<UserProfile>.from(src ?? _players);
    switch (_filter) {
      case _Filter.score:
        list.sort((a, b) => b.totalScore.compareTo(a.totalScore));
      case _Filter.accuracy:
        list.sort((a, b) => (b.accuracy ?? 0).compareTo(a.accuracy ?? 0));
      case _Filter.games:
        list.sort((a, b) => b.totalGames.compareTo(a.totalGames));
      case _Filter.efficiency:
        list.sort((a, b) => b.efficiency.compareTo(a.efficiency));
    }
    return list;
  }

  List<UserProfile> get _byScore =>
      List<UserProfile>.from(_players)
        ..sort((a, b) => b.totalScore.compareTo(a.totalScore));

  String _val(UserProfile p) {
    switch (_filter) {
      case _Filter.score:
        return _fmt(p.totalScore);
      case _Filter.accuracy:
        final a = p.accuracy;
        return a != null ? '${a.toStringAsFixed(1)}%' : '-';
      case _Filter.games:
        return '${p.totalGames}';
      case _Filter.efficiency:
        return p.effStr;
    }
  }

  void _autoTier() {
    try {
      final me = _players.firstWhere((p) => p.userId == _myId);
      final idx = _kLevels.indexOf(_levelOf(me.totalCorrect));
      if (idx >= 0 && idx != _selectedTierIdx) {
        setState(() => _selectedTierIdx = idx);
        _revealTier();
      }
    } catch (_) {}
  }

  void _revealTier() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_tierScroll.hasClients) return;
      final position = _tierScroll.position;
      final offset =
          (_selectedTierIdx * 100.0 + 46 - position.viewportDimension / 2)
              .clamp(0.0, position.maxScrollExtent);
      if (MediaQuery.disableAnimationsOf(context)) {
        _tierScroll.jumpTo(offset);
      } else {
        _tierScroll.animateTo(
          offset,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  List<UserProfile> _tierPlayers(int idx) {
    final t = _kLevels[idx];
    final n = idx + 1 < _kLevels.length ? _kLevels[idx + 1].min : null;
    return _players
        .where(
          (p) => p.totalCorrect >= t.min && (n == null || p.totalCorrect < n),
        )
        .toList();
  }

  String _tierRange(int idx) {
    final t = _kLevels[idx];
    final n = idx + 1 < _kLevels.length ? _kLevels[idx + 1].min : null;
    return n != null
        ? '${t.min}–${n - 1} jawaban benar'
        : '${t.min}+ jawaban benar';
  }

  Widget _s(int i, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final s = (i * 0.07).clamp(0.0, 0.60);
    final e = (s + 0.45).clamp(0.0, 1.0);
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: _entryCtrl,
        curve: Interval(s, e, curve: Curves.easeOut),
      ),
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
            .animate(
              CurvedAnimation(
                parent: _entryCtrl,
                curve: Interval(s, e, curve: Curves.easeOutCubic),
              ),
            ),
        child: child,
      ),
    );
  }

  void _openProfile(UserProfile p) {
    if (p.userId.isEmpty) return;
    showPlayerProfile(
      context: context,
      playerName: p.displayName,
      senderId: p.userId,
      fallbackColor: _hex(p.avatarColor),
      fallbackInitials: p.avatarEmoji,
    );
  }

  // ══════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: _loading
            ? _loader()
            : _loadError != null && _players.isEmpty
            ? _errorBody()
            : Column(
                children: [
                  if (_loadError != null)
                    MaterialBanner(
                      backgroundColor: WD.paperLight,
                      content: Text(_loadError!, style: WD.typed(size: 12)),
                      actions: [
                        TextButton(
                          onPressed: () => _load(silent: true),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  Expanded(child: _body()),
                ],
              ),
      ),
    );
  }

  Widget _errorBody() => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: PaperPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GameArt(
                GameAssets.logoWide,
                width: 120,
                height: 80,
                label: 'GuessInChat',
              ),
              const SizedBox(height: 8),
              const TextBanner(
                TextBanners.error,
                width: 120,
                label: 'Ya, error',
              ),
              const TextBanner(
                TextBanners.cobaLagiNanti,
                width: 200,
                label: 'Coba lagi nanti',
              ),
              const SizedBox(height: 8),
              Text('Peringkat belum bisa dimuat', style: WD.heading(size: 24)),
              const SizedBox(height: 12),
              Text(
                _loadError!,
                textAlign: TextAlign.center,
                style: WD.typed(size: 13),
              ),
              const SizedBox(height: 16),
              BrushButton(label: 'Coba lagi', onPressed: () => _load()),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _loader() => SafeArea(
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: WD.paperLight,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Memuat peringkat…',
            style: WD.hand(size: 26, color: WD.paperLight),
          ),
        ],
      ),
    ),
  );

  Widget _body() {
    final w = MediaQuery.sizeOf(context).width;
    final pad = w < 600 ? 14.0 : 28.0;
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, 18, pad, 0),
            child: Column(
              children: [
                _header(),
                if (_players.isNotEmpty &&
                    MediaQuery.sizeOf(context).height >= 560 &&
                    MediaQuery.textScalerOf(context).scale(16) < 23) ...[
                  _statStrip(),
                  const SizedBox(height: 14),
                ],
                FolderTabBar(
                  labels: const ['Global', 'Per level'],
                  icons: const [
                    Icons.public_rounded,
                    Icons.military_tech_rounded,
                  ],
                  selectedIndex: _tabIdx,
                  onSelected: (i) {
                    HapticFeedback.selectionClick();
                    _tab.animateTo(i);
                  },
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 9),
                    decoration: Arcade.stage(
                      top: const Color(0xee302768),
                      bottom: const Color(0xee130f38),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: TabBarView(
                        controller: _tab,
                        children: [_globalTab(), _tierTab()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────
  Widget _header() => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Peringkat',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Arcade.title(30),
              ),
              if (_players.isNotEmpty)
                Text(
                  '${_players.length} pemain terdaftar',
                  style: WD.typed(size: 11, color: WD.paperDark),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (MediaQuery.sizeOf(context).width >= 360 &&
            MediaQuery.sizeOf(context).height > 480)
          const Padding(
            padding: EdgeInsets.only(right: 10),
            child: Hovering(
              distance: 3,
              child: StarAura(child: FoxArt(FoxPose.cheering, size: 54)),
            ),
          ),
        _RefreshStamp(
          countdown: _countdown,
          refreshing: _refreshing,
          onTap: () {
            HapticFeedback.mediumImpact();
            _load();
            _startTimer();
          },
        ),
      ],
    ),
  );

  Widget _statStrip() {
    final bs = _byScore;
    final top = bs.isNotEmpty ? bs.first : null;
    final tot = _players.fold<int>(0, (s, p) => s + p.totalScore);
    final v = _players.where((p) => p.accuracy != null).toList();
    final avg = v.isNotEmpty
        ? v.map((p) => p.accuracy!).reduce((a, b) => a + b) / v.length
        : 0.0;

    return Row(
      children: [
        if (top != null) ...[
          Expanded(
            flex: 6,
            child: _MemoStat(label: 'Juara saat ini', value: top.displayName),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          flex: 4,
          child: _MemoStat(label: 'Total skor', value: _fmt(tot)),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: _MemoStat(
            label: 'Rata akurasi',
            value: '${avg.toStringAsFixed(1)}%',
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // GLOBAL TAB
  // ══════════════════════════════════════════════════════════════
  Widget _globalTab() {
    final sorted = _sorted();
    final byScr = _byScore;
    final top3 = sorted.take(3).toList();
    final rest = sorted.length > 3 ? sorted.sublist(3) : <UserProfile>[];
    final myIdx = sorted.indexWhere((p) => p.userId == _myId);
    final me = myIdx >= 0 ? sorted[myIdx] : null;
    final myRank = myIdx >= 0 ? myIdx + 1 : null;
    final above = myIdx > 0 ? sorted[myIdx - 1] : null;
    final myRestIdx = myIdx >= 3 ? myIdx - 3 : -1;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        if (top3.isNotEmpty)
          SliverToBoxAdapter(
            child: _s(
              0,
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: _Podium(
                  top3: top3,
                  myId: _myId,
                  unit: _filter.unit,
                  filterVal: _val,
                  onTap: _openProfile,
                ),
              ),
            ),
          ),
        if (me != null && myRank != null && myRank > 3)
          SliverToBoxAdapter(
            child: _s(
              1,
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: _MyRankCard(
                  player: me,
                  rank: myRank,
                  filter: _filter,
                  filterVal: _val(me),
                  above: above,
                  byScore: byScr,
                ),
              ),
            ),
          ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _FilterDelegate(
            selected: _filter,
            onSelect: (f) {
              setState(() => _filter = f);
              _entryCtrl.forward(from: 0);
            },
          ),
        ),
        if (rest.isNotEmpty)
          SliverToBoxAdapter(
            child: _s(
              2,
              _SectionRow(
                count: rest.length,
                myRank: myRank,
                showAll: _showAll,
                accent: _filter.accent,
                onToggle: () {
                  HapticFeedback.mediumImpact();
                  setState(() => _showAll = !_showAll);
                  _entryCtrl.forward(from: 0);
                },
              ),
            ),
          ),
        if (rest.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              MediaQuery.of(context).padding.bottom + 32,
            ),
            sliver: _showAll || myRestIdx < 0
                ? _fullList(rest, byScr, startRank: 4)
                : _ctxList(rest, myRestIdx, byScr, startRankBase: 4),
          ),
        if (rest.isEmpty) SliverToBoxAdapter(child: _EmptyState()),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // TIER TAB
  // ══════════════════════════════════════════════════════════════
  Widget _tierTab() {
    final tier = _kLevels[_selectedTierIdx];
    final tierAll = _tierPlayers(_selectedTierIdx);
    final tierSorted = _sorted(tierAll);
    final myIdx = tierSorted.indexWhere((p) => p.userId == _myId);
    final me = myIdx >= 0 ? tierSorted[myIdx] : null;
    final myTierRank = myIdx >= 0 ? myIdx + 1 : null;
    final above = myIdx > 0 ? tierSorted[myIdx - 1] : null;
    final byScr = List<UserProfile>.from(tierAll)
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));

    UserProfile? meG;
    try {
      meG = _players.firstWhere((p) => p.userId == _myId);
    } catch (_) {}
    final myLevel = meG != null ? _levelOf(meG.totalCorrect) : null;
    final isMyTier = myLevel != null && _kLevels[_selectedTierIdx] == myLevel;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: _s(
            0,
            _TierPicker(
              levels: _kLevels,
              selectedIdx: _selectedTierIdx,
              myLevel: myLevel,
              counts: List.generate(
                _kLevels.length,
                (i) => _tierPlayers(i).length,
              ),
              scrollCtrl: _tierScroll,
              onSelect: (i) {
                HapticFeedback.lightImpact();
                setState(() {
                  _selectedTierIdx = i;
                  _showAll = false;
                });
                _entryCtrl.forward(from: 0);
              },
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: _s(
            1,
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: _TierInfoCard(
                tier: tier,
                range: _tierRange(_selectedTierIdx),
                count: tierSorted.length,
                isMyTier: isMyTier,
                nextTier: _selectedTierIdx + 1 < _kLevels.length
                    ? _kLevels[_selectedTierIdx + 1]
                    : null,
              ),
            ),
          ),
        ),
        if (me != null && myTierRank != null)
          SliverToBoxAdapter(
            child: _s(
              2,
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _MyRankCard(
                  player: me,
                  rank: myTierRank,
                  filter: _filter,
                  filterVal: _val(me),
                  above: above,
                  byScore: byScr,
                  tierLabel: '${tier.emoji} ${tier.title}',
                ),
              ),
            ),
          ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _FilterDelegate(
            selected: _filter,
            onSelect: (f) {
              setState(() => _filter = f);
              _entryCtrl.forward(from: 0);
            },
          ),
        ),
        if (tierSorted.isNotEmpty)
          SliverToBoxAdapter(
            child: _s(
              3,
              _SectionRow(
                count: tierSorted.length,
                myRank: myTierRank,
                showAll: _showAll,
                accent: _filter.accent,
                onToggle: () {
                  HapticFeedback.mediumImpact();
                  setState(() => _showAll = !_showAll);
                  _entryCtrl.forward(from: 0);
                },
              ),
            ),
          ),
        if (tierSorted.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              MediaQuery.of(context).padding.bottom + 32,
            ),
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
  SliverList _fullList(
    List<UserProfile> list,
    List<UserProfile> byScr, {
    required int startRank,
  }) {
    return SliverList(
      delegate: SliverChildBuilderDelegate((_, i) {
        final p = list[i];
        final rank = startRank + i;
        final sRank = byScr.indexWhere((x) => x.userId == p.userId) + 1;
        final delta = _prevRanks[p.userId] != null
            ? (_prevRanks[p.userId]! - sRank)
            : 0;
        return _s(
          4 + (i % 6),
          _RankRow(
            player: p,
            rank: rank,
            filter: _filter,
            isMe: p.userId == _myId,
            delta: delta,
            val: _val(p),
            onTap: () => _openProfile(p),
          ),
        );
      }, childCount: list.length),
    );
  }

  SliverList _ctxList(
    List<UserProfile> list,
    int myIdx,
    List<UserProfile> byScr, {
    required int startRankBase,
  }) {
    const r = 3;
    final start = (myIdx - r).clamp(0, list.length - 1);
    final end = (myIdx + r).clamp(0, list.length - 1);
    final slice = list.sublist(start, end + 1);
    final gapA = start;
    final gapB = list.length - 1 - end;

    final items = <_Item>[];
    if (gapA > 0) items.add(_GItem(gapA, startRankBase, true));
    for (int i = 0; i < slice.length; i++) {
      items.add(_PItem(slice[i], startRankBase + start + i));
    }
    if (gapB > 0) items.add(_GItem(gapB, startRankBase + end + 1, false));

    return SliverList(
      delegate: SliverChildBuilderDelegate((_, i) {
        final item = items[i];
        if (item is _GItem) {
          return _s(
            4 + i,
            _GapRow(
              count: item.count,
              startRank: item.startRank,
              above: item.above,
              accent: _filter.accent,
              onExpand: () {
                HapticFeedback.mediumImpact();
                setState(() => _showAll = true);
                _entryCtrl.forward(from: 0);
              },
            ),
          );
        }
        final pi = item as _PItem;
        final sRank = byScr.indexWhere((x) => x.userId == pi.p.userId) + 1;
        final delta = _prevRanks[pi.p.userId] != null
            ? (_prevRanks[pi.p.userId]! - sRank)
            : 0;
        return _s(
          4 + i,
          _RankRow(
            player: pi.p,
            rank: pi.rank,
            filter: _filter,
            isMe: pi.p.userId == _myId,
            delta: delta,
            val: _val(pi.p),
            onTap: () => _openProfile(pi.p),
          ),
        );
      }, childCount: items.length),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// AVATAR (dengan bingkai pilihan pemain)
// ══════════════════════════════════════════════════════════════

Widget _avatar(UserProfile p, double size) {
  final frame = kFrames.firstWhere(
    (f) => f.id == p.avatarFrame,
    orElse: () => kFrames[0],
  );
  return ProfileFramedAvatar(
    emoji: p.avatarEmoji,
    color: _hex(p.avatarColor),
    frame: frame,
    size: size,
  );
}

const _activeIndigo = Color(0xff5740be);

// ══════════════════════════════════════════════════════════════
// FILTER PERINGKAT
// ══════════════════════════════════════════════════════════════

class _FilterDelegate extends SliverPersistentHeaderDelegate {
  final _Filter selected;
  final ValueChanged<_Filter> onSelect;
  const _FilterDelegate({required this.selected, required this.onSelect});
  @override
  double get minExtent => 58;
  @override
  double get maxExtent => 58;
  @override
  bool shouldRebuild(_FilterDelegate o) => o.selected != selected;

  @override
  Widget build(BuildContext ctx, double shrinkOffset, bool overlaps) {
    return Container(
      color: Arcade.deep,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      child: Row(
        children: _Filter.values.map((f) {
          final on = f == selected;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Semantics(
                button: true,
                selected: on,
                label: f.label,
                child: Material(
                  color: on ? _activeIndigo : Arcade.plum,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                    side: BorderSide(
                      color: on ? Arcade.mint : Arcade.edge,
                      width: on ? 2 : 1.2,
                    ),
                  ),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onSelect(f);
                    },
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (MediaQuery.sizeOf(ctx).width > 460) ...[
                            UiIcon(f.asset, size: 18),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              f.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: WD.heading(
                                size: 15,
                                color: on ? Colors.white : Arcade.ice,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// HEADER PIECES
// ══════════════════════════════════════════════════════════════

class _RefreshStamp extends StatelessWidget {
  final int countdown;
  final bool refreshing;
  final VoidCallback onTap;
  const _RefreshStamp({
    required this.countdown,
    required this.refreshing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Segarkan peringkat',
    child: Material(
      color: Arcade.plum,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: Arcade.edge, width: 1.2),
      ),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                refreshing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Arcade.gold,
                        ),
                      )
                    : const AppIcon(
                        Icons.refresh_rounded,
                        size: 20,
                        color: Arcade.gold,
                      ),
                const SizedBox(width: 8),
                Text(
                  '${countdown}s',
                  style: WD.typed(size: 13, color: Arcade.ice),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _MemoStat extends StatelessWidget {
  final String label, value;
  const _MemoStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
    decoration: Arcade.stage(radius: 16, depth: 3),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: WD.typed(size: 9.5, color: Arcade.ice),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Arcade.title(19, Arcade.gold),
        ),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// PODIUM (2 · 1 · 3)
// ══════════════════════════════════════════════════════════════

class _Podium extends StatelessWidget {
  final List<UserProfile> top3;
  final String? myId;
  final String unit;
  final String Function(UserProfile) filterVal;
  final void Function(UserProfile) onTap;
  const _Podium({
    required this.top3,
    required this.myId,
    required this.unit,
    required this.filterVal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final order = [1, 0, 2].where((i) => i < top3.length).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 9),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final i in order)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _PodiumCard(
                    player: top3[i],
                    rank: i + 1,
                    isMe: top3[i].userId == myId,
                    val: filterVal(top3[i]),
                    unit: unit,
                    onTap: onTap,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PodiumCard extends StatelessWidget {
  final UserProfile player;
  final int rank;
  final bool isMe;
  final String val, unit;
  final void Function(UserProfile) onTap;
  const _PodiumCard({
    required this.player,
    required this.rank,
    required this.isMe,
    required this.val,
    required this.unit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final first = rank == 1;
    final level = _levelOf(player.totalCorrect);
    final shade = switch (rank) {
      1 => Arcade.gold,
      2 => const Color(0xff94e6ff),
      _ => const Color(0xffffa98e),
    };
    final base = switch (rank) {
      1 => const Color(0xffffa42c),
      2 => const Color(0xff699df4),
      _ => const Color(0xffeb7090),
    };
    final compact = MediaQuery.sizeOf(context).width < 365;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final size = first ? (compact ? 46.0 : 56.0) : (compact ? 36.0 : 44.0);
    return ArcadePress(
      child: Semantics(
        button: true,
        label: 'Peringkat $rank',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onTap(player),
            borderRadius: BorderRadius.circular(17),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (first)
                  const Hovering(distance: 2, child: EmojiArt('👑', size: 33)),
                StarAura(
                  tint: shade,
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Arcade.deep,
                        border: Border.all(color: shade, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: shade.withValues(alpha: .4),
                            blurRadius: 15,
                          ),
                        ],
                      ),
                      child: _avatar(player, size),
                    ),
                  ),
                ),
                Text(
                  player.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Arcade.title(
                    first ? 19 : 16,
                    isMe ? Arcade.mint : Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    RankArt(level.title, size: 15),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        isMe ? 'Kamu' : level.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WD.typed(size: 11, color: Arcade.ice),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                TweenAnimationBuilder<double>(
                  key: ValueKey((player.userId, rank)),
                  tween: Tween(begin: reduced ? 1 : 0, end: 1),
                  duration: Duration(milliseconds: reduced ? 0 : 560),
                  curve: Curves.easeOutBack,
                  builder: (_, v, child) => Transform.scale(
                    alignment: Alignment.bottomCenter,
                    scaleY: v,
                    child: child,
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      4,
                      7,
                      4,
                      rank == 1
                          ? 28
                          : rank == 2
                          ? 17
                          : 9,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [shade, base],
                      ),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(18),
                        bottom: Radius.circular(7),
                      ),
                      border: Border.all(color: Colors.white54, width: 1.3),
                      boxShadow: [
                        BoxShadow(
                          color: base.withValues(alpha: .26),
                          offset: const Offset(0, 5),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Arcade.deep,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text('#$rank', style: Arcade.title(13, shade)),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            val,
                            style: Arcade.title(first ? 30 : 25, Arcade.ink),
                          ),
                        ),
                        Text(unit, style: Arcade.title(11, Arcade.ink)),
                      ],
                    ),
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

class _MyRankCard extends StatelessWidget {
  final UserProfile player;
  final int rank;
  final _Filter filter;
  final String filterVal;
  final UserProfile? above;
  final List<UserProfile> byScore;
  final String? tierLabel;
  const _MyRankCard({
    required this.player,
    required this.rank,
    required this.filter,
    required this.filterVal,
    required this.above,
    required this.byScore,
    this.tierLabel,
  });

  @override
  Widget build(BuildContext context) {
    final lv = _levelOf(player.totalCorrect);
    final idx = byScore.indexWhere((p) => p.userId == player.userId);
    int? gap;
    double prog = 1.0;
    if (idx > 0) {
      final prev = byScore[idx - 1];
      gap = prev.totalScore - player.totalScore;
      prog = prev.totalScore > 0
          ? (player.totalScore / prev.totalScore).clamp(0.0, 1.0)
          : 0.0;
    }
    final showGap = gap != null && above != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: Arcade.plum,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Arcade.gold, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('POSISIMU', style: WD.typed(size: 10.5, color: Arcade.gold)),
              if (tierLabel != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: EmojiText(
                    '· $tierLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WD.typed(size: 10.5, color: Arcade.ice),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('#$rank', style: Arcade.title(34, Arcade.mint)),
              const SizedBox(width: 10),
              _avatar(player, 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Arcade.title(20),
                    ),
                    Row(
                      children: [
                        RankArt(lv.title, size: 20),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            lv.title,
                            overflow: TextOverflow.ellipsis,
                            style: WD.typed(size: 10.5, color: Arcade.ice),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(filterVal, style: Arcade.title(26, Arcade.gold)),
                  Text(
                    filter.unit,
                    style: WD.typed(size: 10, color: Arcade.ice),
                  ),
                ],
              ),
            ],
          ),
          if (showGap) ...[
            const SizedBox(height: 8),
            const DottedDivider(),
            const SizedBox(height: 8),
            _GapBar(gap: gap, aboveName: above!.displayName, progress: prog),
          ] else if (idx == 0) ...[
            const SizedBox(height: 8),
            const DottedDivider(),
            const SizedBox(height: 6),
            Text(
              'Anda memimpin daftar ini. Pertahankan!',
              style: WD.hand(size: 20, color: Arcade.mint),
            ),
          ],
        ],
      ),
    );
  }
}

class _GapBar extends StatelessWidget {
  final int gap;
  final String aboveName;
  final double progress;
  const _GapBar({
    required this.gap,
    required this.aboveName,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text.rich(
        TextSpan(
          style: WD.typed(size: 12, color: Arcade.ice),
          children: [
            const TextSpan(text: 'Butuh '),
            TextSpan(
              text: '+${_fmt(gap)} pts ',
              style: WD
                  .typed(size: 12, color: Arcade.coral)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
            const TextSpan(text: 'untuk menyalip '),
            TextSpan(
              text: aboveName,
              style: WD
                  .typed(size: 12, color: Arcade.ice)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Container(
        height: 12,
        decoration: BoxDecoration(
          color: Arcade.deep,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: Arcade.edge, width: 1.2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(1),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: v.clamp(0.0, 1.0),
                heightFactor: 1,
                child: ColoredBox(color: Arcade.mint),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

// ══════════════════════════════════════════════════════════════
// BARIS PERINGKAT — satu baris buku catatan
// ══════════════════════════════════════════════════════════════

class _RankRow extends StatelessWidget {
  final UserProfile player;
  final int rank;
  final _Filter filter;
  final bool isMe;
  final int delta;
  final String val;
  final VoidCallback onTap;
  const _RankRow({
    required this.player,
    required this.rank,
    required this.filter,
    required this.isMe,
    required this.delta,
    required this.val,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lv = _levelOf(player.totalCorrect);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: isMe ? _activeIndigo : Arcade.plum,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(
            color: isMe ? Arcade.mint : Arcade.edge,
            width: isMe ? 2 : 1.1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 38,
                    child: rank <= 3
                        ? Text('$rank', style: Arcade.title(22, Arcade.gold))
                        : Text('$rank', style: Arcade.title(20, Arcade.lilac)),
                  ),
                  Container(
                    width: 1,
                    height: 34,
                    color: Arcade.edge.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 10),
                  _avatar(player, 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                player.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Arcade.title(17),
                              ),
                            ),
                            if (isMe) ...[
                              const SizedBox(width: 6),
                              Text(
                                'Kamu',
                                style: WD.hand(size: 16, color: Arcade.gold),
                              ),
                            ],
                          ],
                        ),
                        Row(
                          children: [
                            RankArt(lv.title, size: 16),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                lv.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: WD.typed(size: 10, color: Arcade.ice),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _DeltaMark(delta: delta),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(val, style: Arcade.title(22, Arcade.gold)),
                      Text(
                        filter.unit,
                        style: WD.typed(size: 9.5, color: Arcade.ice),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Perubahan peringkat: ▲ naik / ▼ turun, ditulis seperti catatan.
class _DeltaMark extends StatelessWidget {
  final int delta;
  const _DeltaMark({required this.delta});

  @override
  Widget build(BuildContext context) {
    if (delta == 0) return const SizedBox.shrink();
    final up = delta > 0;
    return Text(
      '${up ? '▲' : '▼'}${delta.abs()}',
      style: WD.heading(
        size: 14,
        color: up ? Arcade.mint : Arcade.coral,
        weight: FontWeight.w800,
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// BARIS BAGIAN & CELAH
// ══════════════════════════════════════════════════════════════

class _SectionRow extends StatelessWidget {
  final int count;
  final int? myRank;
  final bool showAll;
  final Color accent;
  final VoidCallback onToggle;
  const _SectionRow({
    required this.count,
    required this.myRank,
    required this.showAll,
    required this.accent,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            showAll
                ? 'Semua $count pemain'
                : (myRank != null
                      ? 'Sekitar posisimu · $count pemain'
                      : '$count pemain'),
            style: WD.typed(size: 11.5, color: Arcade.ice),
          ),
        ),
        if (count > 7)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                showAll ? 'Ringkas ▴' : 'Lihat semua ▾',
                style: WD.heading(size: 15, color: Arcade.gold),
              ),
            ),
          ),
      ],
    ),
  );
}

class _GapRow extends StatelessWidget {
  final int count, startRank;
  final bool above;
  final Color accent;
  final VoidCallback onExpand;
  const _GapRow({
    required this.count,
    required this.startRank,
    required this.above,
    required this.accent,
    required this.onExpand,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onExpand,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          const DottedDivider(),
          const SizedBox(height: 4),
          Text(
            '${above ? '▴' : '▾'} $count pemain lainnya '
            '(#$startRank–#${startRank + count - 1})',
            style: WD.hand(size: 19, color: Arcade.ice),
          ),
          const SizedBox(height: 4),
          const DottedDivider(),
        ],
      ),
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// TIER
// ══════════════════════════════════════════════════════════════

class _TierPicker extends StatelessWidget {
  final List<_Level> levels;
  final int selectedIdx;
  final _Level? myLevel;
  final List<int> counts;
  final ScrollController scrollCtrl;
  final ValueChanged<int> onSelect;
  const _TierPicker({
    required this.levels,
    required this.selectedIdx,
    required this.myLevel,
    required this.counts,
    required this.scrollCtrl,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 84,
    child: ListView.separated(
      controller: scrollCtrl,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      itemCount: levels.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) {
        final lv = levels[i];
        final on = i == selectedIdx;
        final mine = identical(lv, myLevel);
        return SizedBox(
          width: 92,
          child: Material(
            color: on ? _activeIndigo : Arcade.plum,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
              side: BorderSide(
                color: on ? Arcade.mint : Arcade.edge,
                width: on ? 2 : 1.2,
              ),
            ),
            child: InkWell(
              onTap: () => onSelect(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RankArt(lv.title, size: 26),
                        if (mine)
                          const EmojiText(' ★', style: TextStyle(fontSize: 14)),
                      ],
                    ),
                    Text(
                      lv.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WD.heading(
                        size: 14,
                        color: on ? Arcade.gold : Colors.white,
                      ),
                    ),
                    Text(
                      '${counts[i]} pemain',
                      style: WD.typed(size: 9.5, color: Arcade.ice),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _TierInfoCard extends StatelessWidget {
  final _Level tier;
  final String range;
  final int count;
  final bool isMyTier;
  final _Level? nextTier;
  const _TierInfoCard({
    required this.tier,
    required this.range,
    required this.count,
    required this.isMyTier,
    this.nextTier,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
    decoration: BoxDecoration(
      color: Arcade.plum,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: Arcade.edge, width: 1.2),
    ),
    child: Row(
      children: [
        RankArt(tier.title, size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tier.title, style: Arcade.title(24)),
              Text(range, style: WD.typed(size: 11.5, color: Arcade.ice)),
              if (nextTier != null)
                EmojiText(
                  'Berikutnya: ${nextTier!.emoji} ${nextTier!.title} '
                  '(${nextTier!.min}+ benar)',
                  style: WD.typed(size: 10.5, color: Arcade.ice),
                ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('$count', style: Arcade.title(30, Arcade.gold)),
            Text('pemain', style: WD.typed(size: 10, color: Arcade.ice)),
            if (isMyTier)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'Levelmu',
                  style: WD.hand(size: 17, color: Arcade.mint),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// KOSONG
// ══════════════════════════════════════════════════════════════

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🏜️', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 10),
          Text('Masih sepi', style: Arcade.title(26, Arcade.gold)),
          Text(
            'Jadilah yang pertama masuk daftar!',
            style: WD.typed(size: 12, color: Arcade.ice),
          ),
        ],
      ),
    ),
  );
}

class _EmptyTier extends StatelessWidget {
  final _Level tier;
  const _EmptyTier({required this.tier});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RankArt(tier.title, size: 64),
          const SizedBox(height: 10),
          Text('Belum ada pemain ${tier.title}', style: Arcade.title(25)),
          Text(
            'Terus main untuk naik tier!',
            style: WD.typed(size: 12, color: Arcade.ice),
          ),
        ],
      ),
    ),
  );
}
