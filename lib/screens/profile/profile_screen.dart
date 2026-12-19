import '../../theme/arcade.dart';
import '../../theme/arcade_motion.dart';
import 'arena_history.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/user_profile.dart';
import 'edit_profile_screen.dart';
import '../../widgets/score_chart_widget.dart';
import '../../widgets/auto_badge_system.dart';
import '../../widgets/game_art.dart';
import '../../widgets/galaxy_crew.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';

const double _kDesktopBreakpoint = 960.0;

// ═══════════════════════════════════════════════════════════════
class ProfileScreen extends StatefulWidget {
  final void Function(UserProfile profile)? onProfileSaved;
  const ProfileScreen({super.key, this.onProfileSaved});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin {
  final supabase = Supabase.instance.client;

  UserProfile? _profile;
  bool _isLoading = true;
  RealtimeChannel? _realtimeChannel;

  late final AnimationController _entryAnim;
  late final AnimationController _barAnim;
  late final Animation<double> _barValue;
  Timer? _entryTimer;
  Timer? _barTimer;

  @override
  void initState() {
    super.initState();
    _entryAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _barAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _barValue = CurvedAnimation(parent: _barAnim, curve: Curves.easeOutCubic);

    _loadProfile();
    _subscribeRealtime();
  }

  void _subscribeRealtime() {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;
    _realtimeChannel = supabase
        .channel('profile_realtime_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'scores',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (_) => _loadProfile(isRefresh: true),
        )
        .subscribe();
  }

  @override
  void dispose() {
    _entryTimer?.cancel();
    _barTimer?.cancel();
    _realtimeChannel?.unsubscribe();
    _entryAnim.dispose();
    _barAnim.dispose();
    super.dispose();
  }

  Animation<double> _fade(int i) {
    final s = (i * 0.12).clamp(0.0, 0.7);
    return CurvedAnimation(
      parent: _entryAnim,
      curve: Interval(s, (s + 0.5).clamp(0.0, 1.0), curve: Curves.easeOut),
    );
  }

  Animation<Offset> _slide(int i) {
    final s = (i * 0.12).clamp(0.0, 0.7);
    return Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entryAnim,
        curve: Interval(
          s,
          (s + 0.5).clamp(0.0, 1.0),
          curve: Curves.easeOutCubic,
        ),
      ),
    );
  }

  Widget _stagger(int i, Widget child) => FadeTransition(
    opacity: _fade(i),
    child: SlideTransition(position: _slide(i), child: child),
  );

  Future<void> _loadProfile({bool isRefresh = false}) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      if (mounted) {
        setState(() => _isLoading = false);
        _entryAnim.forward();
      }
      return;
    }
    try {
      final data = await supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (mounted) {
        final base = data != null
            ? UserProfile.fromJson(data)
            : UserProfile.defaults(userId);
        final int totalScore = data?['total_score'] as int? ?? 0;
        setState(() {
          _profile = base.withScore(totalScore);
          _isLoading = false;
        });
        if (!isRefresh) {
          _entryTimer?.cancel();
          _entryTimer = Timer(const Duration(milliseconds: 200), () {
            if (mounted) _entryAnim.forward();
          });
        }
        _barTimer?.cancel();
        _barTimer = Timer(const Duration(milliseconds: 150), () {
          if (mounted) _barAnim.forward(from: 0);
        });
      }
    } catch (e) {
      debugPrint('Gagal load profil: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _entryAnim.forward();
      }
    }
  }

  void _openEditProfile() async {
    if (_profile == null) return;
    final updated = await Navigator.push<UserProfile>(
      context,
      PageRouteBuilder(
        pageBuilder: (ctx, a, sec) => EditProfileScreen(profile: _profile!),
        transitionsBuilder: (ctx, anim, sec, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 320),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _profile = updated);
      _barAnim.forward(from: 0);
      widget.onProfileSaved?.call(updated);
    }
  }

  void _showLevelSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LevelSheet(
        profile: _profile,
        kLevels: _kLevels,
        kScoreLevels: _kScoreLevels,
        getLevelFn: _getLevel,
        getScoreLevelFn: _getScoreLevel,
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // BUILD UTAMA
  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Arcade.night,
        body: Sky(
          child: SafeArea(child: _isLoading ? _buildLoader() : _buildBody()),
        ),
      ),
    );
  }

  Widget _buildLoader() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const FoxArt(FoxPose.thinking, size: 80),
        const SizedBox(height: 12),
        const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: WD.paperLight,
          ),
        ),
        const SizedBox(height: 14),
        Text('Memuat profil…', style: WD.hand(size: 26, color: WD.paperLight)),
      ],
    ),
  );

  Widget _buildBody() {
    final p = _profile;
    final avatarColor = profileColor(p?.avatarColor ?? '');
    final frame = profileFrame(p?.avatarFrame ?? 'none');
    final level = _getLevel(p?.totalCorrect ?? 0);
    final scoreLevel = _getScoreLevel(p?.totalScore ?? 0);
    final bd = (p?.badgeId != null && p!.badgeId != 'none')
        ? kBadges.firstWhere((b) => b.id == p.badgeId, orElse: () => kBadges[0])
        : null;

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= _kDesktopBreakpoint;
        final pad = box.maxWidth < 600 ? 14.0 : 32.0;

        final identity = _stagger(
          0,
          _buildIdentityCard(
            p,
            avatarColor,
            frame,
            level,
            scoreLevel,
            bd,
            compact: !wide,
          ),
        );
        final ledger = _stagger(1, _buildLedgerCard(p));
        final ranks = _stagger(2, _buildRankCard(p, level, scoreLevel));
        final note = p == null ? null : _stagger(3, _buildNoteCard(p));
        final chart = p == null
            ? null
            : _stagger(
                4,
                ScoreChartWidget(userId: p.userId, accentColor: Arcade.mint),
              );
        final lower = <Widget>[
          if (p != null)
            BrushButton(
              label: 'Riwayat & lencana',
              icon: Icons.history_rounded,
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                backgroundColor: Arcade.plum,
                builder: (_) => ArenaHistory(userId: p.userId),
              ),
            ),
          if (p != null)
            _stagger(5, PlayMedalCollection(totalGames: p.totalGames)),
          if (p != null)
            _stagger(
              6,
              BadgeShowcaseCard(profile: p, accentColor: Arcade.mint),
            ),
        ];

        const gap = SizedBox(height: 20);
        final Widget content = wide
            ? Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(
                          children: [
                            identity,
                            gap,
                            ledger,
                            if (note != null) ...[gap, note],
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 6,
                        child: Column(
                          children: [
                            ranks,
                            if (chart != null) ...[gap, chart],
                          ],
                        ),
                      ),
                    ],
                  ),
                  for (final w in lower) ...[gap, w],
                ],
              )
            : Column(
                children: [
                  identity,
                  gap,
                  ranks,
                  gap,
                  ledger,
                  if (note != null) ...[gap, note],
                  if (chart != null) ...[gap, chart],
                  for (final w in lower) ...[gap, w],
                ],
              );

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(pad, 12, pad, 32),
              child: Column(
                children: [
                  _buildTopBar(),
                  const SizedBox(height: 16),
                  content,
                  const SizedBox(height: 28),
                  BrushButton(
                    label: 'Edit profil',
                    icon: Icons.edit_rounded,
                    onPressed: _openEditProfile,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Bilah atas: kembali + ubah ───────────────────────────────
  Widget _buildTopBar() => Row(
    children: [
      if (MediaQuery.sizeOf(context).width <
          MediaQuery.textScalerOf(context).scale(350))
        IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.maybePop(context),
        )
      else
        _ProfileAction(
          icon: Icons.arrow_back_rounded,
          label: 'Kembali',
          onTap: () => Navigator.maybePop(context),
        ),
      const Spacer(),
      IconButton(
        tooltip: 'Muat ulang profil',
        icon: const Icon(Icons.refresh_rounded, color: Arcade.gold),
        onPressed: () => _loadProfile(isRefresh: true),
      ),
      if (_profile != null)
        _ProfileAction(
          icon: Icons.edit_rounded,
          label: 'Ubah profil',
          onTap: _openEditProfile,
        ),
    ],
  );

  // ══════════════════════════════════════════════════════════════
  // Kartu identitas pemain
  // ══════════════════════════════════════════════════════════════
  Widget _buildIdentityCard(
    UserProfile? p,
    Color avatarColor,
    ProfileFrameStyle frame,
    Map<String, dynamic> level,
    Map<String, dynamic> scoreLevel,
    dynamic bd, {
    required bool compact,
  }) {
    final rawId = (p?.userId ?? '').replaceAll('-', '');
    final code = rawId.length >= 4
        ? rawId.substring(0, 4).toUpperCase()
        : '----';
    final name = p?.displayName ?? 'Pemain Baru';
    final tagline = p?.tagline ?? '';

    final crew = Crew.find(p?.avatarEmoji ?? '');
    final photo = Hovering(
      child: StarAura(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Arcade.deep,
              border: Border.all(color: Arcade.gold, width: 3),
            ),
            child: ProfileFramedAvatar(
              mood: CrewMood.idle,
              emoji: p?.avatarEmoji ?? '🌟',
              color: avatarColor,
              frame: frame,
              size: 104,
            ),
          ),
        ),
      ),
    );

    final stamps = Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: compact ? WrapAlignment.center : WrapAlignment.start,
      children: [
        if (bd != null && bd.id != 'none')
          _Stamp(label: bd.label, color: Arcade.coral, angle: -0.05),
        GestureDetector(
          onTap: _showLevelSheet,
          child: _Stamp(
            label: level['title'] as String,
            showRank: true,
            color: Arcade.gold,
            angle: 0.03,
          ),
        ),
        GestureDetector(
          onTap: _showLevelSheet,
          child: _Stamp(
            label: scoreLevel['title'] as String,
            showRank: true,
            color: Arcade.mint,
            angle: -0.02,
          ),
        ),
      ],
    );

    final info = Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          crew == null
              ? 'NAMA PEMAIN'
              : '${crew.name} · ${crew.role}'.toUpperCase(),
          style: Arcade.title(12, Arcade.mint).copyWith(letterSpacing: 1.2),
        ),
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: Arcade.title(34),
        ),
        if (tagline.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            '“$tagline”',
            textAlign: compact ? TextAlign.center : TextAlign.start,
            style: WD.typed(size: 13, color: Arcade.ice),
          ),
        ],
        const SizedBox(height: 14),
        stamps,
      ],
    );

    return Container(
      decoration: Arcade.stage(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text('Profil pemain', style: Arcade.title(22))),
              Text('ID $code', style: WD.typed(size: 13, color: Arcade.ice)),
            ],
          ),
          const SizedBox(height: 18),
          if (compact) ...[
            photo,
            const SizedBox(height: 18),
            info,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                photo,
                const SizedBox(width: 24),
                Expanded(child: info),
              ],
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // BUKU CATATAN — statistik dalam kolom formulir
  // ══════════════════════════════════════════════════════════════
  Widget _buildLedgerCard(UserProfile? p) {
    final acc = p?.accuracy;
    final rows = <(String, String, String)>[
      ('Ruang dimasuki', '${p?.totalGames ?? 0}', UiIcons.ruanganSaya),
      ('Soal dijawab', '${p?.totalAnswered ?? 0}', UiIcons.soal),
      ('Jawaban benar', '${p?.totalCorrect ?? 0}', UiIcons.benar),
      ('Total skor', '${p?.totalScore ?? 0}', UiIcons.totalPoin),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: Arcade.stage(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Statistik permainan', style: Arcade.title(21)),
          const SizedBox(height: 10),
          for (final r in rows) ...[
            _LedgerRow(label: r.$1, value: r.$2, iconAsset: r.$3),
            const DottedDivider(),
          ],
          _LedgerRow(
            label: 'Akurasi',
            value: acc == null ? '—' : '${acc.toStringAsFixed(0)}%',
            iconAsset: UiIcons.akurasi,
          ),
          const SizedBox(height: 8),
          _InkBar(
            progress: _barValue,
            value: ((acc ?? 0) / 100).clamp(0.0, 1.0),
            color: (acc ?? 0) >= 50 ? Arcade.mint : Arcade.coral,
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // PANGKAT — dua jalur kemajuan
  // ══════════════════════════════════════════════════════════════
  Widget _buildRankCard(
    UserProfile? p,
    Map<String, dynamic> level,
    Map<String, dynamic> scoreLevel,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _showLevelSheet,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: Arcade.stage(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Level pemain', style: Arcade.title(21)),
            const SizedBox(height: 14),
            _rankRow('Kecerdasan', level, p?.totalCorrect ?? 0, 'benar'),
            const SizedBox(height: 12),
            const DottedDivider(),
            const SizedBox(height: 12),
            _rankRow('Skor', scoreLevel, p?.totalScore ?? 0, 'poin'),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Ketuk untuk melihat semua pangkat ▸',
                style: WD.typed(size: 12, color: Arcade.ice),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rankRow(
    String track,
    Map<String, dynamic> lv,
    int value,
    String unit,
  ) {
    final min = lv['min'] as int;
    final next = lv['next'] as int;
    final span = (next - min).clamp(1, 1 << 30);
    final progress = ((value - min) / span).clamp(0.0, 1.0);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RankArt(lv['title'] as String, size: 52),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                track.toUpperCase(),
                style: WD.typed(size: 11, color: Arcade.lilac),
              ),
              Text(lv['title'] as String, style: Arcade.title(21)),
              const SizedBox(height: 6),
              _InkBar(
                progress: _barValue,
                value: progress,
                color: unit == "poin" ? Arcade.gold : Arcade.mint,
              ),
              const SizedBox(height: 4),
              Text(
                next >= 9999
                    ? '$value $unit · pangkat tertinggi'
                    : '$value / $next $unit',
                style: Arcade.title(16, Arcade.ice),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // Tips bermain
  // ══════════════════════════════════════════════════════════════
  Widget _buildNoteCard(UserProfile p) {
    final ins = _getInsight(p);
    final isStartPrompt = ins['title'] == 'Mulai jawab soal!';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: Arcade.stage(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tips bermain', style: Arcade.title(21)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EmojiArt(ins['emoji']!, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isStartPrompt)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: TextBanner(
                          TextBanners.yukJawab,
                          width: 190,
                          label: ins['title']!,
                        ),
                      )
                    else
                      Text(ins['title']!, style: Arcade.title(23, Arcade.gold)),
                    const SizedBox(height: 2),
                    Text(
                      ins['body']!,
                      style: WD.typed(size: 14, color: Arcade.ice),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper Data
  static final List _kLevels = [
    {
      'min': 0,
      'next': 5,
      'badge': 'ROOKIE',
      'emoji': '🌱',
      'title': 'Rookie',
      'color': AppTheme.textHint,
    },
    {
      'min': 5,
      'next': 15,
      'badge': 'CADET',
      'emoji': '🎯',
      'title': 'Kadet Kuis',
      'color': AppTheme.textSecondary,
    },
    {
      'min': 15,
      'next': 30,
      'badge': 'RISING',
      'emoji': '⚡',
      'title': 'Rising Star',
      'color': AppTheme.sky,
    },
    {
      'min': 30,
      'next': 50,
      'badge': 'SKILLED',
      'emoji': '🔵',
      'title': 'Skilled',
      'color': const Color(0xFF3B82F6),
    },
    {
      'min': 50,
      'next': 75,
      'badge': 'EXPERT',
      'emoji': '🟣',
      'title': 'Expert',
      'color': AppTheme.purple,
    },
    {
      'min': 75,
      'next': 100,
      'badge': 'ACE',
      'emoji': '🌟',
      'title': 'Ace',
      'color': AppTheme.warningAmber,
    },
    {
      'min': 100,
      'next': 150,
      'badge': 'PRO',
      'emoji': '🏅',
      'title': 'Pro Player',
      'color': AppTheme.orange,
    },
    {
      'min': 150,
      'next': 200,
      'badge': 'ELITE',
      'emoji': '💎',
      'title': 'Elite',
      'color': AppTheme.cyan,
    },
    {
      'min': 200,
      'next': 300,
      'badge': 'MASTER',
      'emoji': '👑',
      'title': 'Quiz Master',
      'color': AppTheme.error,
    },
    {
      'min': 300,
      'next': 500,
      'badge': 'GRANDMASTER',
      'emoji': '🔱',
      'title': 'Grand Master',
      'color': AppTheme.primaryDark,
    },
    {
      'min': 500,
      'next': 1000,
      'badge': 'CHAMPION',
      'emoji': '🏆',
      'title': 'Champion',
      'color': AppTheme.warning,
    },
    {
      'min': 1000,
      'next': 9999,
      'badge': 'LEGEND',
      'emoji': '🌌',
      'title': 'Legendary',
      'color': AppTheme.primary,
    },
  ];

  static final List _kScoreLevels = [
    {
      'min': 0,
      'next': 10,
      'badge': 'BRONZE I',
      'emoji': '🥉',
      'title': 'Bronze I',
      'color': AppTheme.warningBrown,
    },
    {
      'min': 10,
      'next': 30,
      'badge': 'BRONZE II',
      'emoji': '🥉',
      'title': 'Bronze II',
      'color': const Color(0xFF92400E),
    },
    {
      'min': 30,
      'next': 60,
      'badge': 'SILVER I',
      'emoji': '🥈',
      'title': 'Silver I',
      'color': AppTheme.textSecondary,
    },
    {
      'min': 60,
      'next': 100,
      'badge': 'SILVER II',
      'emoji': '🥈',
      'title': 'Silver II',
      'color': const Color(0xFF475569),
    },
    {
      'min': 100,
      'next': 175,
      'badge': 'GOLD I',
      'emoji': '🥇',
      'title': 'Gold I',
      'color': AppTheme.warning,
    },
    {
      'min': 175,
      'next': 275,
      'badge': 'GOLD II',
      'emoji': '🥇',
      'title': 'Gold II',
      'color': AppTheme.warningBrown,
    },
    {
      'min': 275,
      'next': 400,
      'badge': 'PLATINUM',
      'emoji': '💠',
      'title': 'Platinum',
      'color': const Color(0xFF0891B2),
    },
    {
      'min': 400,
      'next': 600,
      'badge': 'DIAMOND',
      'emoji': '💎',
      'title': 'Diamond',
      'color': const Color(0xFF2563EB),
    },
    {
      'min': 600,
      'next': 900,
      'badge': 'MASTER',
      'emoji': '🔮',
      'title': 'Score Master',
      'color': AppTheme.primaryDark,
    },
    {
      'min': 900,
      'next': 1300,
      'badge': 'GRANDMASTER',
      'emoji': '🌠',
      'title': 'Grand Master',
      'color': const Color(0xFFDB2777),
    },
    {
      'min': 1300,
      'next': 2000,
      'badge': 'CHALLENGER',
      'emoji': '⚔️',
      'title': 'Challenger',
      'color': const Color(0xFFDC2626),
    },
    {
      'min': 2000,
      'next': 9999,
      'badge': 'IMMORTAL',
      'emoji': '🌌',
      'title': 'Immortal',
      'color': AppTheme.primary,
    },
  ];

  Map<String, dynamic> _getLevel(int v) {
    Map<String, dynamic> r = _kLevels.first;
    for (final l in _kLevels) {
      if (v >= (l['min'] as int)) r = l;
    }
    return r;
  }

  Map<String, dynamic> _getScoreLevel(int v) {
    Map<String, dynamic> r = _kScoreLevels.first;
    for (final l in _kScoreLevels) {
      if (v >= (l['min'] as int)) r = l;
    }
    return r;
  }

  Map<String, String> _getInsight(UserProfile p) {
    if (p.totalGames == 0) {
      return {
        'emoji': '🚀',
        'title': 'Siap bertarung?',
        'body': 'Gabung ruang dan jawab soal pertamamu sekarang!',
      };
    }
    final acc = p.accuracy;
    if (acc == null) {
      return {
        'emoji': '💡',
        'title': 'Mulai jawab soal!',
        'body': 'Kamu sudah masuk ${p.totalGames} ruang tapi belum menjawab.',
      };
    }
    if (acc >= 80) {
      return {
        'emoji': '🏆',
        'title': 'Hampir tak terkalahkan!',
        'body':
            '${acc.toStringAsFixed(0)}% jawaban benar. Saingan gemetar lihat namamu.',
      };
    }
    if (acc >= 50) {
      return {
        'emoji': '📈',
        'title': 'Di jalur yang benar!',
        'body':
            'Dari ${p.totalAnswered} soal, ${p.totalCorrect} benar. Pertahankan!',
      };
    }
    return {
      'emoji': '💪',
      'title': 'Terus berlatih!',
      'body': 'Setiap soal salah adalah pelajaran. Pasti bisa lebih baik!',
    };
  }
}

// ══════════════════════════════════════════════════════════════
// KOMPONEN PELENGKAP
// ══════════════════════════════════════════════════════════════

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: icon == Icons.edit_rounded ? Arcade.gold : Arcade.plum,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: WD.edge, width: 1.2),
      ),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: icon == Icons.edit_rounded ? Arcade.ink : Colors.white,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: Arcade.title(
                    15,
                    icon == Icons.edit_rounded ? Arcade.ink : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Stempel karet miring — dipakai untuk lencana dan pangkat.
class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.label,
    required this.color,
    this.angle = 0,
    this.showRank = false,
  });
  final bool showRank;
  final String label;
  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.85), width: 2),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showRank) ...[RankArt(label, size: 22), const SizedBox(width: 6)],
          Flexible(
            child: EmojiText(
              label.toUpperCase(),
              style: WD
                  .heading(
                    size: 15,
                    color: color.withValues(alpha: 0.9),
                    weight: FontWeight.w800,
                  )
                  .copyWith(letterSpacing: 1.4),
            ),
          ),
        ],
      ),
    ),
  );
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.label, required this.value, this.iconAsset});
  final String label, value;
  final String? iconAsset;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (iconAsset != null) ...[
          UiIcon(iconAsset!, size: 20),
          const SizedBox(width: 8),
        ],
        Expanded(
          flex: 5,
          child: EmojiText(label, style: WD.typed(size: 14, color: Arcade.ice)),
        ),
        Container(width: 1, height: 28, color: WD.edge.withValues(alpha: 0.7)),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Arcade.title(24, Arcade.gold),
            ),
          ),
        ),
      ],
    ),
  );
}

class _InkBar extends StatelessWidget {
  const _InkBar({
    required this.progress,
    required this.value,
    required this.color,
  });
  final Animation<double> progress;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    height: 14,
    decoration: BoxDecoration(
      color: Arcade.deep,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: WD.edge, width: 1.2),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: AnimatedBuilder(
        animation: progress,
        builder: (_, _) => Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: (value * progress.value).clamp(0.0, 1.0),
            heightFactor: 1,
            child: ColoredBox(color: color.withValues(alpha: 0.85)),
          ),
        ),
      ),
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// LEVEL SHEET — map arsip dengan dua tab
// ══════════════════════════════════════════════════════════════
class _LevelSheet extends StatefulWidget {
  final UserProfile? profile;
  final List kLevels, kScoreLevels;
  final Map<String, dynamic> Function(int) getLevelFn, getScoreLevelFn;

  const _LevelSheet({
    required this.profile,
    required this.kLevels,
    required this.kScoreLevels,
    required this.getLevelFn,
    required this.getScoreLevelFn,
  });

  @override
  State<_LevelSheet> createState() => _LevelSheetState();
}

class _LevelSheetState extends State<_LevelSheet> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final levels = _tab == 0 ? widget.kLevels : widget.kScoreLevels;
    final value = _tab == 0 ? (p?.totalCorrect ?? 0) : (p?.totalScore ?? 0);
    final unit = _tab == 0 ? 'benar' : 'poin';
    final current = (_tab == 0 ? widget.getLevelFn : widget.getScoreLevelFn)(
      value,
    );

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scroll) => Container(
        decoration: const BoxDecoration(
          color: Arcade.plum,
          borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
        ),
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: WD.paperDark.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            FolderTabBar(
              labels: const ['Kecerdasan', 'Skor'],
              icons: const [
                Icons.psychology_rounded,
                Icons.military_tech_rounded,
              ],
              selectedIndex: _tab,
              onSelected: (i) => setState(() => _tab = i),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Arcade.deep,
                  border: Border(
                    left: BorderSide(color: WD.edge, width: 1.5),
                    right: BorderSide(color: WD.edge, width: 1.5),
                  ),
                ),
                child: ListView.builder(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                  itemCount: levels.length + 1,
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          children: [
                            Text('Daftar level', style: Arcade.title(21)),
                            const SizedBox(height: 6),
                            Text(
                              'Capaian saat ini: $value $unit',
                              style: Arcade.title(17, Arcade.gold),
                            ),
                          ],
                        ),
                      );
                    }
                    final l = levels[i - 1];
                    final isCurrent =
                        identical(l, current) || l['badge'] == current['badge'];
                    final passed = value >= (l['next'] as int);
                    return _levelTile(l, isCurrent, passed);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _levelTile(Map<String, dynamic> l, bool isCurrent, bool passed) {
    final next = l['next'] as int;
    final range = next >= 9999 ? '${l['min']}+' : '${l['min']} – ${next - 1}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: (!isCurrent && !passed) ? 0.6 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isCurrent ? Arcade.violet : Arcade.plum,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isCurrent ? Arcade.mint : WD.edge,
              width: isCurrent ? 2 : 1.2,
            ),
          ),
          child: Row(
            children: [
              RankArt(l['title'] as String, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l['title'] as String, style: Arcade.title(17)),
                    Text(range, style: WD.typed(size: 11.5, color: Arcade.ice)),
                  ],
                ),
              ),
              if (isCurrent)
                Text('Saat ini', style: Arcade.title(13, Arcade.mint))
              else if (passed)
                const AppIcon(
                  Icons.check_rounded,
                  color: Arcade.mint,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
