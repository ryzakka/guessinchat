import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/user_profile.dart';
import '../../services/profile_repository.dart';
import 'package:guessinchat/app_theme.dart';

import '../../theme/arcade.dart';
import '../../theme/arcade_motion.dart';
import '../../widgets/galaxy_crew.dart';
import '../../widgets/profile_avatar.dart';
export '../../widgets/profile_avatar.dart';

// ── Emoji categories ──────────────────────────────────────────
const _kEmojiCategories = <String, List<String>>{
  '🙂 Ekspresi': ['😎', '😄', '😇', '🥰', '😂', '😴', '😜', '🥳', '🤩', '😺'],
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
    '#6750A4',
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

class _State extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _tagline;

  late String _emoji, _color, _frameId, _badgeId;
  bool _dirty = false, _saving = false;

  // Active section tab (0=emoji, 1=warna, 2=bingkai, 3=julukan, 4=identitas)
  int _activeTab = 0;

  // Emoji category
  String _emojiCat = _kEmojiCategories.keys.first;

  bool _classic = false;
  static const _samples = [
    CrewMood.correct,
    CrewMood.wrong,
    CrewMood.hurry,
    CrewMood.timeout,
    CrewMood.streak,
    CrewMood.winner,
    CrewMood.typing,
    CrewMood.sent,
    CrewMood.laugh,
    CrewMood.loved,
  ];
  int _sampleIndex = 0;
  CrewMood _sample = CrewMood.idle;
  Timer? _sampleTimer;

  void _tryExpression() {
    _sampleTimer?.cancel();
    setState(() {
      _sample = _samples[_sampleIndex];
      _sampleIndex = (_sampleIndex + 1) % _samples.length;
    });
    _sampleTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _sample = CrewMood.idle);
    });
  }

  final _random = math.Random();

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

    for (final group in _kEmojiCategories.entries) {
      if (group.value.contains(_emoji)) {
        _emojiCat = group.key;
        break;
      }
    }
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
    setState(() => _dirty = d);
  }

  @override
  void dispose() {
    _sampleTimer?.cancel();
    _name.dispose();
    _tagline.dispose();

    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final db = Supabase.instance.client;
    final uid = db.auth.currentUser?.id;
    if (uid == null) {
      _snack('Sesi tidak ditemukan.');
      return;
    }
    final name = _name.text.trim();
    if (name.characters.length < 2) {
      _snack(
        name.isEmpty ? 'Nama tidak boleh kosong!' : 'Nama minimal 2 karakter.',
      );
      return;
    }
    // Capture one consistent draft before any asynchronous work starts.
    final emoji = _emoji, color = _color, frame = _frameId, badge = _badgeId;
    final tagline = _tagline.text.trim();
    setState(() => _saving = true);
    try {
      final saved = await ProfileRepository(db).save(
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
      Navigator.pop(context, saved);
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg, style: const TextStyle(color: Colors.white)),
          backgroundColor: Arcade.plum,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  static const sections = [
    ('Avatar', Icons.face_rounded),
    ('Warna', Icons.palette_rounded),
    ('Bingkai', Icons.filter_tilt_shift_rounded),
    ('Julukan', Icons.workspace_premium_rounded),
    ('Nama', Icons.edit_rounded),
  ];

  void _shuffle() {
    final next = Crew.values.where((c) => c.id != _emoji).toList();
    final colors = _kColorGroups.values.expand((group) => group).toList();
    _emoji = next[_random.nextInt(next.length)].id;
    _color = colors[_random.nextInt(colors.length)];
    _frameId = kFrames[_random.nextInt(kFrames.length)].id;
    _classic = false;
    _check();
  }

  void _reset() {
    final p = widget.profile;
    _emoji = p.avatarEmoji;
    _color = p.avatarColor;
    _frameId = p.avatarFrame;
    _badgeId = p.badgeId;
    _name.text = p.displayName;
    _tagline.text = p.tagline;
    _check();
  }

  Future<void> _back() async {
    if (_saving) return;
    if (_dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Arcade.plum,
          title: Text('Buang perubahan?', style: Arcade.title(22)),
          content: const Text(
            'Profilmu akan tetap seperti semula.',
            style: TextStyle(color: Arcade.ice),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(
                'Lanjut edit',
                style: TextStyle(color: Arcade.mint),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Buang'),
            ),
          ],
        ),
      );
      if (!mounted || discard != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Arcade.night,
          body: Sky(
            child: SafeArea(
              child: AbsorbPointer(
                absorbing: _saving,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 1130,
                      maxHeight: 900,
                    ),
                    child: LayoutBuilder(
                      builder: (_, bounds) {
                        final wide =
                            bounds.maxWidth >= 850 && bounds.maxHeight >= 535;
                        final short = bounds.maxHeight < 500;
                        final tiny =
                            bounds.maxHeight < 335 &&
                            MediaQuery.viewInsetsOf(context).bottom > 0;
                        return Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: wide ? 24 : 10,
                            vertical: short ? 0 : 8,
                          ),
                          child: Column(
                            children: [
                              if (!tiny)
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: 'Kembali',
                                      onPressed: _back,
                                      icon: const Icon(
                                        Icons.arrow_back_rounded,
                                        color: Colors.white,
                                      ),
                                    ),
                                    if (short)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 8,
                                        ),
                                        child: ProfileFramedAvatar(
                                          emoji: _emoji,
                                          color: profileColor(_color),
                                          frame: profileFrame(_frameId),
                                          size: 42,
                                        ),
                                      ),
                                    Expanded(
                                      child: Text(
                                        'Studio profil',
                                        style: Arcade.title(wide ? 30 : 23),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Kembalikan profil awal',
                                      onPressed: _dirty ? _reset : null,
                                      disabledColor: Arcade.edge,
                                      color: Arcade.ice,
                                      icon: const Icon(
                                        Icons.restart_alt_rounded,
                                      ),
                                    ),
                                    IconButton.filled(
                                      tooltip: 'Acak tampilan',
                                      onPressed: _shuffle,
                                      style: IconButton.styleFrom(
                                        backgroundColor: Arcade.violet,
                                        foregroundColor: Colors.white,
                                      ),
                                      icon: const Icon(Icons.casino_rounded),
                                    ),
                                  ],
                                ),
                              if (!short) SizedBox(height: wide ? 20 : 10),
                              Expanded(
                                child: wide
                                    ? Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            flex: 4,
                                            child: Column(
                                              children: [
                                                Expanded(
                                                  child: Container(
                                                    width: double.infinity,
                                                    decoration: Arcade.stage(
                                                      rim: Arcade.lilac,
                                                    ),
                                                    child: Center(
                                                      child:
                                                          SingleChildScrollView(
                                                            child: _preview(
                                                              true,
                                                              false,
                                                            ),
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                                _saveBar(),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 20),
                                          Expanded(
                                            flex: 7,
                                            child: _panel(false),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        children: [
                                          if (!short) ...[
                                            _preview(
                                              false,
                                              bounds.maxHeight < 690,
                                            ),
                                            const SizedBox(height: 12),
                                          ],
                                          Expanded(child: _panel(tiny)),
                                          if (!tiny) _saveBar(),
                                        ],
                                      ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _preview(bool wide, bool compact) {
    final crew = Crew.find(_emoji);
    final color = profileColor(_color);
    final title = _badge(_badgeId);
    final name = _name.text.trim();
    final side = wide
        ? 190.0
        : compact
        ? 68.0
        : 104.0;
    final picture = Hovering(
      distance: wide ? 5 : 2,
      child: StarAura(
        tint: Color.lerp(color, Colors.white, .45)!,
        child: Padding(
          padding: EdgeInsets.all(wide ? 24 : 6),
          child: AnimatedSwitcher(
            duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 230,
            ),
            child: ProfileFramedAvatar(
              key: ValueKey((_emoji, _color, _frameId)),
              mood: _sample,
              emoji: _emoji,
              color: color,
              frame: profileFrame(_frameId),
              size: side,
            ),
          ),
        ),
      ),
    );
    final portrait = crew == null
        ? picture
        : Stack(
            children: [
              picture,
              Positioned(
                right: 0,
                bottom: 0,
                child: IconButton.filled(
                  tooltip: 'Coba ekspresi',
                  style: IconButton.styleFrom(
                    backgroundColor: Arcade.gold,
                    foregroundColor: Arcade.ink,
                    minimumSize: const Size.square(34),
                    padding: const EdgeInsets.all(7),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.emoji_emotions_rounded, size: 21),
                  onPressed: _tryExpression,
                ),
              ),
            ],
          );
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: wide
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          crew != null && _sample != CrewMood.idle
              ? _sample.label.toUpperCase()
              : crew == null
              ? 'AVATAR KLASIK'
              : '${crew.name} · ${crew.role}'.toUpperCase(),
          style: Arcade.title(
            compact ? 10 : 12,
            Arcade.mint,
          ).copyWith(letterSpacing: 1),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          name.isEmpty ? 'Pemain' : name,
          style: Arcade.title(
            wide
                ? 34
                : compact
                ? 21
                : 27,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (title.id != 'none')
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  size: 18,
                  color: Arcade.gold,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    title.label,
                    style: Arcade.title(14, Arcade.gold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        if (_tagline.text.trim().isNotEmpty && !compact)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _tagline.text.trim(),
              style: const TextStyle(color: Arcade.ice, fontSize: 13),
              maxLines: wide ? 3 : 1,
              textAlign: wide ? TextAlign.center : TextAlign.start,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
    if (wide) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            portrait,
            const SizedBox(height: 22),
            details,
            const SizedBox(height: 28),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                _chip(
                  profileFrame(_frameId).label,
                  Icons.filter_tilt_shift_rounded,
                  false,
                  () => _tab(2),
                ),
                _chip(_color, Icons.palette_rounded, false, () => _tab(1)),
              ],
            ),
          ],
        ),
      );
    }
    return Container(
      decoration: Arcade.stage(rim: Arcade.lilac),
      padding: EdgeInsets.all(compact ? 8 : 14),
      child: Row(
        children: [
          portrait,
          const SizedBox(width: 14),
          Expanded(child: details),
        ],
      ),
    );
  }

  void _tab(int i) {
    FocusScope.of(context).unfocus();
    setState(() => _activeTab = i);
  }

  Widget _panel(bool tiny) {
    final content = SingleChildScrollView(
      key: ValueKey((_activeTab, _classic)),
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 18),
      child: switch (_activeTab) {
        0 => _avatars(),
        1 => _colors(),
        2 => _frames(),
        3 => _titles(),
        _ => _identity(),
      },
    );
    return Container(
      decoration: Arcade.stage(),
      child: Column(
        children: [
          if (!tiny)
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 6, 5, 0),
              child: Row(
                children: [
                  for (var i = 0; i < sections.length; i++)
                    Expanded(
                      child: Semantics(
                        selected: _activeTab == i,
                        button: true,
                        child: Material(
                          color: _activeTab == i
                              ? Arcade.gold
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _tab(i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 2,
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    sections[i].$2,
                                    color: _activeTab == i
                                        ? Arcade.ink
                                        : Arcade.lilac,
                                    size: 23,
                                  ),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      sections[i].$1,
                                      style: Arcade.title(
                                        12,
                                        _activeTab == i
                                            ? Arcade.ink
                                            : Arcade.ice,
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
                ],
              ),
            ),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _saveBar() => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 4),
    child: SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton.icon(
        key: const ValueKey('save-profile'),
        icon: Icon(
          _saving ? Icons.hourglass_top_rounded : Icons.check_circle_rounded,
        ),
        label: Text(_saving ? 'Menyimpan…' : 'Simpan profil'),
        style: FilledButton.styleFrom(
          textStyle: Arcade.title(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: Arcade.gold,
          foregroundColor: Arcade.ink,
          disabledBackgroundColor: const Color(0xff463a85),
          disabledForegroundColor: Arcade.ice,
        ),
        onPressed: _dirty && !_saving ? _save : null,
      ),
    ),
  );

  Widget _chip(
    String label,
    IconData icon,
    bool selected,
    VoidCallback onTap,
  ) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? Arcade.violet : Arcade.deep,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: selected ? Arcade.mint : Arcade.edge),
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? Icons.check_circle_rounded : icon,
                size: 17,
                color: selected ? Arcade.mint : Arcade.lilac,
              ),
              const SizedBox(width: 6),
              Flexible(child: Text(label, style: Arcade.title(13))),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _grid(List<Widget> items, {int columns = 4}) => LayoutBuilder(
    builder: (_, box) {
      final count = box.maxWidth < 300 && columns == 4 ? 3 : columns;
      final width = (box.maxWidth - 8 * (count - 1)) / count;
      return Wrap(
        spacing: 8,
        runSpacing: 10,
        children: [
          for (final child in items) SizedBox(width: width, child: child),
        ],
      );
    },
  );

  Widget _tile(
    String label,
    Widget art,
    bool selected,
    VoidCallback onTap, {
    Color tint = Arcade.violet,
  }) => Semantics(
    label: label,
    selected: selected,
    button: true,
    excludeSemantics: true,
    onTap: onTap,
    child: ArcadePress(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: Arcade.stage(
              top: Color.lerp(Arcade.plum, tint, selected ? .72 : .32)!,
              bottom: selected ? Arcade.violet : Arcade.deep,
              rim: selected ? Arcade.gold : Color.lerp(Arcade.edge, tint, .38)!,
              radius: 16,
              depth: 3,
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 9),
                  child: Column(
                    children: [
                      AspectRatio(aspectRatio: 1, child: Center(child: art)),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: Arcade.title(
                            14,
                            selected ? Arcade.gold : Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  const Positioned(
                    right: 2,
                    top: 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Arcade.ink,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: Arcade.gold,
                        size: 18,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _avatars() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _chip(
            'Kru galaksi',
            Icons.rocket_launch_rounded,
            !_classic,
            () => setState(() => _classic = false),
          ),
          _chip(
            'Emoji klasik',
            Icons.emoji_emotions_rounded,
            _classic,
            () => setState(() => _classic = true),
          ),
        ],
      ),
      const SizedBox(height: 16),
      if (!_classic) ...[
        _grid([
          for (final c in Crew.values)
            _tile(c.name, PlayerPortrait(c.id, size: 114), _emoji == c.id, () {
              _emoji = c.id;
              _check();
            }, tint: Color(c.base)),
        ]),
        const SizedBox(height: 22),
        Row(
          children: [
            Text('Gaya cepat', style: Arcade.title(17)),
            const SizedBox(width: 10),
            const Expanded(child: Divider(color: Arcade.edge)),
          ],
        ),
        const SizedBox(height: 10),
        _grid([
          for (final style in const [
            ('Orion', '#4338CA', 'galaxy'),
            ('Laguna', '#06B6D4', 'ocean'),
            ('Surya', '#F97316', 'gold'),
            ('Sakura', '#DB2777', 'pink'),
          ])
            _tile(
              style.$1,
              LayoutBuilder(
                builder: (_, box) => ProfileFramedAvatar(
                  emoji: _emoji,
                  color: profileColor(style.$2),
                  frame: profileFrame(style.$3),
                  size: box.maxWidth.clamp(0.0, 70.0),
                ),
              ),
              _color == style.$2 && _frameId == style.$3,
              () {
                _color = style.$2;
                _frameId = style.$3;
                _check();
              },
              tint: profileColor(style.$2),
            ),
        ]),
      ] else ...[
        DropdownButton<String>(
          isExpanded: true,
          dropdownColor: Arcade.plum,
          value: _emojiCat,
          style: Arcade.title(16),
          items: [
            for (final cat in _kEmojiCategories.keys)
              DropdownMenuItem(
                value: cat,
                child: Text(cat.split(' ').skip(1).join(' ')),
              ),
          ],
          onChanged: (cat) {
            if (cat != null) setState(() => _emojiCat = cat);
          },
        ),
        const SizedBox(height: 10),
        _grid([
          for (final id in _kEmojiCategories[_emojiCat]!)
            Semantics(
              selected: id == _emoji,
              button: true,
              child: Material(
                color: id == _emoji ? Arcade.violet : Arcade.deep,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () {
                    _emoji = id;
                    _check();
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 52,
                    child: Center(child: PlayerPortrait(id, size: 46)),
                  ),
                ),
              ),
            ),
        ], columns: 5),
      ],
    ],
  );

  Widget _colors() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final entry in _kColorGroups.entries) ...[
        Text(entry.key, style: Arcade.title(15, Arcade.ice)),
        const SizedBox(height: 8),
        _grid([
          for (final hex in entry.value)
            Semantics(
              label: 'Warna $hex',
              button: true,
              selected: hex == _color,
              child: Material(
                shape: CircleBorder(
                  side: BorderSide(
                    color: hex == _color ? Colors.white : Arcade.lilac,
                    width: hex == _color ? 3 : 1,
                  ),
                ),
                color: profileColor(hex),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    _color = hex;
                    _check();
                  },
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: hex == _color
                        ? const Icon(
                            Icons.check_circle,
                            color: Colors.white,
                            shadows: [Shadow(blurRadius: 5)],
                          )
                        : null,
                  ),
                ),
              ),
            ),
        ], columns: 7),
        const SizedBox(height: 16),
      ],
    ],
  );

  Widget _frames() => _grid([
    for (final frame in kFrames)
      _tile(
        frame.label,
        LayoutBuilder(
          builder: (_, box) => ProfileFramedAvatar(
            emoji: _emoji,
            color: profileColor(_color),
            frame: frame,
            size: box.maxWidth * .91,
          ),
        ),
        _frameId == frame.id,
        () {
          _frameId = frame.id;
          _check();
        },
        tint: frame.colors.first,
      ),
  ]);

  Widget _titles() => Wrap(
    spacing: 8,
    runSpacing: 10,
    children: [
      for (final badge in kBadges)
        _chip(
          badge.label,
          badge.id == 'none'
              ? Icons.block_rounded
              : Icons.workspace_premium_rounded,
          _badgeId == badge.id,
          () {
            _badgeId = badge.id;
            _check();
          },
        ),
    ],
  );

  Widget _identity() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _field('Nama tampilan', _name, 24),
      const SizedBox(height: 18),
      _field('Moto (opsional)', _tagline, 40),
    ],
  );
  Widget _field(
    String label,
    TextEditingController controller,
    int max,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Arcade.title(16, Arcade.ice)),
      const SizedBox(height: 8),
      TextField(
        key: ValueKey(
          controller == _name ? 'profile-name-input' : 'profile-tagline-input',
        ),
        controller: controller,
        maxLength: max,
        style: Arcade.title(18),
        cursorColor: Arcade.mint,
        textInputAction: controller == _name
            ? TextInputAction.next
            : TextInputAction.done,
        decoration: InputDecoration(
          filled: true,
          fillColor: Arcade.deep,
          hintText: controller == _name ? 'Nama pemain' : 'Kata-kata andalanmu',
          hintStyle: const TextStyle(color: Arcade.lilac),
          counterStyle: const TextStyle(color: Arcade.ice),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Arcade.edge),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Arcade.mint, width: 2),
          ),
        ),
      ),
    ],
  );
}
