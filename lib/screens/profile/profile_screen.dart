// lib/screens/profile/profile_screen.dart
// ProfileScreen v8.0 — Responsive Mobile & Windows (Modern Dashboard)

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/user_profile.dart';
import 'edit_profile_screen.dart';
import '../../widgets/score_chart_widget.dart';
import '../../widgets/auto_badge_system.dart';
import '../../widgets/game_art.dart';
import 'package:guessinchat/app_theme.dart';

const double _kDesktopBreakpoint = 960.0; // Titik batas layar Windows/Desktop

const _kConfetti = [
  _Dot(0.04, 0.10, 7.0, Color(0xFFFBBF24)),
  _Dot(0.93, 0.07, 5.5, Color(0xFFF472B6)),
  _Dot(0.76, 0.16, 4.5, Color(0xFF34D399)),
  _Dot(0.17, 0.25, 6.5, Color(0xFF60A5FA)),
  _Dot(0.95, 0.28, 4.5, Color(0xFFFBBF24)),
  _Dot(0.02, 0.42, 5.5, Color(0xFFA78BFA)),
  _Dot(0.88, 0.44, 7.5, Color(0xFFF472B6)),
  _Dot(0.48, 0.07, 4.5, Color(0xFF34D399)),
  _Dot(0.36, 0.34, 5.5, Color(0xFFFB923C)),
  _Dot(0.63, 0.52, 3.5, Color(0xFF60A5FA)),
  _Dot(0.27, 0.66, 4.5, Color(0xFFFBBF24)),
  _Dot(0.91, 0.62, 6.5, Color(0xFF34D399)),
  _Dot(0.11, 0.79, 5.5, Color(0xFFF472B6)),
  _Dot(0.71, 0.83, 4.5, Color(0xFFA78BFA)),
];

class _Dot {
  final double x, y, r;
  final Color c;
  const _Dot(this.x, this.y, this.r, this.c);
}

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
  late final AnimationController _headerAnim;
  late final AnimationController _barAnim;
  late final Animation<double> _barValue;
  late final AnimationController _pulseAnim;
  late final Animation<double> _pulse;
  late final AnimationController _shimmerAnim;
  late final AnimationController _floatAnim;
  late final Animation<double> _float;
  late final AnimationController _bgAnim;

  @override
  void initState() {
    super.initState();
    _entryAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _headerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _barAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _barValue = CurvedAnimation(parent: _barAnim, curve: Curves.easeOutCubic);
    _pulseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    _pulse = Tween<double>(
      begin: 0.94,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pulseAnim, curve: Curves.easeInOut));
    _shimmerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _floatAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
    _float = Tween<double>(
      begin: -5.0,
      end: 5.0,
    ).animate(CurvedAnimation(parent: _floatAnim, curve: Curves.easeInOut));
    _bgAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6000),
    )..repeat(reverse: true);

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
    _headerAnim.dispose();
    _barAnim.dispose();
    _pulseAnim.dispose();
    _shimmerAnim.dispose();
    _floatAnim.dispose();
    _bgAnim.dispose();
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
      begin: const Offset(0, 0.22),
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
          _headerAnim.forward();
          Future.delayed(
            const Duration(milliseconds: 250),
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

  Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  Color _lighten(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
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

  // ══════════════════════════════════════════════════════════════
  // BUILD UTAMA (ADAPTIVE)
  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF8E7),
        body: _isLoading ? _buildLoader() : _buildAdaptiveBody(),
      ),
    );
  }

  Widget _buildLoader() {
    final avatarColor = _profile != null
        ? _parseColor(_profile!.avatarColor)
        : AppTheme.primary;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_darken(avatarColor, 0.2), avatarColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
      ),
    );
  }

  Widget _buildAdaptiveBody() {
    final p = _profile;
    final avatarColor = p != null
        ? _parseColor(p.avatarColor)
        : AppTheme.primary;
    final frame = kFrames.firstWhere(
          (f) => f.id == (p?.avatarFrame ?? 'none'),
      orElse: () => kFrames[0],
    );
    final level = _getLevel(p?.totalCorrect ?? 0);
    final scoreLevel = _getScoreLevel(p?.totalScore ?? 0);
    final bd = (p?.badgeId != null && p!.badgeId != 'none')
        ? kBadges.firstWhere((b) => b.id == p.badgeId, orElse: () => kBadges[0])
        : null;

    return Stack(
      children: [
        // Latar Belakang Konfeti Animasi
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _bgAnim,
            builder: (_, __) => CustomPaint(painter: _BgPainter(_bgAnim.value)),
          ),
        ),

        LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= _kDesktopBreakpoint;

            if (isDesktop) {
              // ── LAYOUT WINDOWS / DESKTOP (DASHBOARD) ──
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 40,
                      ),
                      child: Column(
                        children: [
                          // 1. Hero Banner Dashboard
                          _stagger(
                            0,
                            _buildDesktopHeroHeader(
                              p,
                              avatarColor,
                              frame,
                              level,
                              scoreLevel,
                              bd,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // 2. Row Kartu Statistik Dasar
                          _stagger(1, _buildDesktopStatShowcase(p)),
                          const SizedBox(height: 24),

                          // 3. Grid Konten Utama (Akurasi & Insight Kiri, XP & Chart Kanan)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 4,
                                child: Column(
                                  children: [
                                    _stagger(2, _buildAccuracyCard(p)),
                                    const SizedBox(height: 20),
                                    _stagger(
                                      4,
                                      _buildInsightCard(p, avatarColor),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                flex: 7,
                                child: Column(
                                  children: [
                                    _stagger(
                                      3,
                                      _buildXpCard(p, level, isDesktop: true),
                                    ),
                                    const SizedBox(height: 20),
                                    if (p != null)
                                      _stagger(
                                        5,
                                        ScoreChartWidget(
                                          userId: p.userId,
                                          accentColor: avatarColor,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // 4. Badge Showcase
                          if (p != null) ...[
                            PlayMedalCollection(totalGames: p.totalGames),
                            const SizedBox(height: 20),
                          ],
                          if (p != null)
                            _stagger(
                              6,
                              BadgeShowcaseCard(
                                profile: p,
                                accentColor: avatarColor,
                              ),
                            ),

                          const SizedBox(height: 60),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            // ── LAYOUT MOBILE / PONSEL ──
            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildSliverHeaderMobile(p, avatarColor, frame),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      0,
                      16,
                      MediaQuery.of(context).padding.bottom + 32,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 20),
                        _stagger(
                          0,
                          _buildBadgeRowMobile(
                            level,
                            scoreLevel,
                            bd,
                            avatarColor,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _stagger(1, _buildMobileStatShowcase(p)),
                        const SizedBox(height: 14),
                        _stagger(2, _buildAccuracyCard(p)),
                        const SizedBox(height: 14),
                        _stagger(3, _buildXpCard(p, level)),
                        const SizedBox(height: 14),
                        _stagger(4, _buildInsightCard(p, avatarColor)),
                        const SizedBox(height: 14),
                        if (p != null) ...[
                          PlayMedalCollection(totalGames: p.totalGames),
                          const SizedBox(height: 14),
                          _stagger(
                            5,
                            ScoreChartWidget(
                              userId: p.userId,
                              accentColor: avatarColor,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _stagger(
                            6,
                            BadgeShowcaseCard(
                              profile: p,
                              accentColor: avatarColor,
                            ),
                          ),
                          const SizedBox(height: 22),
                          _stagger(7, _buildEditButton(avatarColor)),
                        ] else ...[
                          const SizedBox(height: 22),
                          _stagger(5, _buildEditButton(avatarColor)),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // KOMPONEN DESKTOP (WINDOWS)
  // ══════════════════════════════════════════════════════════════

  Widget _buildDesktopHeroHeader(
      UserProfile? p,
      Color avatarColor,
      dynamic frame,
      Map<String, dynamic> level,
      Map<String, dynamic> scoreLevel,
      dynamic bd,
      ) {
    final darker = _darken(avatarColor, 0.25);
    final lighter = _lighten(avatarColor, 0.15);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [darker, avatarColor, lighter],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: darker.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
          ..._buildBgDecor(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Kolom 1: Avatar Interaktif & Info
              Expanded(
                child: Row(
                  children: [
                    AnimatedBuilder(
                      animation: Listenable.merge([_pulse, _float]),
                      builder: (_, child) => Transform.translate(
                        offset: Offset(0, _float.value),
                        child: Transform.scale(
                          scale: _pulse.value,
                          child: child,
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  avatarColor.withValues(alpha: 0.3),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          Container(
                            width: 120,
                            height: 120,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                          ),
                          ProfileFramedAvatar(
                            emoji: p?.avatarEmoji ?? '🌟',
                            color: avatarColor,
                            frame: frame,
                            size: 110,
                          ),
                          Positioned(
                            bottom: 5,
                            right: 5,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: AppTheme.online,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p?.displayName ?? 'Pemain Baru',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.0,
                              height: 1.1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (p?.tagline.isNotEmpty == true) ...[
                            const SizedBox(height: 6),
                            Text(
                              '"${p!.tagline}"',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 16,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              _BadgeChipDesktop(
                                emoji: level['emoji'] as String,
                                label: level['badge'] as String,
                                color: level['color'] as Color,
                                sublabel: level['title'] as String,
                              ),
                              const SizedBox(width: 12),
                              _BadgeChipDesktop(
                                emoji: scoreLevel['emoji'] as String,
                                label: scoreLevel['badge'] as String,
                                color: scoreLevel['color'] as Color,
                                sublabel: 'Skor',
                              ),
                              if (bd != null && bd.id != 'none') ...[
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (bd.color as Color).withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: (bd.color as Color).withValues(
                                        alpha: 0.40,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        bd.emoji as String,
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        bd.label as String,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Kolom Kanan: Aksi Navigasi
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton.icon(
                    onPressed: _openEditProfile,
                    icon: Icon(Icons.edit_rounded, size: 18, color: darker),
                    label: Text(
                      'Ubah Profil',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: darker,
                        fontSize: 15,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 18,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopStatShowcase(UserProfile? p) {
    if (p == null) return const SizedBox.shrink();
    final ratio = p.totalAnswered > 0 ? p.totalCorrect / p.totalAnswered : 0.0;
    final perfLabel = ratio >= 0.8
        ? 'Panas 🔥'
        : ratio >= 0.5
        ? 'Stabil ✨'
        : p.totalAnswered == 0
        ? '—'
        : 'Naik 💪';

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            emoji: '🎮',
            value: '${p.totalGames}',
            label: 'Total Main',
            color: AppTheme.primary,
            gradColors: const [AppTheme.primaryLight, AppTheme.primary],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _StatCard(
            emoji: '✅',
            value: '${p.totalCorrect}',
            label: 'Jawaban Benar',
            color: AppTheme.success,
            gradColors: const [Color(0xFF22C55E), AppTheme.success],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _StatCard(
            emoji: '⭐',
            value: '${p.totalScore}',
            label: 'Total Poin',
            color: AppTheme.warningAmber,
            gradColors: const [Color(0xFFFBBF24), AppTheme.warningAmber],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _StatCard(
            emoji: '📊',
            value: perfLabel,
            label: 'Performa',
            color: AppTheme.sky,
            gradColors: const [Color(0xFF38BDF8), AppTheme.sky],
            isText: true,
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // KOMPONEN MOBILE (PONSEL)
  // ══════════════════════════════════════════════════════════════

  Widget _buildSliverHeaderMobile(
      UserProfile? p,
      Color avatarColor,
      dynamic frame,
      ) {
    final darker = _darken(avatarColor, 0.25);
    final lighter = _lighten(avatarColor, 0.15);

    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      stretch: true,
      backgroundColor: darker,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.20),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: Colors.white,
            ),
          ),
        ),
      ),
      actions: [
        if (p != null)
          Padding(
            padding: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
            child: GestureDetector(
              onTap: _openEditProfile,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_rounded, size: 14, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      'Edit',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground],
        centerTitle: true,
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [darker, avatarColor, lighter],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
              ..._buildBgDecor(),
              AnimatedBuilder(
                animation: _shimmerAnim,
                builder: (_, __) => Positioned.fill(
                  child: ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.white.withValues(alpha: 0.07),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                      begin: Alignment(-2 + _shimmerAnim.value * 4, -1),
                      end: Alignment(-1 + _shimmerAnim.value * 4, 1),
                    ).createShader(bounds),
                    blendMode: BlendMode.srcOver,
                    child: Container(
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: SafeArea(
                  child: FadeTransition(
                    opacity: _headerAnim,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 10),
                          AnimatedBuilder(
                            animation: Listenable.merge([_pulse, _float]),
                            builder: (_, child) => Transform.translate(
                              offset: Offset(0, _float.value),
                              child: Transform.scale(
                                scale: _pulse.value,
                                child: child,
                              ),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        avatarColor.withValues(alpha: 0.35),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 124,
                                  height: 124,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.35,
                                      ),
                                      width: 2,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 110,
                                  height: 110,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                ),
                                ProfileFramedAvatar(
                                  emoji: p?.avatarEmoji ?? '🌟',
                                  color: avatarColor,
                                  frame: frame,
                                  size: 100,
                                ),
                                Positioned(
                                  bottom: 8,
                                  right: 8,
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: AppTheme.online,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.online.withValues(
                                            alpha: 0.5,
                                          ),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 56),
                            child: Text(
                              p?.displayName ?? 'Pemain Baru',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                                shadows: [
                                  Shadow(
                                    color: Color(0x30000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (p?.tagline.isNotEmpty == true) ...[
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 48,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.28),
                                  ),
                                ),
                                child: Text(
                                  '"${p!.tagline}"',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadgeRowMobile(
      Map<String, dynamic> level,
      Map<String, dynamic> scoreLevel,
      dynamic bd,
      Color avatarColor,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.shadow.withValues(alpha: 0.08),
            blurRadius: 0,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: AppTheme.shadow.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _BadgeChip(
            emoji: level['emoji'] as String,
            label: level['badge'] as String,
            color: level['color'] as Color,
            sublabel: level['title'] as String,
          ),
          const SizedBox(width: 6),
          _BadgeChip(
            emoji: scoreLevel['emoji'] as String,
            label: scoreLevel['badge'] as String,
            color: scoreLevel['color'] as Color,
            sublabel: 'Skor',
          ),
          const Spacer(),
          if (bd != null && bd.id != 'none') ...[
            Flexible(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 110),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: (bd.color as Color).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (bd.color as Color).withValues(alpha: 0.30),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      bd.emoji as String,
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        bd.label as String,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: bd.color as Color,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          GestureDetector(
            onTap: _showLevelSheet,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primary, AppTheme.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(11),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryDark.withValues(alpha: 0.45),
                    blurRadius: 0,
                    offset: const Offset(0, 2.5),
                  ),
                ],
              ),
              child: const Icon(
                Icons.leaderboard_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileStatShowcase(UserProfile? p) {
    if (p == null) return const SizedBox.shrink();
    final ratio = p.totalAnswered > 0 ? p.totalCorrect / p.totalAnswered : 0.0;
    final perfLabel = ratio >= 0.8
        ? 'Panas 🔥'
        : ratio >= 0.5
        ? 'Stabil ✨'
        : p.totalAnswered == 0
        ? '—'
        : 'Naik 💪';
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                emoji: '🎮',
                value: '${p.totalGames}',
                label: 'Main',
                color: AppTheme.primary,
                gradColors: const [AppTheme.primaryLight, AppTheme.primary],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                emoji: '✅',
                value: '${p.totalCorrect}',
                label: 'Benar',
                color: AppTheme.success,
                gradColors: const [Color(0xFF22C55E), AppTheme.success],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                emoji: '⭐',
                value: '${p.totalScore}',
                label: 'Skor',
                color: AppTheme.warningAmber,
                gradColors: const [Color(0xFFFBBF24), AppTheme.warningAmber],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                emoji: '📊',
                value: perfLabel,
                label: 'Performa',
                color: AppTheme.sky,
                gradColors: const [Color(0xFF38BDF8), AppTheme.sky],
                isText: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // SHARED WIDGETS (DESKTOP & MOBILE)
  // ══════════════════════════════════════════════════════════════

  Widget _buildAccuracyCard(UserProfile? p) {
    if (p == null) return const SizedBox.shrink();
    final accuracy = p.accuracy;
    final Color barColor;
    final String label, emoji;
    if (accuracy == null) {
      barColor = AppTheme.textMuted;
      label = 'Belum ada jawaban';
      emoji = '💤';
    } else if (accuracy >= 75) {
      barColor = AppTheme.success;
      label = 'Luar biasa! Sangat andal.';
      emoji = '🏆';
    } else if (accuracy >= 45) {
      barColor = AppTheme.warningAmber;
      label = 'Lumayan, terus tingkatkan!';
      emoji = '📈';
    } else {
      barColor = AppTheme.error;
      label = 'Jangan menyerah, berlatih!';
      emoji = '💪';
    }
    final dark = _darken(barColor, 0.18);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: barColor.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.15),
            blurRadius: 0,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: barColor.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _barValue,
                      builder: (_, __) => CustomPaint(
                        painter: _DonutPainter(
                          progress: accuracy != null
                              ? (accuracy / 100 * _barValue.value)
                              : 0,
                          color: barColor,
                          bgColor: barColor.withValues(alpha: 0.10),
                          strokeWidth: 9.0,
                        ),
                        size: const Size(80, 80),
                      ),
                    ),
                    Text(emoji, style: const TextStyle(fontSize: 24)),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: barColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'AKURASI',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: barColor,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      accuracy != null
                          ? '${accuracy.toStringAsFixed(1)}%'
                          : '—',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: barColor,
                        letterSpacing: -1.5,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        color: barColor.withValues(alpha: 0.75),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 12,
            decoration: BoxDecoration(
              color: barColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: AnimatedBuilder(
              animation: _barValue,
              builder: (_, __) => FractionallySizedBox(
                widthFactor: accuracy != null
                    ? (accuracy / 100 * _barValue.value).clamp(0.0, 1.0)
                    : 0,
                alignment: Alignment.centerLeft,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [barColor.withValues(alpha: 0.6), barColor],
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: barColor.withValues(alpha: 0.4),
                        blurRadius: 6,
                        offset: const Offset(2, 0),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '${p.totalCorrect} benar',
                style: TextStyle(
                  fontSize: 11,
                  color: barColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                'dari ${p.totalAnswered} soal',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textHint,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildXpCard(
      UserProfile? p,
      Map<String, dynamic> level, {
        bool isDesktop = false,
      }) {
    if (p == null) return const SizedBox.shrink();

    final lvlColor = level['color'] as Color;
    final lvlDark = _darken(lvlColor, 0.18);
    final nextIdx = _kLevels.indexOf(level) + 1;
    final hasNext = nextIdx < _kLevels.length;
    final nextLevel = hasNext ? _kLevels[nextIdx] : null;
    final int curMin = level['min'] as int;
    final int curNext = level['next'] as int;
    final double progress = hasNext
        ? ((p.totalCorrect - curMin) / (curNext - curMin)).clamp(0.0, 1.0)
        : 1.0;
    final int remaining = hasNext
        ? (curNext - p.totalCorrect).clamp(0, 9999)
        : 0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [lvlDark, lvlColor, _lighten(lvlColor, 0.10)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: lvlDark.withValues(alpha: 0.55),
            blurRadius: 0,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: lvlColor.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
            Positioned(top: -30, right: -30, child: _circle(110, 0.15)),
            Positioned(bottom: -20, left: -20, child: _circle(75, 0.12)),

            Padding(
              padding: EdgeInsets.all(isDesktop ? 32 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            level['emoji'] as String,
                            style: const TextStyle(fontSize: 28),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    level['title'] as String,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      letterSpacing: -0.3,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    level['badge'] as String,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              hasNext
                                  ? '$remaining lagi naik level 🚀'
                                  : '🌌 Level puncak!',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ),
                      if (hasNext && nextLevel != null) ...[
                        const SizedBox(width: 12),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              nextLevel['emoji'] as String,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: isDesktop ? 24 : 16),
                  Container(
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: AnimatedBuilder(
                      animation: _barValue,
                      builder: (_, __) => FractionallySizedBox(
                        widthFactor: (progress * _barValue.value).clamp(
                          0.0,
                          1.0,
                        ),
                        alignment: Alignment.centerLeft,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withValues(alpha: 0.40),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        '${p.totalCorrect} XP',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        hasNext ? 'Target: $curNext XP' : '∞ MAX',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightCard(UserProfile? p, Color avatarColor) {
    if (p == null) return const SizedBox.shrink();
    final insight = _getInsight(p);
    final dark = _darken(avatarColor, 0.15);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: avatarColor.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: _darken(avatarColor, 0.10).withValues(alpha: 0.10),
            blurRadius: 0,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [avatarColor, _darken(avatarColor, 0.15)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: dark.withValues(alpha: 0.45),
                  blurRadius: 0,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Text(
                insight['emoji']!,
                style: const TextStyle(fontSize: 26),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: avatarColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'INSIGHT COACH',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      color: avatarColor,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  insight['title']!,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  insight['body']!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditButton(Color avatarColor) => _PressableButton(
    onTap: _openEditProfile,
    color: avatarColor,
    dark: _darken(avatarColor, 0.18),
    child: const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.edit_rounded, size: 18, color: Colors.white),
        SizedBox(width: 10),
        Text(
          'Ubah Profil',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 0.2,
          ),
        ),
      ],
    ),
  );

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

  // Helper Background Decor
  List<Widget> _buildBgDecor() => [
    Positioned(top: -80, right: -60, child: _circle(230, 0.15)),
    Positioned(bottom: -20, left: -80, child: _circle(200, 0.10)),
    Positioned(top: 50, left: 30, child: _circle(60, 0.20)),
    Positioned(bottom: 60, right: 40, child: _circle(44, 0.16)),
    Positioned(top: 100, right: 80, child: _square(28, 0.13)),
    Positioned(bottom: 100, left: 60, child: _square(20, 0.10)),
  ];

  Widget _circle(double size, double opacity) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: opacity),
    ),
  );
  Widget _square(double size, double opacity) => Transform.rotate(
    angle: 0.8,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: Colors.white.withValues(alpha: opacity),
      ),
    ),
  );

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
// KOMPONEN PELENGKAP WIDGET
// ══════════════════════════════════════════════════════════════

class _PressableButton extends StatefulWidget {
  final VoidCallback onTap;
  final Color color, dark;
  final Widget child;
  const _PressableButton({
    required this.onTap,
    required this.color,
    required this.dark,
    required this.child,
  });

  @override
  State<_PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<_PressableButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = HSLColor.fromColor(widget.color);
    final light = c
        .withLightness((c.lightness + 0.08).clamp(0.0, 1.0))
        .toColor();
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(0, _pressed ? 4 : 0, 0),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [light, widget.color],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: _pressed
              ? []
              : [
            BoxShadow(
              color: widget.dark.withValues(alpha: 0.60),
              blurRadius: 0,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: widget.color.withValues(alpha: 0.22),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}

// Badge Chip Standard untuk Mobile
class _BadgeChip extends StatelessWidget {
  final String emoji, label, sublabel;
  final Color color;
  const _BadgeChip({
    required this.emoji,
    required this.label,
    required this.sublabel,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(color)
        .withLightness(
      (HSLColor.fromColor(color).lightness - 0.18).clamp(0.0, 1.0),
    )
        .toColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.25),
            blurRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  color: color,
                  letterSpacing: 0.4,
                ),
              ),
              Text(
                sublabel,
                style: const TextStyle(
                  fontSize: 8.5,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textHint,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Badge Chip khusus Desktop (putih text)
class _BadgeChipDesktop extends StatelessWidget {
  final String emoji, label, sublabel;
  final Color color;
  const _BadgeChipDesktop({
    required this.emoji,
    required this.label,
    required this.sublabel,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                sublabel,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String emoji, value, label;
  final Color color;
  final List<Color> gradColors;
  final bool isText;

  const _StatCard({
    required this.emoji,
    required this.value,
    required this.label,
    required this.color,
    required this.gradColors,
    this.isText = false,
  });

  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(color)
        .withLightness(
      (HSLColor.fromColor(color).lightness - 0.18).clamp(0.0, 1.0),
    )
        .toColor();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.15),
            blurRadius: 0,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: dark.withValues(alpha: 0.40),
                      blurRadius: 0,
                      offset: const Offset(0, 2.5),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 18)),
                ),
              ),
              const Spacer(),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: isText ? 15 : 28,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary,
              letterSpacing: isText ? 0 : -0.5,
              height: 1,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textHint,
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double progress;
  final Color color, bgColor;
  final double strokeWidth;
  const _DonutPainter({
    required this.progress,
    required this.color,
    required this.bgColor,
    this.strokeWidth = 7.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - strokeWidth / 2;
    final bg = Paint()
      ..color = bgColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bg);
    if (progress > 0)
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        fg,
      );
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress || old.color != color;
}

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

class _LevelSheetState extends State<_LevelSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFFF8E7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Container(
                width: 40,
                height: 4.5,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryLight, AppTheme.primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryDeep, AppTheme.primary],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryDark.withValues(alpha: 0.5),
                    blurRadius: 0,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Text('🏅', style: TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sistem Tingkatan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'Dua jalur: jawaban benar & total poin',
                          style: TextStyle(
                            color: Color(0xB3FFFFFF),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tab,
                indicator: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.shadow.withValues(alpha: 0.06),
                      blurRadius: 4,
                    ),
                  ],
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: AppTheme.primaryDark,
                unselectedLabelColor: AppTheme.textHint,
                labelStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                tabs: const [
                  Tab(text: '⭐  Jawaban Benar'),
                  Tab(text: '💰  Total Poin'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: [
                  _levelList(
                    scrollCtrl: scrollCtrl,
                    levels: widget.kLevels,
                    currentBadge: p != null
                        ? widget.getLevelFn(p.totalCorrect)['badge'] as String
                        : '',
                    isUnlocked: (l) =>
                    p != null && p.totalCorrect >= (l['min'] as int),
                    unit: 'jawaban benar',
                    currentVal: p?.totalCorrect ?? 0,
                  ),
                  _levelList(
                    scrollCtrl: scrollCtrl,
                    levels: widget.kScoreLevels,
                    currentBadge: p != null
                        ? widget.getScoreLevelFn(p.totalScore)['badge']
                    as String
                        : '',
                    isUnlocked: (l) =>
                    p != null && p.totalScore >= (l['min'] as int),
                    unit: 'poin',
                    currentVal: p?.totalScore ?? 0,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _levelList({
    required ScrollController scrollCtrl,
    required List<Map<String, dynamic>> levels,
    required String currentBadge,
    required bool Function(Map<String, dynamic>) isUnlocked,
    required String unit,
    required int currentVal,
  }) {
    return ListView.builder(
      controller: scrollCtrl,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: levels.length,
      itemBuilder: (_, i) {
        final lvl = levels[i];
        final color = lvl['color'] as Color;
        final dark = HSLColor.fromColor(color)
            .withLightness(
          (HSLColor.fromColor(color).lightness - 0.18).clamp(0.0, 1.0),
        )
            .toColor();
        final isCurrent = lvl['badge'] == currentBadge;
        final unlocked = isUnlocked(lvl);
        final int minVal = lvl['min'] as int;
        final int nextVal = lvl['next'] as int;
        double progress = 0;
        if (isCurrent && nextVal < 9999)
          progress = ((currentVal - minVal) / (nextVal - minVal)).clamp(
            0.0,
            1.0,
          );
        else if (unlocked)
          progress = 1.0;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isCurrent ? color.withValues(alpha: 0.06) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isCurrent
                  ? color.withValues(alpha: 0.35)
                  : AppTheme.border,
              width: isCurrent ? 1.5 : 1,
            ),
            boxShadow: isCurrent
                ? [
              BoxShadow(
                color: dark.withValues(alpha: 0.25),
                blurRadius: 0,
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: color.withValues(alpha: 0.10),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ]
                : null,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: unlocked
                          ? color.withValues(alpha: 0.12)
                          : AppTheme.surfaceSubtle,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        unlocked ? lvl['emoji'] as String : '🔒',
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                lvl['title'] as String,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: unlocked
                                      ? AppTheme.textPrimary
                                      : AppTheme.textHint,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isCurrent) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [color, dark],
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'SEKARANG',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          minVal == 0
                              ? 'Mulai · target $nextVal $unit'
                              : '$minVal – ${nextVal == 9999 ? "∞" : nextVal} $unit',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textHint,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: unlocked
                          ? color.withValues(alpha: 0.10)
                          : AppTheme.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: unlocked
                          ? Border.all(color: color.withValues(alpha: 0.25))
                          : null,
                    ),
                    child: Text(
                      lvl['badge'] as String,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: unlocked ? color : AppTheme.textHint,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
              if (isCurrent && nextVal < 9999) ...[
                const SizedBox(height: 10),
                Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: FractionallySizedBox(
                    widthFactor: progress,
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [color, dark]),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      '$currentVal',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'target $nextVal',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppTheme.textHint,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _BgPainter extends CustomPainter {
  final double t;
  _BgPainter(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < _kConfetti.length; i++) {
      final d = _kConfetti[i];
      final wave = math.sin(t * math.pi * 2 + i * 0.9) * 5.0;
      final opacity = (0.08 + 0.07 * math.sin(t * math.pi + i)).clamp(
        0.04,
        0.20,
      );
      canvas.drawCircle(
        Offset(d.x * size.width, d.y * size.height + wave),
        d.r,
        Paint()..color = d.c.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(_BgPainter old) => old.t != t;
}

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.07);
    const gap = 18.0;
    for (double x = 0; x < size.width + gap; x += gap) {
      for (double y = 0; y < size.height + gap; y += gap)
        canvas.drawCircle(Offset(x, y), 1.4, p);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
