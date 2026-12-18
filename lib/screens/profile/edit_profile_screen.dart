import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/user_profile.dart';
import '../../services/profile_repository.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';
import 'package:guessinchat/widgets/game_art.dart';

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
class ProfileFrameStyle {
  final String id, label, icon;
  final List<Color> colors;
  final bool gradient;
  final double w;
  final bool dashed;
  const ProfileFrameStyle(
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
  ProfileFrameStyle('none', 'Polos', '⬜', [AppTheme.border], w: 2),
  ProfileFrameStyle('classic', 'Klasik', '🔵', [AppTheme.primary]),
  ProfileFrameStyle('bold', 'Tebal', '⚫', [AppTheme.textDark], w: 5),
  ProfileFrameStyle(
    'fire',
    'Api',
    '🔥',
    [AppTheme.error, AppTheme.orangeLight],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'ocean',
    'Laut',
    '🌊',
    [AppTheme.sky, AppTheme.cyan],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'forest',
    'Hutan',
    '🌿',
    [AppTheme.emerald, AppTheme.success],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'galaxy',
    'Galaksi',
    '🌌',
    [AppTheme.primaryDark, AppTheme.primaryLight, AppTheme.cyan],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'gold',
    'Emas',
    '🏆',
    [AppTheme.warningAmber, AppTheme.warning],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'neon',
    'Neon',
    '⚡',
    [AppTheme.error, AppTheme.primaryDark],
    gradient: true,
    w: 5,
  ),
  ProfileFrameStyle(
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
  ProfileFrameStyle(
    'pink',
    'Sakura',
    '🌸',
    [AppTheme.pink, AppTheme.orangeLight],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'aurora',
    'Aurora',
    '🌌',
    [AppTheme.purple, AppTheme.sky, AppTheme.emerald],
    gradient: true,
    w: 5,
  ),
  ProfileFrameStyle(
    'sunset',
    'Senja',
    '🌅',
    [AppTheme.error, AppTheme.warningAmber, AppTheme.orange],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'ice',
    'Es',
    '❄️',
    [AppTheme.cyan, Colors.white, AppTheme.sky],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'rose',
    'Mawar',
    '🌹',
    [AppTheme.error, AppTheme.pink],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'earth',
    'Bumi',
    '🌍',
    [AppTheme.success, AppTheme.emerald, AppTheme.sky],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle('dark', 'Gelap', '🌑', [AppTheme.textDark], w: 4),
  ProfileFrameStyle('double', 'Ganda', '⭕', [AppTheme.primary], w: 2),
  ProfileFrameStyle('dashed', 'Putus', '〰️', [AppTheme.primary], dashed: true, w: 3),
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

ProfileFrameStyle _frame(String id) =>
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

  Future<void> _save() async {
    if (_saving) return;
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) {
      _snack('Sesi tidak ditemukan.');
      return;
    }
    final name = _name.text.trim();
    if (name.length < 2) {
      _snack(name.isEmpty ? 'Nama tidak boleh kosong!' : 'Nama minimal 2 karakter.');
      return;
    }
    // Capture one consistent draft before any asynchronous work starts.
    final emoji = _emoji, color = _color, frame = _frameId, badge = _badgeId;
    final tagline = _tagline.text.trim();
    setState(() => _saving = true);
    try {
      final saved = await ProfileRepository(_sb).save(
        userId: uid,
        displayName: name,
        avatarEmoji: emoji,
        avatarColor: color,
        tagline: tagline,
        avatarFrame: frame,
        badgeId: badge,
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _dirty = false;
      });
      widget.onProfileSaved?.call(saved);
      _snack('Profil disimpan!');
      await Future.delayed(const Duration(milliseconds: 700));
      if (mounted) Navigator.pop(context, saved);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(
        error is ProfileSaveException
            ? error.message
            : 'Gagal menyimpan profil. Coba lagi.',
      );
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: EmojiText(msg, style: WD.typed(size: 13, color: WD.paperLight)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: WD.wood,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: const BorderSide(color: WD.edge),
        ),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // BUILD — "Formulir Perubahan Berkas" bergaya War Diary
  // ══════════════════════════════════════════════════════════════
  static const _tabLabels = ['Avatar', 'Warna', 'Bingkai', 'Julukan', 'Nama'];
  static const _tabIcons = [
    Icons.emoji_emotions_rounded,
    Icons.palette_rounded,
    Icons.filter_frames_rounded,
    Icons.military_tech_rounded,
    Icons.edit_note_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final accent = _c(_color);
    final fr = _frame(_frameId);
    final bd = _badge(_badgeId);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: WD.wood,
        resizeToAvoidBottomInset: true,
        body: WoodBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final wide = box.maxWidth >= _kDesktopBreakpoint;
                return AbsorbPointer(
                  absorbing: _saving,
                  child: wide
                      ? _buildWide(accent, fr, bd)
                      : _buildNarrow(accent, fr, bd),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // ── Mobile: pratinjau → tab → isi → simpan ───────────────────
  Widget _buildNarrow(Color accent, ProfileFrameStyle fr, _BadgeDef bd) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: _buildTopBar(),
        ),
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
            child: Column(
              children: [
                _buildPreview(accent, fr, bd, compact: true),
                const SizedBox(height: 18),
                FolderTabBar(
                  labels: _tabLabels,
                  icons: _tabIcons,
                  selectedIndex: _activeTab,
                  onSelected: (i) => setState(() => _activeTab = i),
                ),
                _buildSheetBody(accent, isDesktop: false),
              ],
            ),
          ),
        ),
        _buildSaveBar(),
      ],
    );
  }

  // ── Desktop: pratinjau di kiri, tab + isi di kanan ───────────
  Widget _buildWide(Color accent, ProfileFrameStyle fr, _BadgeDef bd) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 16, 32, 20),
          child: Column(
            children: [
              _buildTopBar(),
              const SizedBox(height: 16),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 340,
                      child: SingleChildScrollView(
                        child: _buildPreview(accent, fr, bd, compact: false),
                      ),
                    ),
                    const SizedBox(width: 28),
                    Expanded(
                      child: Column(
                        children: [
                          FolderTabBar(
                            labels: _tabLabels,
                            icons: _tabIcons,
                            selectedIndex: _activeTab,
                            onSelected: (i) => setState(() => _activeTab = i),
                          ),
                          Expanded(
                            child: SingleChildScrollView(
                              keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                              child: _buildSheetBody(accent, isDesktop: true),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _buildSaveBar(),
            ],
          ),
        ),
      ),
    );
  }

  // ── Bilah atas ───────────────────────────────────────────────
  Widget _buildTopBar() => Row(
    children: [
      Semantics(
        button: true,
        label: 'Batal',
        child: Material(
          color: WD.paperLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
            side: const BorderSide(color: WD.edge, width: 1.2),
          ),
          child: InkWell(
            onTap: _saving ? null : () => Navigator.maybePop(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppIcon(
                      Icons.arrow_back_rounded,
                      size: 20,
                      color: WD.ink,
                    ),
                    const SizedBox(width: 8),
                    Text('Batal', style: WD.heading(size: 17)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          'EDIT PROFIL',
          textAlign: TextAlign.end,
          style: WD.typed(size: 12, color: WD.paperDark),
        ),
      ),
    ],
  );

  // ── Pratinjau langsung (foto + nama + stempel) ───────────────
  Widget _buildPreview(
      Color accent,
      ProfileFrameStyle fr,
      _BadgeDef bd, {
        required bool compact,
      }) {
    final avatarSize = compact ? 84.0 : 112.0;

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
          color: accent.withValues(alpha: 0.16),
          child: ProfileFramedAvatar(
            emoji: _emoji,
            color: accent,
            frame: fr,
            size: avatarSize,
          ),
        ),
      ),
    );

    final info = Column(
      crossAxisAlignment:
      compact ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Text('Pratinjau profil', style: WD.typed(size: 11, color: WD.textMuted)),
        ListenableBuilder(
          listenable: Listenable.merge([_name, _tagline]),
          builder: (_, _) => Column(
            crossAxisAlignment:
            compact ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              Text(
                _name.text.trim().isEmpty ? 'Pemain Baru' : _name.text.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: compact ? TextAlign.start : TextAlign.center,
                style: WD.hand(size: compact ? 28 : 34),
              ),
              if (_tagline.text.trim().isNotEmpty)
                Text(
                  '“${_tagline.text.trim()}”',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: compact ? TextAlign.start : TextAlign.center,
                  style: WD.typed(size: 12.5),
                ),
            ],
          ),
        ),
        if (bd.id != 'none') ...[
          const SizedBox(height: 10),
          _Stamp(label: '${bd.emoji} ${bd.label}', color: WD.brickDark),
        ],
        if (_dirty) ...[
          const SizedBox(height: 10),
          Text(
            'Ada perubahan belum disimpan',
            style: WD.hand(size: 18, color: WD.brickDark),
          ),
        ],
      ],
    );
    return PaperPanel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      child: compact
          ? Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          photo,
          const SizedBox(width: 18),
          Expanded(child: info),
        ],
      )
          : Column(children: [photo, const SizedBox(height: 20), info]),
    );
  }

  // ── Badan lembar: kertas di bawah tab ────────────────────────
  Widget _buildSheetBody(Color accent, {required bool isDesktop}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
      decoration: BoxDecoration(
        color: WD.paper,
        border: Border.all(color: WD.edge, width: 1.5),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        child: KeyedSubtree(
          key: ValueKey(_activeTab),
          child: _buildActiveSection(accent, isDesktop: isDesktop),
        ),
      ),
    );
  }

  Widget _buildActiveSection(Color accent, {required bool isDesktop}) {
    switch (_activeTab) {
      case 0:
        return _emojiSection(isDesktop);
      case 1:
        return _colorSection(isDesktop);
      case 2:
        return _frameSection(accent, isDesktop);
      case 3:
        return _badgeSection(isDesktop);
      case 4:
        return _identitySection();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _sectionHeader(String title, String subtitle) => Column(
    children: [
      SectionHeading(title),
      const SizedBox(height: 6),
      EmojiText(
        subtitle,
        textAlign: TextAlign.center,
        style: WD.typed(size: 12, color: WD.textMuted),
      ),
      const SizedBox(height: 16),
    ],
  );

  /// Tile pilihan: strip kertas; terpilih → tint hijau + garis sageDark.
  BoxDecoration _tileDecoration(bool selected) => BoxDecoration(
    color: selected ? const Color(0xFFCEF8EB) : WD.paperLight,
    borderRadius: BorderRadius.circular(13),
    border: Border.all(
      color: selected ? WD.sageDark : WD.edge,
      width: selected ? 2 : 1.2,
    ),
  );

  // ── Emoji ────────────────────────────────────────────────────
  Widget _emojiSection(bool isDesktop) {
    final emojis = _kEmojiCategories[_emojiCat] ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Pilih Avatar', 'Emoji yang mewakilimu'),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: _kEmojiCategories.keys.map((cat) {
              final sel = cat == _emojiCat;
              return GestureDetector(
                onTap: () => setState(() => _emojiCat = cat),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: _tileDecoration(sel),
                  alignment: Alignment.center,
                  child: EmojiText(cat, style: WD.heading(size: 15)),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        const DottedDivider(),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: isDesktop ? 12 : 7,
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
                  color: sel ? WD.paperLight : Colors.transparent,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: sel ? WD.ink : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: EmojiArt(em, size: sel ? 26 : 22),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Warna ────────────────────────────────────────────────────
  Widget _colorSection(bool isDesktop) {
    final size = isDesktop ? 48.0 : 42.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Warna Avatar', 'Warna identitas karaktermu'),
        for (final entry in _kColorGroups.entries) ...[
          Text(
            entry.key.toUpperCase(),
            style: WD.typed(size: 11, color: WD.textMuted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: entry.value.map((hex) {
              final sel = hex == _color;
              return GestureDetector(
                onTap: () {
                  setState(() => _color = hex);
                  _check();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: _c(hex),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: sel ? WD.text : WD.edge.withValues(alpha: 0.6),
                      width: sel ? 3 : 1,
                    ),
                  ),
                  child: sel
                      ? const AppIcon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 20,
                  )
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const DottedDivider(),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  // ── Bingkai ──────────────────────────────────────────────────
  Widget _frameSection(Color accent, bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Bingkai Foto', 'Gaya tepi foto profilmu'),
        GridView.count(
          crossAxisCount: isDesktop ? 6 : 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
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
                decoration: _tileDecoration(sel),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ProfileFramedAvatar(
                      emoji: _emoji,
                      color: accent,
                      frame: fr,
                      size: isDesktop ? 54 : 46,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      fr.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: WD.heading(
                        size: 14,
                        color: sel ? WD.ink : WD.textMuted,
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

  // ── Julukan ──────────────────────────────────────────────────
  Widget _badgeSection(bool isDesktop) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Julukan', 'Gelar yang tampil di profilmu'),
        GridView.count(
          crossAxisCount: isDesktop ? 3 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 2.9,
          children: kBadges.map((bd) {
            final sel = bd.id == _badgeId;
            return GestureDetector(
              onTap: () {
                setState(() => _badgeId = bd.id);
                _check();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: _tileDecoration(sel),
                child: Row(
                  children: [
                    EmojiArt(bd.emoji, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bd.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WD.heading(size: 16),
                      ),
                    ),
                    if (sel)
                      const AppIcon(
                        Icons.check_rounded,
                        size: 18,
                        color: WD.sageDark,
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

  // ── Nama & tagline ───────────────────────────────────────────
  Widget _identitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Nama & Moto', 'Isi seperti mengisi formulir'),
        _fieldLabel('Nama tampilan'),
        _field(ctrl: _name, hint: 'Nama kamu…', max: 24),
        const SizedBox(height: 22),
        _fieldLabel('Moto (opsional)'),
        _field(ctrl: _tagline, hint: 'Kata-kata andalanmu…', max: 40),
      ],
    );
  }

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 6),
    child: Text(
      text.toUpperCase(),
      style: WD.typed(size: 11, color: WD.textMuted),
    ),
  );

  Widget _field({
    required TextEditingController ctrl,
    required String hint,
    required int max,
  }) {
    return ListenableBuilder(
      listenable: ctrl,
      builder: (_, _) => TextField(
        key: ValueKey(
          ctrl == _name ? 'profile-name-input' : 'profile-tagline-input',
        ),
        controller: ctrl,
        maxLength: max,
        style: WD.hand(size: 26),
        cursorColor: WD.ink,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: WD.hand(size: 24, color: WD.textMuted.withValues(alpha: 0.6)),
          counterText: '${ctrl.text.length}/$max',
          counterStyle: WD.typed(size: 11, color: WD.textMuted),
          filled: true,
          fillColor: WD.paperLight,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: WD.edge, width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: WD.edge, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: WD.ink, width: 2),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // BILAH SIMPAN — tombol sapuan kuas
  // ══════════════════════════════════════════════════════════════
  Widget _buildSaveBar() => Padding(
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        BrushButton(
          label: _saving ? 'Menyimpan…' : 'Simpan profil',
          icon: _saving ? null : Icons.check_rounded,
          onPressed: (_dirty && !_saving) ? _save : null,
        ),
      ],
    ),
  );
}

/// Stempel karet miring untuk pratinjau julukan.
class _Stamp extends StatelessWidget {
  const _Stamp({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -0.04,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.85), width: 2),
        borderRadius: BorderRadius.circular(13),
      ),
      child: EmojiText(
        label.toUpperCase(),
        style: WD.heading(
          size: 14,
          color: color.withValues(alpha: 0.9),
          weight: FontWeight.w800,
        ).copyWith(letterSpacing: 1.3),
      ),
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// ProfileFramedAvatar (reusable)
// ══════════════════════════════════════════════════════════════
class ProfileFramedAvatar extends StatelessWidget {
  final String emoji;
  final Color color;
  final ProfileFrameStyle frame;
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
    child: Center(child: EmojiArt(emoji, size: s * 0.48)),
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