// lib/widgets/create_room_sheet.dart
//
// CreateRoomSheet v13 — Quiz Arena Creator
//   • Desktop: Modal melayang di tengah dengan layout 2 kolom (Kiri: Preview, Kanan: Form)
//   • Mobile: Bottom sheet vertikal dengan animasi slide.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/room.dart';
import '../models/user_profile.dart';
import '../app_theme.dart';

const double _kDesktopBreakpoint = 960.0; // Titik batas layar Windows/Desktop

// ── Entry point ───────────────────────────────────────────────
Future<void> showCreateRoomSheet({
  required BuildContext context,
  required UserProfile profile,
  required void Function(
      String code,
      String name,
      String icon,
      String color, {
      bool isTournamentRoom,
      })
  onCreated,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    builder: (_) => CreateRoomSheet(profile: profile, onCreated: onCreated),
  );
}

// ══════════════════════════════════════════════════════════════
// DATA
// ══════════════════════════════════════════════════════════════

class _RoomIcon {
  final String emoji;
  final String label;
  const _RoomIcon(this.emoji, this.label);
}

const _kIcons = [
  _RoomIcon('🎮', 'Game'),
  _RoomIcon('🕹️', 'Joystick'),
  _RoomIcon('🎯', 'Target'),
  _RoomIcon('🏆', 'Piala'),
  _RoomIcon('🎲', 'Dadu'),
  _RoomIcon('🧠', 'Otak'),
  _RoomIcon('🔬', 'Sains'),
  _RoomIcon('💡', 'Ide'),
  _RoomIcon('🔭', 'Astronomi'),
  _RoomIcon('📐', 'Matematika'),
  _RoomIcon('🌊', 'Laut'),
  _RoomIcon('🌿', 'Alam'),
  _RoomIcon('🦁', 'Hewan'),
  _RoomIcon('🌋', 'Petualang'),
  _RoomIcon('🚀', 'Luar Angkasa'),
  _RoomIcon('🎵', 'Musik'),
  _RoomIcon('🎨', 'Seni'),
  _RoomIcon('🎬', 'Film'),
  _RoomIcon('📚', 'Buku'),
  _RoomIcon('🌍', 'Dunia'),
];

class _RoomColor {
  final String hex;
  final String label;
  final Color color;
  const _RoomColor(this.hex, this.label, this.color);
}

const _kColors = [
  _RoomColor('#2B9AA1', 'Teal', Color(0xFF2B9AA1)),
  _RoomColor('#0EA5E9', 'Biru', Color(0xFF0EA5E9)),
  _RoomColor('#6366F1', 'Indigo', Color(0xFF6366F1)),
  _RoomColor('#8B5CF6', 'Ungu', Color(0xFF8B5CF6)),
  _RoomColor('#EC4899', 'Pink', Color(0xFFEC4899)),
  _RoomColor('#14B8A6', 'Cyan', Color(0xFF14B8A6)),
  _RoomColor('#10B981', 'Hijau', Color(0xFF10B981)),
  _RoomColor('#22C55E', 'Lime', Color(0xFF22C55E)),
  _RoomColor('#F59E0B', 'Kuning', Color(0xFFF59E0B)),
  _RoomColor('#F97316', 'Oranye', Color(0xFFF97316)),
  _RoomColor('#EF4444', 'Merah', Color(0xFFEF4444)),
  _RoomColor('#64748B', 'Abu', Color(0xFF64748B)),
];

const _kCategories = [
  '🌍 Umum',
  '🔬 Sains',
  '🎬 Hiburan',
  '⚽ Olahraga',
  '🏛️ Sejarah',
  '🇮🇩 Indonesia',
  '🍔 Makanan',
  '🌿 Alam',
  '🎮 Game',
  '💻 Teknologi',
  '🎵 Musik',
  '📚 Sastra',
  '🧠 Logika',
  '🌏 Geografi',
  '🎨 Seni',
  '🚀 Luar Angkasa',
];

const _kConfetti = [
  _Dot(0.08, 0.05, 7.0, Color(0xFFFBBF24)),
  _Dot(0.88, 0.07, 5.5, Color(0xFFF472B6)),
  _Dot(0.72, 0.14, 4.5, Color(0xFF34D399)),
  _Dot(0.18, 0.20, 6.5, Color(0xFF60A5FA)),
  _Dot(0.95, 0.24, 4.5, Color(0xFFFBBF24)),
  _Dot(0.04, 0.38, 5.5, Color(0xFFA78BFA)),
  _Dot(0.82, 0.40, 7.5, Color(0xFFF472B6)),
  _Dot(0.55, 0.09, 4.5, Color(0xFF34D399)),
  _Dot(0.40, 0.32, 5.5, Color(0xFFFB923C)),
  _Dot(0.65, 0.44, 3.5, Color(0xFF60A5FA)),
  _Dot(0.30, 0.60, 4.5, Color(0xFFFBBF24)),
  _Dot(0.90, 0.55, 6.5, Color(0xFF34D399)),
  _Dot(0.12, 0.75, 5.5, Color(0xFFF472B6)),
  _Dot(0.70, 0.80, 4.5, Color(0xFFA78BFA)),
];

class _Dot {
  final double x, y, r;
  final Color c;
  const _Dot(this.x, this.y, this.r, this.c);
}

// ══════════════════════════════════════════════════════════════
// WIDGET UTAMA
// ══════════════════════════════════════════════════════════════

class CreateRoomSheet extends StatefulWidget {
  final UserProfile profile;
  final void Function(
      String code,
      String name,
      String icon,
      String color, {
      bool isTournamentRoom,
      })
  onCreated;
  const CreateRoomSheet({
    super.key,
    required this.profile,
    required this.onCreated,
  });

  @override
  State<CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends State<CreateRoomSheet>
    with TickerProviderStateMixin {
  final _db = Supabase.instance.client;
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();

  // Langkah: 0 = pilih tipe, 1 = isi detail
  int _step = 0;
  bool? _isTournament;

  bool _usePassword = false;
  bool _isCreating = false;
  bool _pwVisible = false;
  String _selIcon = '🎮';
  String _selColor = '#2B9AA1';
  String? _selCat;
  String _roomMood = 'casual';
  String _roomMode = 'regular';
  bool _powerupsEnabled = true;
  bool _spectatorsEnabled = true;

  late final AnimationController _dotCtrl;
  late final Animation<double> _dotAnim;
  late final AnimationController _slideCtrl;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _dotCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000),
    )..repeat(reverse: true);
    _dotAnim = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _dotCtrl, curve: Curves.easeInOut));

    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _dotCtrl.dispose();
    _slideCtrl.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  // ── Helpers ──────────────────────────────────────────────────
  Color get _accent {
    try {
      return Color(int.parse(_selColor.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppTheme.primary;
    }
  }

  Color get _darkAccent {
    final hsl = HSLColor.fromColor(_accent);
    return hsl.withLightness((hsl.lightness - 0.18).clamp(0.0, 1.0)).toColor();
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppTheme.primaryDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
  );

  void _selectType(bool isTournament) {
    HapticFeedback.mediumImpact();
    setState(() {
      _isTournament = isTournament;
      _step = 1;
      if (isTournament && _selIcon == '🎮') _selIcon = '🏆';
    });
    _slideCtrl.forward(from: 0);
  }

  void _backToTypeSelect() {
    setState(() => _step = 0);
    _slideCtrl.reverse();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _snack('Nama arena tidak boleh kosong');
      return;
    }
    if (_usePassword && _pwCtrl.text.trim().isEmpty) {
      _snack('Masukkan kata sandi arena');
      return;
    }
    setState(() => _isCreating = true);

    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = math.Random.secure();
    final code = 'RM-${List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join()}';
    final newRoom = Room(
      id: '',
      code: code,
      name: name,
      hasPassword: _usePassword,
      createdAt: DateTime.now(),
      roomIcon: _selIcon,
      roomColor: _selColor,
      description: _descCtrl.text.trim(),
      preferredCategory: _selCat,
      isTournamentRoom: _isTournament == true,
      roomMood: _roomMood,
      roomMode: _roomMode,
      maxPlayers: _roomMode == 'duel' ? 2 : 0,
      spectatorsEnabled: _spectatorsEnabled,
      powerupsEnabled: _powerupsEnabled,
    );

    try {
      final uid = _db.auth.currentUser?.id;
      final data = newRoom.toInsertJson(
        password: _usePassword ? _pwCtrl.text.trim() : null,
        hostId: uid,
        hostName: widget.profile.displayName,
      );
      await _db.from('rooms').insert(data);
      _db.rpc('cleanup_inactive_rooms').catchError((_) {});
      if (mounted) {
        Navigator.pop(context);
        widget.onCreated(
          code,
          name,
          _selIcon,
          _selColor,
          isTournamentRoom: _isTournament == true,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCreating = false);
        _snack('Gagal: $e');
      }
    }
  }

  // ══════════════════════════════════════════════════════════════
  // ADAPTIVE BUILD (Mobile vs Desktop)
  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: LayoutBuilder(builder: (context, constraints) {
        final availableHeight = constraints.maxHeight;
        final isDesktop = constraints.maxWidth >= _kDesktopBreakpoint &&
            availableHeight >= 540;
        final sheetHeight = (availableHeight * 0.96).clamp(0.0, 760.0);
        return Align(
          alignment: isDesktop ? Alignment.center : Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isDesktop ? 1040 : double.infinity,
              maxHeight: sheetHeight,
            ),
            child: Container(
              height: sheetHeight,
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBF0),
                borderRadius: isDesktop
                    ? BorderRadius.circular(24)
                    : const BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: ClipRRect(
                borderRadius: isDesktop
                    ? BorderRadius.circular(24)
                    : const BorderRadius.vertical(top: Radius.circular(26)),
                child: _step == 0
                    ? _buildTypeSelector(isDesktop)
                    : _buildDetailForm(isDesktop),
              ),
            ),
          ),
        );
      }),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // LANGKAH 1 — Pilih Tipe Arena
  // ══════════════════════════════════════════════════════════════
  Widget _buildTypeSelector(bool isDesktop) {
    final header = Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      padding: EdgeInsets.fromLTRB(24, isDesktop ? 24 : 10, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isDesktop) ...[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Text('🏠', style: TextStyle(fontSize: isDesktop ? 28 : 22)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pilih Tipe Arena',
                      style: TextStyle(
                        fontSize: isDesktop ? 22 : 18,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Tentukan jenis sesi yang ingin kamu buat',
                      style: TextStyle(fontSize: 13, color: AppTheme.textHint),
                    ),
                  ],
                ),
              ),
              if (isDesktop)
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppTheme.textSecondary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    final cardBiasa = _TypeCard(
      emoji: '💬',
      title: 'Arena Biasa',
      subtitle: 'Obrolan santai + kuis bebas kapan saja',
      features: const [
        '✅ Kuis soal tunggal bebas',
        '✅ Obrolan real-time',
        '✅ Leaderboard room',
        '❌ Tidak bisa mulai turnamen',
      ],
      gradientColors: const [Color(0xFF0EA5E9), Color(0xFF2B9AA1)],
      shadowColor: const Color(0xFF0EA5E9),
      onTap: () => _selectType(false),
    );

    final cardTurnamen = _TypeCard(
      emoji: '🏆',
      title: 'Arena Turnamen',
      subtitle: 'Arena kompetisi resmi dengan sistem ronde',
      features: const [
        '✅ Semua fitur Arena Biasa',
        '✅ Mode turnamen multi-ronde',
        '✅ Klasemen dinamis antar ronde',
        '✅ Podium & peringkat akhir',
      ],
      gradientColors: const [Color(0xFFF59E0B), Color(0xFFEF4444)],
      shadowColor: const Color(0xFFF59E0B),
      badge: 'KOMPETITIF',
      onTap: () => _selectType(true),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        if (isDesktop)
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final stackCards = box.maxWidth < 760;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: stackCards ? 24 : 40,
                    vertical: stackCards ? 24 : 40,
                  ),
                  physics: const BouncingScrollPhysics(),
                  child: stackCards
                      ? Column(
                    children: [cardBiasa, const SizedBox(height: 16), cardTurnamen],
                  )
                      : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cardBiasa),
                      const SizedBox(width: 24),
                      Expanded(child: cardTurnamen),
                    ],
                  ),
                );
              },
            ),
          )
        else
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16, 20, 16, MediaQuery.paddingOf(context).bottom + 24,
              ),
              child: Column(
                children: [cardBiasa, const SizedBox(height: 14), cardTurnamen],
              ),
            ),
          ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // LANGKAH 2 — Isi Detail Arena
  // ══════════════════════════════════════════════════════════════
  Widget _buildDetailForm(bool isDesktop) {
    final isTournament = _isTournament == true;

    // Komponen Form Fields (digunakan oleh Mobile & Desktop)
    final formFields = [
      const _SectionLabel('Nama Arena'),
      _Field(
        ctrl: _nameCtrl,
        hint: isTournament
            ? 'Contoh: Liga Quiz Mingguan'
            : 'Contoh: Kuis Seru Bareng',
        icon: Icons.meeting_room_rounded,
        cap: TextCapitalization.words,
        maxLen: 40,
        onChange: (_) => setState(() {}),
      ),
      const SizedBox(height: 16),
      const _SectionLabel('Deskripsi (opsional)'),
      _Field(
        ctrl: _descCtrl,
        hint: 'Ceritakan tentang arena ini…',
        icon: Icons.notes_rounded,
        cap: TextCapitalization.sentences,
        maxLen: 100,
        maxLines: 2,
      ),
      const SizedBox(height: 16),
      const _SectionLabel('Ikon Arena'),
      _SectionCard(
        child: _IconGrid(
          selected: _selIcon,
          accent: _accent,
          isDesktop: isDesktop,
          onSelect: (e) => setState(() => _selIcon = e),
        ),
      ),
      const SizedBox(height: 16),
      const _SectionLabel('Warna Arena'),
      _SectionCard(
        child: _ColorGrid(
          selected: _selColor,
          isDesktop: isDesktop,
          onSelect: (c) => setState(() => _selColor = c),
        ),
      ),
      const SizedBox(height: 16),
      _SectionLabel(
        'Kategori',
        trailing: _selCat != null
            ? GestureDetector(
          onTap: () => setState(() => _selCat = null),
          child: const Text(
            'Hapus',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        )
            : null,
      ),
      _SectionCard(
        child: _CatGrid(
          selected: _selCat,
          accent: _accent,
          onSelect: (c) => setState(() => _selCat = _selCat == c ? null : c),
        ),
      ),
      const SizedBox(height: 16),
      const _SectionLabel('Suasana Room'),
      _SectionCard(
        child: _FeatureChoiceGrid(
          selected: _roomMood,
          items: const [
            ('casual', '🌊', 'Santai'),
            ('competitive', '🔥', 'Kompetitif'),
            ('study', '🎓', 'Belajar'),
            ('random', '🎲', 'Acak'),
            ('spooky', '👻', 'Horor'),
            ('scifi', '🚀', 'Sci-fi'),
          ],
          accent: _accent,
          onSelect: (v) => setState(() => _roomMood = v),
        ),
      ),
      const SizedBox(height: 16),
      const _SectionLabel('Mode & Fitur'),
      _SectionCard(
        child: Column(children: [
          _FeatureChoiceGrid(
            selected: _roomMode,
            items: const [
              ('regular', '🎮', 'Reguler'),
              ('duel', '⚔️', 'Duel 1v1'),
            ],
            accent: _accent,
            onSelect: (v) => setState(() => _roomMode = v),
          ),
          const SizedBox(height: 10),
          _Toggle(
            icon: Icons.bolt_rounded,
            label: _powerupsEnabled ? 'Power-up aktif' : 'Power-up mati',
            active: _powerupsEnabled,
            accent: _accent,
            onTap: () => setState(() => _powerupsEnabled = !_powerupsEnabled),
          ),
          const SizedBox(height: 8),
          _Toggle(
            icon: Icons.visibility_rounded,
            label: _spectatorsEnabled ? 'Spectator boleh masuk' : 'Tanpa spectator',
            active: _spectatorsEnabled,
            accent: _accent,
            onTap: () => setState(() => _spectatorsEnabled = !_spectatorsEnabled),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      const _SectionLabel('Keamanan'),
      _SectionCard(
        child: Column(
          children: [
            _Toggle(
              icon: _usePassword ? Icons.lock_rounded : Icons.lock_open_rounded,
              label: _usePassword ? 'Arena terkunci' : 'Tambah kata sandi',
              active: _usePassword,
              accent: _accent,
              onTap: () => setState(() => _usePassword = !_usePassword),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: _usePassword
                  ? Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _Field(
                  ctrl: _pwCtrl,
                  hint: 'Kata sandi arena…',
                  icon: Icons.key_rounded,
                  obscure: !_pwVisible,
                  suffix: GestureDetector(
                    onTap: () => setState(() => _pwVisible = !_pwVisible),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Icon(
                        _pwVisible
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        size: 17,
                        color: AppTheme.textHint,
                      ),
                    ),
                  ),
                ),
              )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
    ];

    if (isDesktop) {
      // DESKTOP: Split View adaptif (di jendela sempit, preview tetap ramping)
      return SlideTransition(
        position: _slideAnim,
        child: LayoutBuilder(
          builder: (context, box) {
            final compact = box.maxWidth < 840;
            final previewWidth = compact ? 300.0 : 360.0;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Kolom Kiri
                Container(
                  width: previewWidth,
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(right: BorderSide(color: AppTheme.border)),
                  ),
                  child: Column(
                    children: [
                      _DetailHeader(
                        icon: _selIcon,
                        accent: _accent,
                        isTournament: isTournament,
                        isDesktop: true,
                        onBack: _backToTypeSelect,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              _PreviewCard(
                                name: _nameCtrl.text.isEmpty
                                    ? 'Nama arena…'
                                    : _nameCtrl.text,
                                icon: _selIcon,
                                accent: _accent,
                                darkAccent: _darkAccent,
                                hasPassword: _usePassword,
                                category: _selCat,
                                isTournament: isTournament,
                                roomMood: _roomMood,
                                roomMode: _roomMode,
                              ),
                              const Spacer(),
                              _CreateButton(
                                icon: _selIcon,
                                accent: isTournament
                                    ? const Color(0xFFF59E0B)
                                    : _accent,
                                darkAccent: isTournament
                                    ? const Color(0xFFD97706)
                                    : _darkAccent,
                                isCreating: _isCreating,
                                isTournament: isTournament,
                                onTap: _isCreating ? null : _submit,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Kolom Kanan
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _dotAnim,
                            builder: (_, __) => CustomPaint(
                              painter: _ConfettiPainter(_dotAnim.value),
                            ),
                          ),
                        ),
                      ),
                      ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 32,
                        ),
                        physics: const BouncingScrollPhysics(),
                        children: formFields,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    // MOBILE: Vertical Layout
    return SlideTransition(
      position: _slideAnim,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DetailHeader(
            icon: _selIcon,
            accent: _accent,
            isTournament: isTournament,
            isDesktop: false,
            onBack: _backToTypeSelect,
          ),
          Flexible(
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _dotAnim,
                      builder: (_, __) => CustomPaint(
                        painter: _ConfettiPainter(_dotAnim.value),
                      ),
                    ),
                  ),
                ),
                ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    16,
                  ),
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _PreviewCard(
                      name: _nameCtrl.text.isEmpty
                          ? 'Nama arena…'
                          : _nameCtrl.text,
                      icon: _selIcon,
                      accent: _accent,
                      darkAccent: _darkAccent,
                      hasPassword: _usePassword,
                      category: _selCat,
                      isTournament: isTournament,
                      roomMood: _roomMood,
                      roomMode: _roomMode,
                    ),
                    const SizedBox(height: 24),
                    ...formFields,
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.of(context).padding.bottom + 12,
            ),
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              border: Border(top: BorderSide(color: AppTheme.border)),
            ),
            child: _CreateButton(
              icon: _selIcon,
              accent: isTournament ? const Color(0xFFF59E0B) : _accent,
              darkAccent: isTournament ? const Color(0xFFD97706) : _darkAccent,
              isCreating: _isCreating,
              isTournament: isTournament,
              onTap: _isCreating ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// WIDGET KARTU TIPE RUANG (LANGKAH 1)
// ══════════════════════════════════════════════════════════════
class _TypeCard extends StatefulWidget {
  final String emoji, title, subtitle;
  final List<String> features;
  final List<Color> gradientColors;
  final Color shadowColor;
  final String? badge;
  final VoidCallback onTap;
  const _TypeCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.features,
    required this.gradientColors,
    required this.shadowColor,
    required this.onTap,
    this.badge,
  });
  @override
  State<_TypeCard> createState() => _TypeCardState();
}

class _TypeCardState extends State<_TypeCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) async {
        await _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: widget.shadowColor,
                blurRadius: 0,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: widget.shadowColor.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _DotPatternPainter()),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 32,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.22),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
                if (widget.badge != null)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.badge!,
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            widget.emoji,
                            style: const TextStyle(fontSize: 28),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.title,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.subtitle,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white.withValues(alpha: 0.80),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white.withValues(alpha: 0.70),
                            size: 16,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ...widget.features.map(
                            (f) => Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            f,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.90),
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ),
                    ],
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

// ══════════════════════════════════════════════════════════════
// DETAIL HEADER
// ══════════════════════════════════════════════════════════════
class _DetailHeader extends StatelessWidget {
  final String icon;
  final Color accent;
  final bool isTournament, isDesktop;
  final VoidCallback onBack;
  const _DetailHeader({
    required this.icon,
    required this.accent,
    required this.isTournament,
    required this.isDesktop,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: isDesktop
            ? const BorderRadius.only(topLeft: Radius.circular(24))
            : const BorderRadius.vertical(top: Radius.circular(26)),
        border: const Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 24 : 12,
        isDesktop ? 24 : 10,
        isDesktop ? 24 : 16,
        isDesktop ? 24 : 14,
      ),
      child: Column(
        children: [
          if (!isDesktop) ...[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              GestureDetector(
                onTap: onBack,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 15,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTournament ? 'Arena Turnamen' : 'Arena Biasa',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isTournament
                          ? 'Arena kompetisi multi-ronde'
                          : 'Obrolan & kuis santai',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isDesktop) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isTournament
                          ? [const Color(0xFFF59E0B), const Color(0xFFEF4444)]
                          : [accent, accent.withValues(alpha: 0.7)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isTournament ? '🏆 Turnamen' : '💬 Biasa',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.25),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(icon, style: const TextStyle(fontSize: 20)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// CONFETTI PAINTER
// ══════════════════════════════════════════════════════════════
class _ConfettiPainter extends CustomPainter {
  final double t;
  const _ConfettiPainter(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < _kConfetti.length; i++) {
      final d = _kConfetti[i];
      final wave = math.sin(t * math.pi * 2 + i * 0.8) * 5.0;
      final op = (0.08 + 0.06 * math.sin(t * math.pi + i)).clamp(0.04, 0.18);
      canvas.drawCircle(
        Offset(d.x * size.width, d.y * size.height + wave),
        d.r,
        Paint()..color = d.c.withValues(alpha: op),
      );
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

// ══════════════════════════════════════════════════════════════
// PREVIEW CARD
// ══════════════════════════════════════════════════════════════
class _PreviewCard extends StatelessWidget {
  final String name, icon;
  final Color accent, darkAccent;
  final bool hasPassword, isTournament;
  final String? category;
  final String roomMood;
  final String roomMode;
  const _PreviewCard({
    required this.name,
    required this.icon,
    required this.accent,
    required this.darkAccent,
    required this.hasPassword,
    required this.category,
    required this.isTournament,
    this.roomMood = 'casual',
    this.roomMode = 'regular',
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isTournament
              ? [const Color(0xFFD97706), const Color(0xFFF59E0B)]
              : [darkAccent, accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: isTournament ? const Color(0xFFD97706) : darkAccent,
            blurRadius: 0,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: (isTournament ? const Color(0xFFF59E0B) : accent).withValues(
              alpha: 0.30,
            ),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _DotPatternPainter())),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 36,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.24),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Center(
                      child: Text(icon, style: const TextStyle(fontSize: 26)),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: [
                            if (isTournament) const _MiniTag('🏆 Turnamen'),
                            _MiniTag(_moodLabel(roomMood)),
                            if (roomMode == 'duel') const _MiniTag('⚔️ Duel'),
                            if (hasPassword) const _MiniTag('🔒 Berkunci'),
                            if (category != null) _MiniTag(category!),
                            if (!isTournament &&
                                !hasPassword &&
                                category == null)
                              const _MiniTag('🌐 Arena Terbuka'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


String _moodLabel(String mood) => switch (mood) {
  'competitive' => '🔥 Kompetitif',
  'study' => '🎓 Belajar',
  'random' => '🎲 Acak',
  'spooky' => '👻 Horor',
  'scifi' => '🚀 Sci-fi',
  _ => '🌊 Santai',
};

class _FeatureChoiceGrid extends StatelessWidget {
  final String selected;
  final List<(String, String, String)> items;
  final Color accent;
  final ValueChanged<String> onSelect;
  const _FeatureChoiceGrid({
    required this.selected,
    required this.items,
    required this.accent,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((item) {
        final active = selected == item.$1;
        return GestureDetector(
          onTap: () => onSelect(item.$1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: active ? accent.withValues(alpha: 0.12) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active ? accent.withValues(alpha: 0.55) : AppTheme.border,
                width: active ? 1.6 : 1.1,
              ),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(item.$2, style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 6),
              Text(
                item.$3,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: active ? accent : AppTheme.textSecondary,
                ),
              ),
            ]),
          ),
        );
      }).toList(),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;
  const _MiniTag(this.label);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.20),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 10,
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _DotPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.08);
    const gap = 14.0;
    for (double x = gap / 2; x < size.width; x += gap)
      for (double y = gap / 2; y < size.height; y += gap)
        canvas.drawCircle(Offset(x, y), 1.2, p);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ══════════════════════════════════════════════════════════════
// GRIDS
// ══════════════════════════════════════════════════════════════
class _IconGrid extends StatelessWidget {
  final String selected;
  final Color accent;
  final bool isDesktop;
  final ValueChanged<String> onSelect;
  const _IconGrid({
    required this.selected,
    required this.accent,
    required this.isDesktop,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isDesktop ? 7 : 5,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemCount: _kIcons.length,
      itemBuilder: (_, i) {
        final item = _kIcons[i];
        final sel = item.emoji == selected;
        return GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            onSelect(item.emoji);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: sel
                  ? accent.withValues(alpha: 0.12)
                  : AppTheme.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: sel ? accent : Colors.transparent,
                width: 2,
              ),
              boxShadow: sel
                  ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.20),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(item.emoji, style: const TextStyle(fontSize: 20)),
                if (sel) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 7,
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ColorGrid extends StatelessWidget {
  final String selected;
  final bool isDesktop;
  final ValueChanged<String> onSelect;
  const _ColorGrid({
    required this.selected,
    required this.isDesktop,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isDesktop ? 8 : 6,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1,
      ),
      itemCount: _kColors.length,
      itemBuilder: (_, i) {
        final item = _kColors[i];
        final sel = item.hex == selected;
        return GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            onSelect(item.hex);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: item.color,
              shape: BoxShape.circle,
              border: Border.all(
                color: sel ? Colors.white : Colors.transparent,
                width: 2.5,
              ),
              boxShadow: sel
                  ? [
                BoxShadow(
                  color: item.color.withValues(alpha: 0.55),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
                  : [
                BoxShadow(
                  color: item.color.withValues(alpha: 0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: sel
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                : null,
          ),
        );
      },
    );
  }
}

class _CatGrid extends StatelessWidget {
  final String? selected;
  final Color accent;
  final ValueChanged<String> onSelect;
  const _CatGrid({
    required this.selected,
    required this.accent,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: _kCategories.map((cat) {
        final sel = cat == selected;
        return GestureDetector(
          onTap: () => onSelect(cat),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 130),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: sel
                  ? accent.withValues(alpha: 0.10)
                  : AppTheme.surfaceSubtle,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: sel ? accent.withValues(alpha: 0.4) : Colors.transparent,
              ),
            ),
            child: Text(
              cat,
              style: TextStyle(
                fontSize: 11,
                fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                color: sel ? accent : AppTheme.textSecondary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// HELPERS
// ══════════════════════════════════════════════════════════════

class _CreateButton extends StatefulWidget {
  final String icon;
  final Color accent, darkAccent;
  final bool isCreating, isTournament;
  final VoidCallback? onTap;
  const _CreateButton({
    required this.icon,
    required this.accent,
    required this.darkAccent,
    required this.isCreating,
    required this.isTournament,
    required this.onTap,
  });
  @override
  State<_CreateButton> createState() => _CreateButtonState();
}

class _CreateButtonState extends State<_CreateButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      onTapDown: enabled ? (_) => _ctrl.forward() : null,
      onTapUp: enabled
          ? (_) async {
        await _ctrl.reverse();
        widget.onTap?.call();
      }
          : null,
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            gradient: enabled
                ? LinearGradient(
              colors: [widget.darkAccent, widget.accent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
                : null,
            color: enabled ? null : AppTheme.border,
            borderRadius: BorderRadius.circular(16),
            boxShadow: enabled
                ? [
              BoxShadow(
                color: widget.darkAccent,
                blurRadius: 0,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: widget.accent.withValues(alpha: 0.32),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                if (enabled)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 28,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.24),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                Center(
                  child: widget.isCreating
                      ? const SizedBox(
                    width: 21,
                    height: 21,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                      : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.icon,
                        style: const TextStyle(fontSize: 19),
                      ),
                      const SizedBox(width: 9),
                      Flexible(
                        child: Text(
                          widget.isTournament
                              ? 'Buat Arena Turnamen'
                              : 'Buat & Masuk Arena',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: enabled ? Colors.white : AppTheme.textHint,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ),
                    ],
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

class _SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const _SectionLabel(this.text, {this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: AppTheme.textHint,
          ),
        ),
        if (trailing != null) ...[const Spacer(), trailing!],
      ],
    ),
  );
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.border),
    ),
    child: child,
  );
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final TextCapitalization cap;
  final bool obscure;
  final int? maxLen, maxLines;
  final void Function(String)? onChange;
  final Widget? suffix;
  const _Field({
    required this.ctrl,
    required this.hint,
    required this.icon,
    this.cap = TextCapitalization.none,
    this.obscure = false,
    this.maxLen,
    this.maxLines = 1,
    this.onChange,
    this.suffix,
  });
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: AppTheme.border),
    ),
    child: TextField(
      controller: ctrl,
      textCapitalization: cap,
      obscureText: obscure,
      maxLength: maxLen,
      maxLines: maxLines,
      onChanged: onChange,
      style: const TextStyle(
        fontSize: 14,
        color: AppTheme.textPrimary,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontSize: 14,
          color: AppTheme.textHint,
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Icon(icon, size: 17, color: AppTheme.textHint),
        suffixIcon: suffix,
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        counterText: '',
      ),
    ),
  );
}

class _Toggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;
  const _Toggle({
    required this.icon,
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, size: 17, color: active ? accent : AppTheme.textHint),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: active ? accent : AppTheme.textPrimary,
            ),
          ),
        ),
        Switch.adaptive(
          value: active,
          onChanged: (_) => onTap(),
          activeColor: accent,
        ),
      ],
    ),
  );
}
