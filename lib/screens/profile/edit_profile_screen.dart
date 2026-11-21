// lib/screens/profile/edit_profile_screen.dart
// EditProfileScreen v4.0 — "Workshop" Redesign (Responsive Mobile & Windows)
// Selaras dengan ProfileScreen v7: Responsive split-view pada Desktop, hard shadows, gamified

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/user_profile.dart';
import 'package:guessinchat/app_theme.dart';

const double _kDesktopBreakpoint = 850.0; // Titik batas layar Windows/Desktop

// ── Emoji categories ──────────────────────────────────────────
const _kEmojiCategories = <String, List<String>>{
  '🐾 Hewan Darat': [
    '🦊',
    '🐯',
    '🦁',
    '🐻',
    '🐼',
    '🐨',
    '🐸',
    '🐰',
    '🦝',
    '🦦',
    '🦡',
    '🦔',
    '🐺',
    '🦌',
    '🦬',
    '🐮',
    '🐷',
    '🐑',
    '🐗',
    '🦘',
    '🦙',
    '🦏',
    '🐘',
    '🐆',
    '🦓',
    '🦒',
    '🦧',
    '🦍',
    '🐕',
    '🐈',
    '🐇',
  ],
  '🐦 Burung & Terbang': [
    '🦅',
    '🦆',
    '🦉',
    '🦚',
    '🦜',
    '🐧',
    '🦩',
    '🦢',
    '🐦',
    '🦤',
    '🪶',
    '🦋',
    '🐝',
    '🪲',
    '🐛',
    '🦗',
  ],
  '🐟 Laut & Air': [
    '🐙',
    '🦈',
    '🐳',
    '🐬',
    '🦭',
    '🐟',
    '🐠',
    '🐡',
    '🦑',
    '🦞',
    '🦀',
    '🐚',
    '🪸',
    '🐊',
    '🐢',
    '🦎',
  ],
  '🌿 Tumbuhan': [
    '🌸',
    '🌺',
    '🌻',
    '🌹',
    '🌷',
    '🌼',
    '💐',
    '🌱',
    '🌿',
    '🍀',
    '🎋',
    '🎍',
    '🍃',
    '🍂',
    '🍁',
    '🌾',
    '🪴',
    '🌵',
    '🌴',
    '🌳',
    '🌲',
    '🍄',
    '🪨',
    '🌊',
  ],
  '🍎 Buah & Sayur': [
    '🍎',
    '🍊',
    '🍋',
    '🍇',
    '🍓',
    '🍑',
    '🍒',
    '🥝',
    '🍍',
    '🥭',
    '🍌',
    '🍉',
    '🍈',
    '🫐',
    '🥥',
    '🍐',
    '🌽',
    '🥕',
    '🍆',
    '🌶️',
    '🥑',
    '🍅',
    '🫑',
    '🥦',
  ],
  '🌙 Alam & Langit': [
    '⭐',
    '🌟',
    '💫',
    '✨',
    '🌙',
    '🌛',
    '☀️',
    '🌤️',
    '⛅',
    '🌈',
    '❄️',
    '🌊',
    '🔥',
    '💧',
    '🌪️',
    '⚡',
    '🌋',
    '🏔️',
    '🌄',
    '🌅',
    '🌠',
    '☄️',
    '🪐',
    '🌍',
  ],
};

// ── Colors ─────────────────────────────────────────────────────
const _kColorGroups = <String, List<String>>{
  'Merah & Pink': [
    '#E11D48',
    '#F43F5E',
    '#EC4899',
    '#DB2777',
    '#BE185D',
    '#FF6B9D',
    '#FF8FAB',
  ],
  'Oranye & Kuning': [
    '#EA580C',
    '#F97316',
    '#FB923C',
    '#F59E0B',
    '#EAB308',
    '#FACC15',
    '#FDE047',
  ],
  'Hijau': [
    '#16A34A',
    '#22C55E',
    '#4ADE80',
    '#10B981',
    '#34D399',
    '#059669',
    '#065F46',
  ],
  'Biru & Cyan': [
    '#0EA5E9',
    '#38BDF8',
    '#06B6D4',
    '#22D3EE',
    '#2B9AA1',
    '#1A7A80',
    '#0284C7',
  ],
  'Ungu & Indigo': [
    '#8B5CF6',
    '#A78BFA',
    '#7C3AED',
    '#6366F1',
    '#818CF8',
    '#4338CA',
    '#EC4899',
  ],
  'Netral': [
    '#64748B',
    '#475569',
    '#1E293B',
    '#334155',
    '#78716C',
    '#57534E',
    '#292524',
  ],
};

// ── Frame ─────────────────────────────────────────────────────
class _Frame {
  final String id, label, icon;
  final List<Color> colors;
  final bool gradient;
  final double w;
  final bool dashed;
  const _Frame(
    this.id,
    this.label,
    this.icon,
    this.colors, {
    this.gradient = false,
    this.w = 3,
    this.dashed = false,
  });
}

const kFrames = [
  _Frame('none', 'Polos', '⬜', [AppTheme.border], w: 2),
  _Frame('classic', 'Klasik', '🔵', [AppTheme.primary]),
  _Frame('bold', 'Tebal', '⚫', [AppTheme.textDark], w: 5),
  _Frame(
    'fire',
    'Api',
    '🔥',
    [AppTheme.error, AppTheme.orangeLight],
    gradient: true,
    w: 4,
  ),
  _Frame(
    'ocean',
    'Laut',
    '🌊',
    [AppTheme.sky, AppTheme.cyan],
    gradient: true,
    w: 4,
  ),
  _Frame(
    'forest',
    'Hutan',
    '🌿',
    [AppTheme.emerald, AppTheme.success],
    gradient: true,
    w: 4,
  ),
  _Frame(
    'galaxy',
    'Galaksi',
    '🌌',
    [AppTheme.primaryDark, AppTheme.primaryLight, AppTheme.cyan],
    gradient: true,
    w: 4,
  ),
  _Frame(
    'gold',
    'Emas',
    '🏆',
    [AppTheme.warningAmber, AppTheme.warning],
    gradient: true,
    w: 4,
  ),
  _Frame(
    'neon',
    'Neon',
    '⚡',
    [AppTheme.error, AppTheme.primaryDark],
    gradient: true,
    w: 5,
  ),
  _Frame(
    'rainbow',
    'Pelangi',
    '🌈',
    [
      AppTheme.error,
      AppTheme.warningAmber,
      AppTheme.emerald,
      AppTheme.sky,
      AppTheme.primaryDark,
    ],
    gradient: true,
    w: 5,
  ),
  _Frame(
    'pink',
    'Sakura',
    '🌸',
    [AppTheme.pink, AppTheme.orangeLight],
    gradient: true,
    w: 4,
  ),
  _Frame(
    'aurora',
    'Aurora',
    '🌌',
    [AppTheme.purple, AppTheme.sky, AppTheme.emerald],
    gradient: true,
    w: 5,
  ),
  _Frame(
    'sunset',
    'Senja',
    '🌅',
    [AppTheme.error, AppTheme.warningAmber, AppTheme.orange],
    gradient: true,
    w: 4,
  ),
  _Frame(
    'ice',
    'Es',
    '❄️',
    [AppTheme.cyan, Colors.white, AppTheme.sky],
    gradient: true,
    w: 4,
  ),
  _Frame(
    'rose',
    'Mawar',
    '🌹',
    [AppTheme.error, AppTheme.pink],
    gradient: true,
    w: 4,
  ),
  _Frame(
    'earth',
    'Bumi',
    '🌍',
    [AppTheme.success, AppTheme.emerald, AppTheme.sky],
    gradient: true,
    w: 4,
  ),
  _Frame('dark', 'Gelap', '🌑', [AppTheme.textDark], w: 4),
  _Frame('double', 'Ganda', '⭕', [AppTheme.primary], w: 2),
  _Frame('dashed', 'Putus', '〰️', [AppTheme.primary], dashed: true, w: 3),
];

// ── Badge ─────────────────────────────────────────────────────
class _BadgeDef {
  final String id, label, emoji;
  final Color color;
  const _BadgeDef(this.id, this.label, this.emoji, this.color);
}

const kBadges = [
  _BadgeDef('none', 'Tanpa Julukan', '—', AppTheme.textHint),
  _BadgeDef('forest_spirit', 'Roh Hutan', '🌿', AppTheme.success),
  _BadgeDef('ocean_heart', 'Jiwa Samudra', '🌊', AppTheme.sky),
  _BadgeDef('sun_chaser', 'Pemburu Matahari', '☀️', AppTheme.warningAmber),
  _BadgeDef('moonwalker', 'Pejalan Bulan', '🌙', AppTheme.primaryDark),
  _BadgeDef('stardust', 'Debu Bintang', '⭐', AppTheme.warning),
  _BadgeDef('storm_rider', 'Penunggang Badai', '⚡', AppTheme.slateIndigo),
  _BadgeDef('flame_keeper', 'Penjaga Api', '🔥', AppTheme.error),
  _BadgeDef('ice_queen', 'Ratu Salju', '❄️', AppTheme.cyan),
  _BadgeDef('wolf_pack', 'Kawanan Serigala', '🐺', AppTheme.textSecondary),
  _BadgeDef('eagle_eye', 'Mata Elang', '🦅', AppTheme.orange),
  _BadgeDef('fox_wit', 'Rubah Cerdik', '🦊', AppTheme.orangeLight),
  _BadgeDef('lion_heart', 'Hati Singa', '🦁', AppTheme.warningAmber),
  _BadgeDef('owl_wise', 'Burung Hantu', '🦉', AppTheme.primaryDark),
  _BadgeDef('dolphin', 'Lumba-Lumba', '🐬', AppTheme.sky),
  _BadgeDef('newbie', 'Pendatang Baru', '🌱', AppTheme.success),
  _BadgeDef('challenger', 'Penantang', '⚔️', AppTheme.sky),
  _BadgeDef('brainiac', 'Si Jenius', '🧠', AppTheme.primaryDark),
  _BadgeDef('speedster', 'Si Kilat', '💨', AppTheme.tealGreen),
  _BadgeDef('legend', 'Sang Legenda', '👑', AppTheme.warning),
  _BadgeDef('explorer', 'Penjelajah', '🔭', AppTheme.cyan),
  _BadgeDef('wildcard', 'Kartu Liar', '🎴', AppTheme.purple),
  _BadgeDef('peacemaker', 'Penjaga Damai', '🕊️', AppTheme.emerald),
];

_Frame _frame(String id) =>
    kFrames.firstWhere((f) => f.id == id, orElse: () => kFrames[0]);
_BadgeDef _badge(String id) =>
    kBadges.firstWhere((b) => b.id == id, orElse: () => kBadges[0]);

// ══════════════════════════════════════════════════════════════
class EditProfileScreen extends StatefulWidget {
  final UserProfile profile;
  final void Function(UserProfile)? onProfileSaved;
  const EditProfileScreen({
    super.key,
    required this.profile,
    this.onProfileSaved,
  });

  @override
  State<EditProfileScreen> createState() => _State();
}

class _State extends State<EditProfileScreen>
    with SingleTickerProviderStateMixin {
  final _sb = Supabase.instance.client;
  late final TextEditingController _name;
  late final TextEditingController _tagline;

  late String _emoji, _color, _frameId, _badgeId;
  bool _dirty = false, _saving = false;

  // Active section tab (0=emoji, 1=warna, 2=bingkai, 3=julukan, 4=identitas)
  int _activeTab = 0;

  // Emoji category
  String _emojiCat = _kEmojiCategories.keys.first;

  late final AnimationController _headerAnim;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _name = TextEditingController(text: p.displayName);
    _tagline = TextEditingController(text: p.tagline);
    _emoji = p.avatarEmoji;
    _color = p.avatarColor;
    _frameId = p.avatarFrame;
    _badgeId = p.badgeId;

    _headerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    _name.addListener(_check);
    _tagline.addListener(_check);
  }

  void _check() {
    final p = widget.profile;
    final d =
        _name.text.trim() != p.displayName ||
        _tagline.text.trim() != p.tagline ||
        _emoji != p.avatarEmoji ||
        _color != p.avatarColor ||
        _frameId != p.avatarFrame ||
        _badgeId != p.badgeId;
    if (d != _dirty) setState(() => _dirty = d);
  }

  @override
  void dispose() {
    _name.dispose();
    _tagline.dispose();
    _headerAnim.dispose();
    super.dispose();
  }

  Color _c(String hex) {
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

  Future<void> _save() async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) {
      _snack('❌ Sesi tidak ditemukan.');
      return;
    }
    final name = _name.text.trim();
    if (name.isEmpty) {
      _snack('Nama tidak boleh kosong!');
      return;
    }
    if (name.length < 2) {
      _snack('Nama minimal 2 karakter.');
      return;
    }

    setState(() => _saving = true);

    try {
      await _sb.rpc(
        'upsert_profile',
        params: {
          'p_user_id': uid,
          'p_display_name': name,
          'p_avatar_emoji': _emoji,
          'p_avatar_color': _color,
        },
      );
      try {
        await _sb
            .from('profiles')
            .update({
              'tagline': _tagline.text.trim(),
              'avatar_frame': _frameId,
              'badge_id': _badgeId,
            })
            .eq('id', uid);
      } catch (_) {}

      final data = await _sb.from('profiles').select().eq('id', uid).single();
      final saved = UserProfile.fromJson(data).withExtras(
        tagline: _tagline.text.trim(),
        avatarFrame: _frameId,
        badgeId: _badgeId,
      );
      widget.onProfileSaved?.call(saved);

      if (mounted) {
        setState(() {
          _saving = false;
          _dirty = false;
        });
        _snack('✅ Profil disimpan!');
        await Future.delayed(const Duration(milliseconds: 700));
        if (mounted) Navigator.pop(context, saved);
      }
    } catch (e) {
      debugPrint('Gagal simpan: $e');
      if (mounted) {
        setState(() => _saving = false);
        _snack('Gagal. Coba lagi.');
      }
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final accent = _c(_color);
    final accentDark = _darken(accent, 0.18);
    final fr = _frame(_frameId);
    final bd = _badge(_badgeId);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF8E7),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= _kDesktopBreakpoint;

            if (isDesktop) {
              return _buildDesktopLayout(accent, accentDark, fr, bd);
            }
            return _buildMobileLayout(accent, accentDark, fr, bd);
          },
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // LAYOUT: MOBILE / PONSEL
  // ══════════════════════════════════════════════════════════════
  Widget _buildMobileLayout(
    Color accent,
    Color accentDark,
    _Frame fr,
    _BadgeDef bd,
  ) {
    return Column(
      children: [
        _buildHeaderMobile(accent, accentDark, fr, bd),
        _buildTabBar(accent, accentDark),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: _buildActiveSection(
              accent,
              accentDark,
              fr,
              bd,
              isDesktop: false,
            ),
          ),
        ),
        _buildSaveBarMobile(accent, accentDark),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // LAYOUT: DESKTOP / WINDOWS
  // ══════════════════════════════════════════════════════════════
  Widget _buildDesktopLayout(
    Color accent,
    Color accentDark,
    _Frame fr,
    _BadgeDef bd,
  ) {
    final lighter = _lighten(accent, 0.15);

    return Row(
      children: [
        // Panel Kiri: Live Preview & Hero Gradient (Sidebar)
        Container(
          width: 380,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accentDark, accent, lighter],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: accentDark.withValues(alpha: 0.25),
                blurRadius: 24,
                offset: const Offset(4, 0),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
              Positioned(top: -40, right: -30, child: _decCircle(160, 0.14)),
              Positioned(bottom: -10, left: -40, child: _decCircle(130, 0.10)),
              Positioned(top: 80, left: 24, child: _decCircle(40, 0.18)),
              Positioned(bottom: 120, right: 20, child: _decCircle(32, 0.16)),

              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Header Sidebar (Back Button + Judul)
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.20),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.30),
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Text(
                              'Workshop Profil',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -0.5,
                                shadows: [
                                  Shadow(
                                    color: Color(0x30000000),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Unsaved Changes Indicator
                      AnimatedOpacity(
                        opacity: _dirty ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFBBF24),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Belum disimpan',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.9),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      // BIG Live Avatar Preview
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.40),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accentDark.withValues(alpha: 0.4),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ProfileFramedAvatar(
                          emoji: _emoji,
                          color: accent,
                          frame: fr,
                          size: 160,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Badge
                      if (bd.id != 'none')
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${bd.emoji} ${bd.label}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),

                      // Name
                      Text(
                        _name.text.isEmpty ? 'Pemain Baru' : _name.text,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),

                      const Spacer(),

                      // Save Button Desktop
                      _buildSaveBarDesktop(accent, accentDark),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Panel Kanan: Editor Content
        Expanded(
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 8,
                  ),
                  child: _buildTabBar(accent, accentDark),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 32,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: _buildActiveSection(
                        accent,
                        accentDark,
                        fr,
                        bd,
                        isDesktop: true,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // HEADER MOBILE
  // ══════════════════════════════════════════════════════════════
  Widget _buildHeaderMobile(
    Color accent,
    Color accentDark,
    _Frame fr,
    _BadgeDef bd,
  ) {
    final lighter = _lighten(accent, 0.15);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [accentDark, accent, lighter],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
          Positioned(top: -40, right: -30, child: _decCircle(120, 0.14)),
          Positioned(bottom: -10, left: -40, child: _decCircle(100, 0.10)),
          Positioned(top: 20, left: 16, child: _decCircle(30, 0.18)),
          Positioned(bottom: 20, right: 20, child: _decCircle(22, 0.16)),
          const Positioned(
            top: 52,
            left: 18,
            child: Text('✨', style: TextStyle(fontSize: 14)),
          ),
          const Positioned(
            top: 38,
            right: 18,
            child: Text('⭐', style: TextStyle(fontSize: 11)),
          ),

          SafeArea(
            bottom: false,
            child: FadeTransition(
              opacity: _headerAnim,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.30),
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 17,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Workshop Profil',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.3,
                              shadows: [
                                Shadow(
                                  color: Color(0x30000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                          AnimatedOpacity(
                            opacity: _dirty ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 200),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFBBF24),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Ada perubahan belum disimpan',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.22),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.40),
                              width: 1.5,
                            ),
                          ),
                          child: ProfileFramedAvatar(
                            emoji: _emoji,
                            color: accent,
                            frame: fr,
                            size: 62,
                          ),
                        ),
                        const SizedBox(height: 5),
                        if (bd.id != 'none')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${bd.emoji} ${bd.label}',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ),
                        if (bd.id == 'none')
                          Text(
                            _name.text.isEmpty ? 'Pemain Baru' : _name.text,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _decCircle(double size, double opacity) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: opacity),
    ),
  );

  // ══════════════════════════════════════════════════════════════
  // TAB BAR
  // ══════════════════════════════════════════════════════════════
  Widget _buildTabBar(Color accent, Color accentDark) {
    final tabs = [
      ('😊', 'Emoji'),
      ('🎨', 'Warna'),
      ('🖼️', 'Bingkai'),
      ('🏅', 'Julukan'),
      ('✏️', 'Identitas'),
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: tabs.asMap().entries.map((entry) {
          final i = entry.key;
          final tab = entry.value;
          final isActive = i == _activeTab;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _activeTab = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  gradient: isActive
                      ? LinearGradient(
                          colors: [accent, accentDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isActive ? null : AppTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: accentDark.withValues(alpha: 0.45),
                            blurRadius: 0,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(tab.$1, style: const TextStyle(fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(
                      tab.$2,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: isActive ? Colors.white : AppTheme.textHint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ACTIVE SECTION CONTENT
  // ══════════════════════════════════════════════════════════════
  Widget _buildActiveSection(
    Color accent,
    Color accentDark,
    _Frame fr,
    _BadgeDef bd, {
    required bool isDesktop,
  }) {
    switch (_activeTab) {
      case 0:
        return _emojiSection(accent, accentDark, isDesktop);
      case 1:
        return _colorSection(accent, accentDark, isDesktop);
      case 2:
        return _frameSection(accent, accentDark, isDesktop);
      case 3:
        return _badgeSection(accent, accentDark, isDesktop);
      case 4:
        return _identitySection(accent, accentDark, isDesktop);
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Emoji section ─────────────────────────────────────────
  Widget _emojiSection(Color accent, Color accentDark, bool isDesktop) {
    final emojis = _kEmojiCategories[_emojiCat] ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          '😊',
          'Pilih Avatar Emoji',
          'Emoji yang mewakilimu',
          accent,
          accentDark,
        ),
        const SizedBox(height: 14),

        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: _kEmojiCategories.keys.map((cat) {
              final sel = cat == _emojiCat;
              final dark = _darken(accent, 0.18);
              return GestureDetector(
                onTap: () => setState(() => _emojiCat = cat),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: sel
                        ? LinearGradient(colors: [accent, dark])
                        : null,
                    color: sel ? null : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: sel ? accentDark : AppTheme.border,
                    ),
                    boxShadow: sel
                        ? [
                            BoxShadow(
                              color: dark.withValues(alpha: 0.40),
                              blurRadius: 0,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: sel ? Colors.white : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: _darken(accent, 0.18).withValues(alpha: 0.12),
                blurRadius: 0,
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: accent.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: GridView.count(
            crossAxisCount: isDesktop ? 12 : 8,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 6,
            mainAxisSpacing: 6,
            children: emojis.map((em) {
              final sel = em == _emoji;
              return GestureDetector(
                onTap: () {
                  setState(() => _emoji = em);
                  _check();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  decoration: BoxDecoration(
                    color: sel
                        ? accent.withValues(alpha: 0.12)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: sel ? accent : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(em, style: TextStyle(fontSize: sel ? 26 : 22)),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ── Color section ─────────────────────────────────────────
  Widget _colorSection(Color accent, Color accentDark, bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          '🎨',
          'Pilih Warna Avatar',
          'Warna identitas karaktermu',
          accent,
          accentDark,
        ),
        const SizedBox(height: 16),

        ..._kColorGroups.entries.map((entry) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.shadow.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 3,
                      height: 16,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [accent, accentDark],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      entry.key.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textSecondary,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: entry.value.map((hex) {
                  final sel = hex == _color;
                  final col = _c(hex);
                  final colDark = _darken(col, 0.18);
                  return GestureDetector(
                    onTap: () {
                      setState(() => _color = hex);
                      _check();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      width: isDesktop ? 52 : 44,
                      height: isDesktop ? 52 : 44,
                      decoration: BoxDecoration(
                        color: col,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: sel ? Colors.white : Colors.transparent,
                          width: 3,
                        ),
                        boxShadow: sel
                            ? [
                                BoxShadow(
                                  color: colDark.withValues(alpha: 0.55),
                                  blurRadius: 0,
                                  offset: const Offset(0, 3),
                                ),
                                BoxShadow(
                                  color: col.withValues(alpha: 0.35),
                                  blurRadius: 8,
                                ),
                              ]
                            : [
                                BoxShadow(
                                  color: colDark.withValues(alpha: 0.25),
                                  blurRadius: 4,
                                ),
                              ],
                      ),
                      child: sel
                          ? Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: isDesktop ? 22 : 18,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
            ],
          );
        }),
      ],
    );
  }

  // ── Frame section ─────────────────────────────────────────
  Widget _frameSection(Color accent, Color accentDark, bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          '🖼️',
          'Bingkai Avatar',
          'Gaya border foto profilmu',
          accent,
          accentDark,
        ),
        const SizedBox(height: 16),

        GridView.count(
          crossAxisCount: isDesktop ? 6 : 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.85,
          children: kFrames.map((fr) {
            final sel = fr.id == _frameId;
            return GestureDetector(
              onTap: () {
                setState(() => _frameId = fr.id);
                _check();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 130),
                decoration: BoxDecoration(
                  color: sel ? accent.withValues(alpha: 0.08) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: sel ? accent : AppTheme.border,
                    width: sel ? 2 : 1,
                  ),
                  boxShadow: sel
                      ? [
                          BoxShadow(
                            color: accentDark.withValues(alpha: 0.35),
                            blurRadius: 0,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: AppTheme.shadow.withValues(alpha: 0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ProfileFramedAvatar(
                      emoji: _emoji,
                      color: accent,
                      frame: fr,
                      size: isDesktop ? 54 : 46,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      fr.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: sel ? accent : AppTheme.textHint,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Badge section ─────────────────────────────────────────
  Widget _badgeSection(Color accent, Color accentDark, bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          '🏅',
          'Julukan',
          'Gelar yang kamu tampilkan ke orang lain',
          accent,
          accentDark,
        ),
        const SizedBox(height: 16),

        GridView.count(
          crossAxisCount: isDesktop ? 3 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.8,
          children: kBadges.map((bd) {
            final sel = bd.id == _badgeId;
            final bdDark = _darken(bd.color, 0.18);
            return GestureDetector(
              onTap: () {
                setState(() => _badgeId = bd.id);
                _check();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: sel ? bd.color.withValues(alpha: 0.08) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: sel ? bd.color : AppTheme.border,
                    width: sel ? 1.5 : 1,
                  ),
                  boxShadow: sel
                      ? [
                          BoxShadow(
                            color: bdDark.withValues(alpha: 0.35),
                            blurRadius: 0,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: AppTheme.shadow.withValues(alpha: 0.04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Row(
                  children: [
                    Text(bd.emoji, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bd.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: sel ? bd.color : AppTheme.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    if (sel)
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: bd.color,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Identity section ──────────────────────────────────────
  Widget _identitySection(Color accent, Color accentDark, bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          '✏️',
          'Identitas',
          'Nama dan tagline profilmu',
          accent,
          accentDark,
        ),
        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: accentDark.withValues(alpha: 0.12),
                blurRadius: 0,
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: accent.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _fieldLabel('NAMA TAMPILAN'),
              _field(
                ctrl: _name,
                hint: 'Nama kamu...',
                max: 24,
                accent: accent,
                accentDark: accentDark,
              ),
              const SizedBox(height: 20),
              _fieldLabel('TAGLINE'),
              _field(
                ctrl: _tagline,
                hint: 'Kata-kata andalanmu... (opsional)',
                max: 40,
                accent: accent,
                accentDark: accentDark,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Section header widget ─────────────────────────────────
  Widget _sectionHeader(
    String icon,
    String title,
    String subtitle,
    Color accent,
    Color accentDark,
  ) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accent, accentDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: accentDark.withValues(alpha: 0.45),
                blurRadius: 0,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Text(icon, style: const TextStyle(fontSize: 24)),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textHint,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
        color: AppTheme.textHint,
      ),
    ),
  );

  Widget _field({
    required TextEditingController ctrl,
    required String hint,
    required int max,
    required Color accent,
    required Color accentDark,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: ListenableBuilder(
        listenable: ctrl,
        builder: (_, __) => TextField(
          controller: ctrl,
          maxLength: max,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: AppTheme.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w400,
            ),
            counterText: '${ctrl.text.length}/$max',
            counterStyle: const TextStyle(
              fontSize: 11,
              color: AppTheme.textMuted,
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // SAVE BARS
  // ══════════════════════════════════════════════════════════════

  Widget _buildSaveBarMobile(Color accent, Color accentDark) {
    final lighter = _lighten(accent, 0.08);
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppTheme.shadow.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: _dirty
              ? LinearGradient(
                  colors: [lighter, accent, accentDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: _dirty ? null : AppTheme.disabled,
          borderRadius: BorderRadius.circular(18),
          boxShadow: _dirty
              ? [
                  BoxShadow(
                    color: accentDark.withValues(alpha: 0.55),
                    blurRadius: 0,
                    offset: const Offset(0, 5),
                  ),
                  BoxShadow(
                    color: accent.withValues(alpha: 0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: TextButton(
          onPressed: (_dirty && !_saving) ? _save : null,
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: _saving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _dirty ? Icons.check_circle_rounded : Icons.block_rounded,
                      size: 18,
                      color: _dirty ? Colors.white : AppTheme.disabledText,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _dirty ? 'Simpan Perubahan 🎉' : 'Tidak ada perubahan',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: _dirty ? Colors.white : AppTheme.disabledText,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildSaveBarDesktop(Color accent, Color accentDark) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      decoration: BoxDecoration(
        color: _dirty ? Colors.white : Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        boxShadow: _dirty
            ? [
                BoxShadow(
                  color: accentDark.withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: TextButton(
        onPressed: (_dirty && !_saving) ? _save : null,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _saving
            ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 3.0,
                  color: accentDark,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _dirty ? Icons.check_circle_rounded : Icons.block_rounded,
                    size: 20,
                    color: _dirty
                        ? accentDark
                        : Colors.white.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _dirty ? 'Simpan Perubahan' : 'Belum Ada Perubahan',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: _dirty
                          ? accentDark
                          : Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// ProfileFramedAvatar (reusable)
// ══════════════════════════════════════════════════════════════
class ProfileFramedAvatar extends StatelessWidget {
  final String emoji;
  final Color color;
  final _Frame frame;
  final double size;
  const ProfileFramedAvatar({
    super.key,
    required this.emoji,
    required this.color,
    required this.frame,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final inner = _inner(size - frame.w * 2 - 4);

    if (frame.id == 'double') {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: frame.colors[0], width: frame.w),
            ),
            child: Center(
              child: Container(
                width: size - 7,
                height: size - 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: frame.colors[0].withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: Center(child: inner),
              ),
            ),
          ),
        ),
      );
    }

    if (frame.dashed) {
      return CustomPaint(
        painter: _DashedPainter(frame.colors[0], frame.w),
        child: SizedBox(
          width: size,
          height: size,
          child: Center(child: inner),
        ),
      );
    }

    if (frame.gradient && frame.colors.length >= 2) {
      return CustomPaint(
        painter: _GradPainter(frame.colors, frame.w),
        child: SizedBox(
          width: size,
          height: size,
          child: Center(child: inner),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: frame.colors[0], width: frame.w),
      ),
      child: Center(child: inner),
    );
  }

  Widget _inner(double s) => Container(
    width: s,
    height: s,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.13),
      shape: BoxShape.circle,
    ),
    child: Center(
      child: Text(emoji, style: TextStyle(fontSize: s * 0.48)),
    ),
  );
}

class _GradPainter extends CustomPainter {
  final List<Color> colors;
  final double w;
  const _GradPainter(this.colors, this.w);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()
      ..shader = SweepGradient(colors: colors).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width / 2 - w / 2,
      paint,
    );
  }

  @override
  bool shouldRepaint(_GradPainter o) => o.colors != colors || o.w != w;
}

class _DashedPainter extends CustomPainter {
  final Color color;
  final double w;
  const _DashedPainter(this.color, this.w);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = size.width / 2 - w / 2;
    const dashCount = 20;
    const gapFraction = 0.4;
    const dashAngle = (2 * 3.14159265) / dashCount;
    for (int i = 0; i < dashCount; i++) {
      final startAngle = i * dashAngle;
      final endAngle = startAngle + dashAngle * (1 - gapFraction);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: radius),
        startAngle,
        endAngle - startAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedPainter o) => o.color != color || o.w != w;
}

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.07);
    const gap = 18.0;
    for (double x = 0; x < size.width + gap; x += gap) {
      for (double y = 0; y < size.height + gap; y += gap) {
        canvas.drawCircle(Offset(x, y), 1.4, p);
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
