// lib/screens/profile/profile_screen.dart
// ProfileScreen v9.0 — "Berkas Pemain" bergaya War Diary
//
// Logika (Supabase realtime, level, insight) tidak berubah dari v8.0.
// Yang berubah hanya lapisan visual: meja kayu, formulir kertas,
// foto berbingkai, stempel pangkat, buku catatan, dan tombol sapuan kuas.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/user_profile.dart';
import 'edit_profile_screen.dart';
import '../../widgets/score_chart_widget.dart';
import '../../widgets/auto_badge_system.dart';
import '../../widgets/game_art.dart';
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
      table: 'profiles',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'id',
        value: userId,
      ),
      callback: (_) => _loadProfile(isRefresh: true),
    )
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
      if (mounted) setState(() => _isLoading = false);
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
          Future.delayed(
            const Duration(milliseconds: 200),
                () => _entryAnim.forward(),
          );
        }
        Future.delayed(
          const Duration(milliseconds: 150),
              () => _barAnim.forward(from: 0),
        );
      }
    } catch (e) {
      debugPrint('Gagal load profil: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Color _parseColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppTheme.primary;
    }
  }

  void _openEditProfile() async {
    if (_profile == null) return;
    final updated = await Navigator.push<UserProfile>(
      context,
      PageRouteBuilder(
        pageBuilder: (ctx, a, sec) => EditProfileScreen(
          profile: _profile!,
          onProfileSaved: widget.onProfileSaved,
        ),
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
        backgroundColor: WD.wood,
        body: WoodBackground(
          child: SafeArea(
            child: _isLoading ? _buildLoader() : _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildLoader() => Center(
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
          'Membuka berkas…',
          style: WD.hand(size: 26, color: WD.paperLight),
        ),
      ],
    ),
  );

  Widget _buildBody() {
    final p = _profile;
    final avatarColor =
    p != null ? _parseColor(p.avatarColor) : AppTheme.primary;
    final frame = kFrames.firstWhere(
          (f) => f.id == (p?.avatarFrame ?? 'none'),
      orElse: () => kFrames[0],
    );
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
          _buildIdentityCard(p, avatarColor, frame, level, scoreLevel, bd,
              compact: !wide),
        );
        final ledger = _stagger(1, _buildLedgerCard(p));
        final ranks = _stagger(2, _buildRankCard(p, level, scoreLevel));
        final note = p == null ? null : _stagger(3, _buildNoteCard(p));
        final chart = p == null
            ? null
            : _stagger(
          4,
          _onWood(
            'Grafik Skor',
            ScoreChartWidget(userId: p.userId, accentColor: avatarColor),
          ),
        );
        final lower = <Widget>[
          if (p != null)
            _stagger(
              5,
              _onWood(
                'Medali Permainan',
                PlayMedalCollection(totalGames: p.totalGames),
              ),
            ),
          if (p != null)
            _stagger(
              6,
              _onWood(
                'Lencana',
                BadgeShowcaseCard(profile: p, accentColor: avatarColor),
              ),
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
                    label: 'Ubah Berkas',
                    icon: Icons.edit_rounded,
                    onPressed: _openEditProfile,
                  ),
                  const SizedBox(height: 14),
                  const KeyHint('B', 'Kembali', color: WD.brick),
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
      _PaperAction(
        icon: Icons.arrow_back_rounded,
        label: 'Kembali',
        onTap: () => Navigator.maybePop(context),
      ),
      const Spacer(),
      if (_profile != null)
        _PaperAction(
          icon: Icons.edit_rounded,
          label: 'Ubah',
          onTap: _openEditProfile,
        ),
    ],
  );

  // ── Judul bagian di atas kayu ────────────────────────────────
  Widget _onWood(String title, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          title.toUpperCase(),
          style: WD.typed(size: 12, color: WD.paperDark),
        ),
      ),
      child,
    ],
  );

  // ══════════════════════════════════════════════════════════════
  // KARTU IDENTITAS — kepala formulir + foto + stempel
  // ══════════════════════════════════════════════════════════════
  Widget _buildIdentityCard(
      UserProfile? p,
      Color avatarColor,
      dynamic frame,
      Map<String, dynamic> level,
      Map<String, dynamic> scoreLevel,
      dynamic bd, {
        required bool compact,
      }) {
    final rawId = (p?.userId ?? '').replaceAll('-', '');
    final code = rawId.length >= 4 ? rawId.substring(0, 4).toUpperCase() : '----';
    final name = p?.displayName ?? 'Pemain Baru';
    final tagline = p?.tagline ?? '';

    final photo = Transform.rotate(
      angle: -0.03,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: WD.paperLight,
          border: Border.all(color: WD.edge.withValues(alpha: 0.6)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.all(10),
          color: avatarColor.withValues(alpha: 0.16),
          child: ProfileFramedAvatar(
            emoji: p?.avatarEmoji ?? '🌟',
            color: avatarColor,
            frame: frame,
            size: 104,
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
          _Stamp(
            label: '${bd.emoji} ${bd.label}',
            color: WD.brickDark,
            angle: -0.05,
          ),
        GestureDetector(
          onTap: _showLevelSheet,
          child: _Stamp(
            label: '${level['emoji']} ${level['title']}',
            color: WD.ink,
            angle: 0.03,
          ),
        ),
        GestureDetector(
          onTap: _showLevelSheet,
          child: _Stamp(
            label: '${scoreLevel['emoji']} ${scoreLevel['title']}',
            color: WD.sageDark,
            angle: -0.02,
          ),
        ),
      ],
    );

    final info = Column(
      crossAxisAlignment:
      compact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text('Nama pemain', style: WD.typed(size: 11, color: WD.textMuted)),
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: compact ? TextAlign.center : TextAlign.start,
          style: WD.hand(size: 36),
        ),
        if (tagline.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            '“$tagline”',
            textAlign: compact ? TextAlign.center : TextAlign.start,
            style: WD.typed(size: 13),
          ),
        ],
        const SizedBox(height: 14),
        stamps,
      ],
    );

    return PaperPanel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      child: Column(
        children: [
          // Kepala formulir
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text('BERKAS PEMAIN', style: WD.heading(size: 22)),
                    Text(
                      'atau',
                      style: WD.typed(size: 10, color: WD.textMuted),
                    ),
                    Text(
                      'RINGKASAN INTEL',
                      style: WD.heading(
                        size: 18,
                        color: WD.textMuted,
                        weight: FontWeight.w500,
                      ).copyWith(
                        decoration: TextDecoration.lineThrough,
                        decorationColor: WD.brickDark,
                        decorationThickness: 2,
                      ),
                    ),
                    Text(
                      '(Coret judul yang tidak perlu)',
                      style: WD.typed(size: 10, color: WD.textMuted),
                    ),
                  ],
                ),
              ),
              Text('C. $code', style: WD.typed(size: 14)),
            ],
          ),
          const SizedBox(height: 10),
          Container(height: 2, color: WD.text.withValues(alpha: 0.75)),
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
    final rows = <(String, String)>[
      ('Ruang dimasuki', '${p?.totalGames ?? 0}'),
      ('Soal dijawab', '${p?.totalAnswered ?? 0}'),
      ('Jawaban benar', '${p?.totalCorrect ?? 0}'),
      ('Total skor', '${p?.totalScore ?? 0}'),
    ];

    return PaperPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading('Ringkasan Peristiwa'),
          const SizedBox(height: 10),
          for (final r in rows) ...[
            _LedgerRow(label: r.$1, value: r.$2),
            const DottedDivider(),
          ],
          _LedgerRow(
            label: 'Akurasi',
            value: acc == null ? '—' : '${acc.toStringAsFixed(0)}%',
          ),
          const SizedBox(height: 8),
          _InkBar(
            progress: _barValue,
            value: ((acc ?? 0) / 100).clamp(0.0, 1.0),
            color: (acc ?? 0) >= 50 ? WD.sageDark : WD.brickDark,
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
      child: PaperPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading('Pangkat'),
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
                style: WD.typed(size: 11, color: WD.textMuted),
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
        Text(lv['emoji'] as String, style: const TextStyle(fontSize: 30)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(track.toUpperCase(),
                  style: WD.typed(size: 10.5, color: WD.textMuted)),
              Text(lv['title'] as String, style: WD.heading(size: 22)),
              const SizedBox(height: 6),
              _InkBar(
                progress: _barValue,
                value: progress,
                color: WD.ink,
              ),
              const SizedBox(height: 4),
              Text(
                next >= 9999
                    ? '$value $unit · pangkat tertinggi'
                    : '$value / $next $unit',
                style: WD.hand(size: 18),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // CATATAN KOMANDAN — insight
  // ══════════════════════════════════════════════════════════════
  Widget _buildNoteCard(UserProfile p) {
    final ins = _getInsight(p);
    return PaperPanel(
      color: WD.paperLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading('Catatan Komandan'),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ins['emoji']!, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ins['title']!, style: WD.hand(size: 28)),
                    const SizedBox(height: 2),
                    Text(ins['body']!, style: WD.typed(size: 13)),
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
  static final List<Map<String, dynamic>> _kLevels = [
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

  static final List<Map<String, dynamic>> _kScoreLevels = [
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

/// Tombol kecil berbentuk strip kertas (Kembali / Ubah).
class _PaperAction extends StatelessWidget {
  const _PaperAction({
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
      color: WD.paperLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(3),
        side: const BorderSide(color: WD.edge, width: 1.2),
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
                Icon(icon, size: 20, color: WD.ink),
                const SizedBox(width: 8),
                Text(label, style: WD.heading(size: 17)),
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
  const _Stamp({required this.label, required this.color, this.angle = 0});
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
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        label.toUpperCase(),
        style: WD.heading(
          size: 15,
          color: color.withValues(alpha: 0.9),
          weight: FontWeight.w800,
        ).copyWith(letterSpacing: 1.4),
      ),
    ),
  );
}

/// Satu baris buku catatan: keterangan (mesin ketik) | catatan (tulisan tangan).
class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 5,
          child: Text(label, style: WD.typed(size: 13.5)),
        ),
        Container(
          width: 1,
          height: 28,
          color: WD.edge.withValues(alpha: 0.7),
        ),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WD.hand(size: 26),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Bilah kemajuan: alur kertas gelap, isian warna tinta.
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
      color: WD.paperDark,
      borderRadius: BorderRadius.circular(2),
      border: Border.all(color: WD.edge, width: 1.2),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(1),
      child: AnimatedBuilder(
        animation: progress,
        builder: (_, __) => Align(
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
  final List<Map<String, dynamic>> kLevels, kScoreLevels;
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
    final current =
    (_tab == 0 ? widget.getLevelFn : widget.getScoreLevelFn)(value);

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scroll) => Container(
        decoration: const BoxDecoration(
          color: WD.woodLight,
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
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            FolderTabBar(
              labels: const ['Kecerdasan', 'Skor'],
              icons: const [Icons.psychology_rounded, Icons.military_tech_rounded],
              selectedIndex: _tab,
              onSelected: (i) => setState(() => _tab = i),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: WD.paper,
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
                            const SectionHeading('Daftar Pangkat'),
                            const SizedBox(height: 6),
                            Text(
                              'Capaian saat ini: $value $unit',
                              style: WD.hand(size: 22),
                            ),
                          ],
                        ),
                      );
                    }
                    final l = levels[i - 1];
                    final isCurrent = identical(l, current) ||
                        l['badge'] == current['badge'];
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
    final range =
    next >= 9999 ? '${l['min']}+' : '${l['min']} – ${next - 1}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: (!isCurrent && !passed) ? 0.6 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isCurrent ? const Color(0xFFDCE6C8) : WD.paperLight,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(
              color: isCurrent ? WD.sageDark : WD.edge,
              width: isCurrent ? 2 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Text(l['emoji'] as String, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l['title'] as String, style: WD.heading(size: 19)),
                    Text(range, style: WD.typed(size: 11.5, color: WD.textMuted)),
                  ],
                ),
              ),
              if (isCurrent)
                Text('◀ SAAT INI', style: WD.hand(size: 19, color: WD.sageDark))
              else if (passed)
                const Icon(Icons.check_rounded, color: WD.sageDark, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}