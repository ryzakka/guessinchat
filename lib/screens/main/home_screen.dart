// lib/screens/main/home_screen.dart
// HomeScreen v13.0 — "Arena" Redesign (Distinct Mobile & Modern Desktop Dashboard)
//
// Konsep Mobile: Satu "panggung" menyatu dari atas ke bawah, header melengkung.
// Konsep Desktop (Windows): Modern Dashboard dengan Hero Banner, Stat Cards horizontal,
// dan pencarian (search bar) yang selalu tampil (always-on).

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/room.dart';
import '../../models/user_profile.dart';
import '../../widgets/room_card.dart';
import '../../widgets/room_detail_sheet.dart';
import '../../widgets/create_room_sheet.dart';
import '../basic/basic_chat_screen.dart';
import '../tournament/tournament_screen.dart';
import '../profile/profile_screen.dart';
import 'package:guessinchat/app_theme.dart';

// ─────────────────────────────────────────────────────────────
// KONSTANTA WARNA BACKGROUND & BREAKPOINT
// ─────────────────────────────────────────────────────────────
const _kBg = AppTheme.quizBg;
const double _kDesktopBreakpoint =
960.0; // Batas lebar layar untuk mode Windows/Desktop

// ═══════════════════════════════════════════════════════════════
// MAIN SCREEN STATE
// ═══════════════════════════════════════════════════════════════
class HomeScreen extends StatefulWidget {
  final UserProfile? sharedProfile;
  final void Function(UserProfile)? onProfileChanged;
  const HomeScreen({super.key, this.sharedProfile, this.onProfileChanged});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final _db = Supabase.instance.client;

  UserProfile? _profile;
  bool _isLoadingProfile = true;
  late final Stream<List<Map<String, dynamic>>> _roomsStream;

  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  bool _isSearching = false; // Hanya digunakan di Mobile
  bool _isSearchLoading = false;
  String _searchError = '';

  // Controllers
  late final AnimationController _entryCtrl;
  late final AnimationController _floatCtrl;
  late final Animation<double> _floatAnim;

  @override
  void initState() {
    super.initState();
    final uid = _db.auth.currentUser?.id ?? '';
    _roomsStream = _db
        .from('rooms')
        .stream(primaryKey: ['id'])
        .eq('host_id', uid)
        .order('created_at', ascending: false);

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
    _floatAnim = Tween<double>(
      begin: -5.0,
      end: 5.0,
    ).animate(CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));

    if (widget.sharedProfile != null) {
      _profile = widget.sharedProfile;
      _isLoadingProfile = false;
      _entryCtrl.forward();
    }
    _loadProfile();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _floatCtrl.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // ── Stagger helpers ──────────────────────────────────────────
  Widget _stagger(int i, Widget child) {
    final start = (i * 0.10).clamp(0.0, 0.70);
    final end = (start + 0.50).clamp(0.0, 1.0);
    final curve = Interval(start, end, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: CurvedAnimation(parent: _entryCtrl, curve: curve),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.14),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _entryCtrl, curve: curve)),
        child: child,
      ),
    );
  }

  // ── Data ─────────────────────────────────────────────────────
  Future<void> _loadProfile() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) {
      if (mounted) setState(() => _isLoadingProfile = false);
      _entryCtrl.forward();
      return;
    }
    try {
      final data = await _db
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _profile = data != null
            ? UserProfile.fromJson(data)
            : UserProfile.defaults(uid);
        _isLoadingProfile = false;
      });
      widget.onProfileChanged?.call(_profile!);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _profile = UserProfile.defaults(_db.auth.currentUser!.id);
        _isLoadingProfile = false;
      });
    }
    _entryCtrl.forward();
  }

  Color _hex(String h) {
    try {
      return Color(int.parse(h.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppTheme.primary;
    }
  }

  // ── Navigasi ─────────────────────────────────────────────────
  void _openProfile() => Navigator.push(
    context,
    PageRouteBuilder(
      pageBuilder: (_, a, __) => ProfileScreen(
        onProfileSaved: (p) {
          setState(() => _profile = p);
          widget.onProfileChanged?.call(p);
        },
      ),
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
      transitionDuration: const Duration(milliseconds: 320),
    ),
  );

  void _goChat(
      String code,
      String name, {
        String icon = '🎮',
        String color = '#2B9AA1',
        bool isTournamentRoom = false,
      }) {
    if (_profile == null) return;
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) => isTournamentRoom
            ? TournamentScreen(
          userName: _profile!.displayName,
          userProfile: _profile!,
          roomCode: code,
          roomName: name,
          roomIcon: icon,
          roomColor: color,
        )
            : BasicChatScreen(
          userName: _profile!.displayName,
          userProfile: _profile!,
          roomCode: code,
          roomName: name,
          roomIcon: icon,
          roomColor: color,
        ),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 200),
      ),
    );
  }

  void _showDetail(Room room) => showRoomDetailSheet(
    context: context,
    room: room,
    mode: RoomDetailMode.host,
    onEnter: () {
      Navigator.pop(context);
      _goChat(
        room.code,
        room.name,
        icon: room.roomIcon,
        color: room.roomColor,
        isTournamentRoom: room.isTournamentRoom,
      );
    },
    onDelete: () async {
      Navigator.pop(context);
      await _deleteRoom(room);
    },
  );

  Future<void> _deleteRoom(Room room) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppTheme.surface,
        title: const Text(
          'Hapus Ruangan?',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        content: Text(
          'Ruangan "${room.name}" akan dihapus permanen.',
          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppTheme.textHint),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: AppTheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _db.rpc('delete_room', params: {'p_room_code': room.code});
    } catch (_) {
      try {
        final sessions = await _db
            .from('quiz_sessions')
            .select('id')
            .eq('room_code', room.code);
        for (final s in (sessions as List)) {
          await _db.from('quiz_answers').delete().eq('session_id', s['id']);
        }
        for (final t in ['quiz_sessions', 'scores', 'messages', 'presence']) {
          await _db.from(t).delete().eq('room_code', room.code);
        }
        await _db.from('rooms').delete().eq('code', room.code);
      } catch (e) {
        if (mounted) _snack('Gagal menghapus: $e');
      }
    }
  }

  void _joinRoom(Room room) {
    if (_profile == null || _profile!.displayName == 'Pemain Baru') {
      _snack('Lengkapi profilmu dulu! 👆');
      _openProfile();
      return;
    }
    if (room.hasPassword)
      _showPassDialog(room);
    else
      _goChat(
        room.code,
        room.name,
        icon: room.roomIcon,
        color: room.roomColor,
        isTournamentRoom: room.isTournamentRoom,
      );
  }

  void _toggleSearchMobile() {
    setState(() {
      _isSearching = !_isSearching;
      _searchError = '';
      _searchCtrl.clear();
    });
    if (_isSearching) {
      Future.delayed(
        const Duration(milliseconds: 120),
        _searchFocus.requestFocus,
      );
    } else {
      _searchFocus.unfocus();
    }
  }

  Future<void> _doSearch() async {
    final code = _searchCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _searchError = 'Masukkan kode ruangan');
      return;
    }
    setState(() {
      _isSearchLoading = true;
      _searchError = '';
    });
    try {
      final data = await _db
          .from('rooms')
          .select()
          .eq('code', code)
          .maybeSingle();
      if (!mounted) return;
      if (data == null) {
        setState(() {
          _searchError = '"$code" tidak ditemukan 😕';
          _isSearchLoading = false;
        });
        return;
      }
      final room = Room.fromJson(data);
      setState(() {
        _isSearching = false;
        _isSearchLoading = false;
        _searchCtrl.clear();
        _searchError = '';
      });
      _searchFocus.unfocus();
      _joinRoom(room);
    } catch (_) {
      if (mounted) {
        setState(() {
          _searchError = 'Gagal mencari 😥';
          _isSearchLoading = false;
        });
      }
    }
  }

  void _showPassDialog(Room room) {
    final pwCtrl = TextEditingController();
    bool isError = false, isChecking = false, pwVisible = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: AppTheme.surface,
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text('🔒', style: TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Ruang Terkunci',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Masukkan sandi untuk masuk ke "${room.name}"',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: isError
                      ? AppTheme.errorLight
                      : const Color(0xFFF0FAFA),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isError
                        ? AppTheme.error
                        : AppTheme.primary.withValues(alpha: 0.25),
                    width: 1.5,
                  ),
                ),
                child: TextField(
                  controller: pwCtrl,
                  obscureText: !pwVisible,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) async {
                    set(() {
                      isError = false;
                      isChecking = true;
                    });
                    try {
                      final ok = await _db.rpc(
                        'check_room_password',
                        params: {
                          'room_code': room.code,
                          'input_password': pwCtrl.text,
                        },
                      );
                      if (ok == true && ctx.mounted) {
                        Navigator.pop(ctx);
                        _goChat(
                          room.code,
                          room.name,
                          icon: room.roomIcon,
                          color: room.roomColor,
                          isTournamentRoom: room.isTournamentRoom,
                        );
                      } else {
                        set(() {
                          isError = true;
                          isChecking = false;
                        });
                      }
                    } catch (_) {
                      set(() {
                        isError = true;
                        isChecking = false;
                      });
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'Kata sandi...',
                    hintStyle: const TextStyle(color: AppTheme.textHint),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.key_rounded,
                      size: 17,
                      color: AppTheme.textHint,
                    ),
                    suffixIcon: GestureDetector(
                      onTap: () => set(() => pwVisible = !pwVisible),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Icon(
                          pwVisible
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          size: 17,
                          color: AppTheme.textHint,
                        ),
                      ),
                    ),
                    suffixIconConstraints: const BoxConstraints(
                      minWidth: 0,
                      minHeight: 0,
                    ),
                  ),
                ),
              ),
              if (isError) ...[
                const SizedBox(height: 8),
                Row(
                  children: const [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 13,
                      color: AppTheme.error,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Sandi salah! Coba lagi 🙈',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppTheme.textHint),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: AppTheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              onPressed: isChecking
                  ? null
                  : () async {
                set(() {
                  isError = false;
                  isChecking = true;
                });
                try {
                  final ok = await _db.rpc(
                    'check_room_password',
                    params: {
                      'room_code': room.code,
                      'input_password': pwCtrl.text,
                    },
                  );
                  if (ok == true && ctx.mounted) {
                    Navigator.pop(ctx);
                    _goChat(
                      room.code,
                      room.name,
                      icon: room.roomIcon,
                      color: room.roomColor,
                      isTournamentRoom: room.isTournamentRoom,
                    );
                  } else {
                    set(() {
                      isError = true;
                      isChecking = false;
                    });
                  }
                } catch (_) {
                  set(() {
                    isError = true;
                    isChecking = false;
                  });
                }
              },
              child: isChecking
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.surface,
                ),
              )
                  : const Text(
                'Masuk 🚀',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateSheet() {
    if (_profile == null || _profile!.displayName == 'Pemain Baru') {
      _snack('Lengkapi profilmu dulu! 👆');
      _openProfile();
      return;
    }
    showCreateRoomSheet(
      context: context,
      profile: _profile!,
      onCreated: (code, name, icon, color, {bool isTournamentRoom = false}) =>
          _goChat(
            code,
            name,
            icon: icon,
            color: color,
            isTournamentRoom: isTournamentRoom,
          ),
    );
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

  // ══════════════════════════════════════════════════════════════
  // ADAPTIVE BUILD (Mobile vs Desktop Dashboard)
  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final p = _profile;
    final accent = p != null ? _hex(p.avatarColor) : AppTheme.primary;
    final isNewUser = p == null || p.displayName == 'Pemain Baru';
    final topPad = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _kBg,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= _kDesktopBreakpoint;

            return StreamBuilder<List<Map<String, dynamic>>>(
              stream: _roomsStream,
              builder: (ctx, snap) {
                final rooms = snap.hasData
                    ? snap.data!.map((r) => Room.fromJson(r)).toList()
                    : <Room>[];
                final loadingRooms = !snap.hasData;

                final tournamentRooms = rooms
                    .where((r) => r.isTournamentRoom)
                    .toList();
                final regularRooms = rooms
                    .where((r) => !r.isTournamentRoom)
                    .toList();
                final activeTournaments = tournamentRooms
                    .where((r) => r.tournamentMode)
                    .length;

                // ── 1. LAYOUT WINDOWS/DESKTOP (MODERN DASHBOARD) ──
                if (isDesktop) {
                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // Header Padding Atas
                      const SliverToBoxAdapter(child: SizedBox(height: 24)),

                      // Hero Banner Dashboard Desktop (Terdapat Profil & Tombol Buat Ruang)
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                              ),
                              child: _stagger(
                                0,
                                _DesktopHeroBanner(
                                  profile: p,
                                  accent: accent,
                                  floatAnim: _floatAnim,
                                  isLoading: _isLoadingProfile,
                                  onProfileTap: _openProfile,
                                  onCreateRoomTap: _showCreateSheet,
                                  activeTournaments: activeTournaments,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Stat Cards Horizontal
                      if (!isNewUser)
                        SliverToBoxAdapter(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1200),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  32,
                                  24,
                                  32,
                                  0,
                                ),
                                child: _stagger(
                                  1,
                                  _DesktopStatCards(
                                    profile: p!,
                                    totalRooms: rooms.length,
                                    tournamentRooms: tournamentRooms.length,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                      // Search Bar yang Selalu Tampil & Judul Section
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                32,
                                32,
                                32,
                                16,
                              ),
                              child: _stagger(
                                2,
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    // Judul Kiri
                                    Expanded(
                                      child: _SectionHeaderDesktop(
                                        title: 'Arena Saya',
                                        emoji: '🎮',
                                        count: rooms.length,
                                        accent: accent,
                                      ),
                                    ),
                                    // Search Bar Kanan (Always On)
                                    SizedBox(
                                      width: 320,
                                      child: _SearchField(
                                        ctrl: _searchCtrl,
                                        focus: _searchFocus,
                                        error: _searchError,
                                        isLoading: _isSearchLoading,
                                        accent: accent,
                                        onSearch: _doSearch,
                                        onChanged: (_) {
                                          if (_searchError.isNotEmpty) {
                                            setState(() => _searchError = '');
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Grid Ruangan (Slivers)
                      ..._buildDesktopGridSlivers(
                        rooms: rooms,
                        loadingRooms: loadingRooms,
                        tournamentRooms: tournamentRooms,
                        regularRooms: regularRooms,
                        activeTournaments: activeTournaments,
                        accent: accent,
                        isNewUser: isNewUser,
                      ),
                    ],
                  );
                }

                // ── 2. LAYOUT PONSEL/MOBILE (PANGGUNG MENYATU) ──
                return CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _stagger(
                        0,
                        _HeaderMobile(
                          profile: p,
                          accent: accent,
                          floatAnim: _floatAnim,
                          isLoading: _isLoadingProfile,
                          topPad: topPad,
                          onProfileTap: _openProfile,
                          activeTournaments: activeTournaments,
                        ),
                      ),
                    ),
                    if (!isNewUser)
                      SliverToBoxAdapter(
                        child: _stagger(
                          1,
                          _StatBarMobile(
                            profile: p!,
                            totalRooms: rooms.length,
                            tournamentRooms: tournamentRooms.length,
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: _stagger(
                        2,
                        _ActionButtonsMobile(
                          accent: accent,
                          isSearching: _isSearching,
                          onCreateRoom: _showCreateSheet,
                          onToggleSearch: _toggleSearchMobile,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: AnimatedSize(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        child: _isSearching
                            ? Padding(
                          padding: const EdgeInsets.fromLTRB(
                            16,
                            10,
                            16,
                            0,
                          ),
                          child: _SearchField(
                            ctrl: _searchCtrl,
                            focus: _searchFocus,
                            error: _searchError,
                            isLoading: _isSearchLoading,
                            accent: accent,
                            onSearch: _doSearch,
                            onChanged: (_) {
                              if (_searchError.isNotEmpty) {
                                setState(() => _searchError = '');
                              }
                            },
                          ),
                        )
                            : const SizedBox.shrink(),
                      ),
                    ),
                    ..._buildMobileRoomSlivers(
                      rooms: rooms,
                      loadingRooms: loadingRooms,
                      tournamentRooms: tournamentRooms,
                      regularRooms: regularRooms,
                      activeTournaments: activeTournaments,
                      accent: accent,
                      isNewUser: isNewUser,
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // HELPER: BUILD LIST RUANGAN DESKTOP (GRID)
  // ══════════════════════════════════════════════════════════════
  List<Widget> _buildDesktopGridSlivers({
    required List<Room> rooms,
    required bool loadingRooms,
    required List<Room> tournamentRooms,
    required List<Room> regularRooms,
    required int activeTournaments,
    required Color accent,
    required bool isNewUser,
  }) {
    if (loadingRooms) {
      return [
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppTheme.primary,
            ),
          ),
        ),
      ];
    } else if (rooms.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _EmptyRooms(
            accent: accent,
            isNewUser: isNewUser,
            onTap: isNewUser ? _openProfile : _showCreateSheet,
          ),
        ),
      ];
    }

    List<Widget> slivers = [];

    // Desktop: Menggabungkan ruangan, memprioritaskan turnamen di atas
    if (tournamentRooms.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 12),
                child: _stagger(
                  3,
                  _SubSectionDesktop(
                    title: 'Turnamen Berlangsung',
                    emoji: '🏆',
                    badge: activeTournaments > 0
                        ? '$activeTournaments aktif'
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      slivers.add(_buildGrid(tournamentRooms, 4));
    }

    if (regularRooms.isNotEmpty) {
      if (tournamentRooms.isNotEmpty) {
        slivers.add(
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 16, 32, 12),
                  child: _stagger(
                    5,
                    _SubSectionDesktop(title: 'Ruang Klasik', emoji: '💬'),
                  ),
                ),
              ),
            ),
          ),
        );
      }
      slivers.add(_buildGrid(regularRooms, 6));
    }
    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 100)));
    return slivers;
  }

  Widget _buildGrid(List<Room> roomsList, int animStart) {
    return SliverToBoxAdapter(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 380, // Ukuran card di grid Windows
                mainAxisSpacing: 20,
                crossAxisSpacing: 20,
                mainAxisExtent: 110,
              ),
              itemCount: roomsList.length,
              itemBuilder: (_, i) => _stagger(
                animStart + (i % 3),
                RoomCard(
                  room: roomsList[i],
                  index: i,
                  isOwned: true,
                  mode: RoomCardMode.full,
                  onJoin: () => _showDetail(roomsList[i]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // HELPER: BUILD LIST RUANGAN MOBILE (SLIVER LIST)
  // ══════════════════════════════════════════════════════════════
  List<Widget> _buildMobileRoomSlivers({
    required List<Room> rooms,
    required bool loadingRooms,
    required List<Room> tournamentRooms,
    required List<Room> regularRooms,
    required int activeTournaments,
    required Color accent,
    required bool isNewUser,
  }) {
    if (loadingRooms) {
      return [
        SliverToBoxAdapter(
          child: _stagger(
            3,
            _SectionHeaderMobile(
              title: 'Ruang Saya',
              emoji: '🏠',
              count: 0,
              accent: accent,
            ),
          ),
        ),
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppTheme.primary,
            ),
          ),
        ),
      ];
    } else if (rooms.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _stagger(
            3,
            _SectionHeaderMobile(
              title: 'Ruang Saya',
              emoji: '🏠',
              count: 0,
              accent: accent,
            ),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: _EmptyRooms(
            accent: accent,
            isNewUser: isNewUser,
            onTap: isNewUser ? _openProfile : _showCreateSheet,
          ),
        ),
      ];
    }

    List<Widget> slivers = [];
    if (tournamentRooms.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _stagger(
            3,
            _SectionHeaderMobile(
              title: 'Ruang Turnamen',
              emoji: '🏆',
              count: tournamentRooms.length,
              accent: const Color(0xFFF59E0B),
              activeBadge: activeTournaments > 0
                  ? '$activeTournaments aktif'
                  : null,
              trailing: Text(
                'tap untuk masuk',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.65),
                ),
              ),
            ),
          ),
        ),
      );
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
                  (_, i) => _stagger(
                4 + (i % 3),
                RoomCard(
                  room: tournamentRooms[i],
                  index: i,
                  isOwned: true,
                  mode: RoomCardMode.full,
                  onJoin: () => _showDetail(tournamentRooms[i]),
                ),
              ),
              childCount: tournamentRooms.length,
            ),
          ),
        ),
      );
    }

    if (regularRooms.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: _stagger(
            tournamentRooms.isEmpty ? 3 : 5,
            _SectionHeaderMobile(
              title: 'Ruang Biasa',
              emoji: '💬',
              count: regularRooms.length,
              accent: accent,
              trailing: Text(
                'tap untuk masuk',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: accent.withValues(alpha: 0.65),
                ),
              ),
            ),
          ),
        ),
      );
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
                  (_, i) => _stagger(
                6 + (i % 3),
                RoomCard(
                  room: regularRooms[i],
                  index: i,
                  isOwned: true,
                  mode: RoomCardMode.full,
                  onJoin: () => _showDetail(regularRooms[i]),
                ),
              ),
              childCount: regularRooms.length,
            ),
          ),
        ),
      );
    }
    if (regularRooms.isEmpty)
      slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 100)));
    return slivers;
  }
}

// ═══════════════════════════════════════════════════════════════
// WIDGET KHUSUS DESKTOP (WINDOWS)
// ═══════════════════════════════════════════════════════════════

// Hero Banner untuk Dashboard Desktop
class _DesktopHeroBanner extends StatelessWidget {
  final UserProfile? profile;
  final Color accent;
  final Animation<double> floatAnim;
  final bool isLoading;
  final VoidCallback onProfileTap;
  final VoidCallback onCreateRoomTap;
  final int activeTournaments;

  const _DesktopHeroBanner({
    required this.profile,
    required this.accent,
    required this.floatAnim,
    required this.isLoading,
    required this.onProfileTap,
    required this.onCreateRoomTap,
    this.activeTournaments = 0,
  });

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat Pagi,';
    if (h < 15) return 'Selamat Siang,';
    if (h < 18) return 'Selamat Sore,';
    return 'Selamat Malam,';
  }

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final isNew = p == null || p.displayName == 'Pemain Baru';
    final dark = HSLColor.fromColor(accent)
        .withLightness(
      (HSLColor.fromColor(accent).lightness - 0.16).clamp(0.0, 1.0),
    )
        .toColor();
    final light = HSLColor.fromColor(accent)
        .withLightness(
      (HSLColor.fromColor(accent).lightness + 0.22).clamp(0.0, 1.0),
    )
        .toColor();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [light, accent, dark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: CustomPaint(painter: _NoisePainter())),
          // Dekorasi Lingkaran
          Positioned(
            right: 100,
            top: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Positioned(
            right: -20,
            bottom: -20,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Kolom Kiri: Sapaan dan Tombol Aksi
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _greeting,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 4),
                    isLoading
                        ? Container(
                      height: 40,
                      width: 200,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    )
                        : Text(
                      isNew ? 'Pemain Baru 👋' : p!.displayName,
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -1.0,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isNew
                          ? 'Atur profilmu, lalu masuk ke arena kuis pertamamu.'
                          : 'Pilih kategori, kumpulkan teman, dan mulai ronde kuis hari ini!',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Tombol Aksi Utama (Buat Ruang) terintegrasi di Banner
                    ElevatedButton.icon(
                      onPressed: isNew ? onProfileTap : onCreateRoomTap,
                      icon: Icon(
                        isNew ? Icons.edit_rounded : Icons.add_home_rounded,
                        size: 20,
                        color: dark,
                      ),
                      label: Text(
                        isNew ? 'Atur Profil' : 'Buat Arena Kuis',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: dark,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: dark,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ),

              // Bagian Kanan: Avatar Interaktif
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onProfileTap,
                  child: AnimatedBuilder(
                    animation: floatAnim,
                    builder: (_, child) => Transform.translate(
                      offset: Offset(0, floatAnim.value),
                      child: child!,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 130,
                          height: 130,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 3,
                            ),
                          ),
                        ),
                        Container(
                          width: 110,
                          height: 110,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.2),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.6),
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: isLoading
                                ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                                : Text(
                              p?.avatarEmoji ?? '🌟',
                              style: const TextStyle(fontSize: 54),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: dark.withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.settings_rounded,
                              size: 16,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Stat Cards Horizontal (Terpisah-pisah khas Desktop)
class _DesktopStatCards extends StatelessWidget {
  final UserProfile profile;
  final int totalRooms, tournamentRooms;

  const _DesktopStatCards({
    required this.profile,
    this.totalRooms = 0,
    this.tournamentRooms = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _DesktopStatSingleCard(
            icon: '🎮',
            value: '${profile.totalGames}',
            label: 'Total Main',
            color: const Color(0xFF3B82F6),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _DesktopStatSingleCard(
            icon: '✅',
            value: '${profile.totalCorrect}',
            label: 'Jawaban Benar',
            color: AppTheme.success,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _DesktopStatSingleCard(
            icon: '⭐',
            label: 'Total Poin',
            color: AppTheme.warning,
            value: profile.totalScore >= 1000
                ? '${(profile.totalScore / 1000).toStringAsFixed(1)}K'
                : '${profile.totalScore}',
          ),
        ),
        if (totalRooms > 0) ...[
          const SizedBox(width: 16),
          Expanded(
            child: _DesktopStatSingleCard(
              icon: tournamentRooms > 0 ? '🏆' : '🏠',
              value: '$totalRooms',
              label: tournamentRooms > 0 ? 'Turnamen Aktif' : 'Ruang Dimiliki',
              color: tournamentRooms > 0
                  ? const Color(0xFFF59E0B)
                  : const Color(0xFF2B9AA1),
            ),
          ),
        ] else if (profile.accuracy != null) ...[
          const SizedBox(width: 16),
          Expanded(
            child: _DesktopStatSingleCard(
              icon: '🎯',
              value: '${profile.accuracy!.toStringAsFixed(0)}%',
              label: 'Akurasi',
              color: const Color(0xFF8B5CF6),
            ),
          ),
        ],
      ],
    );
  }
}

class _DesktopStatSingleCard extends StatelessWidget {
  final String icon, value, label;
  final Color color;
  const _DesktopStatSingleCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.border.withValues(alpha: 0.5),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(icon, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: color,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeaderDesktop extends StatelessWidget {
  final String title, emoji;
  final int count;
  final Color accent;
  const _SectionHeaderDesktop({
    required this.title,
    required this.emoji,
    required this.count,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1A2332),
            letterSpacing: -0.5,
          ),
        ),
        if (count > 0) ...[
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: accent,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SubSectionDesktop extends StatelessWidget {
  final String title, emoji;
  final String? badge;
  const _SubSectionDesktop({
    required this.title,
    required this.emoji,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textSecondary,
          ),
        ),
        if (badge != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              badge!,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// WIDGET KHUSUS MOBILE (PONSEL)
// ═══════════════════════════════════════════════════════════════

// Header Ponsel dengan lengkungan (Tetap seperti aslinya)
class _HeaderMobile extends StatelessWidget {
  final UserProfile? profile;
  final Color accent;
  final Animation<double> floatAnim;
  final bool isLoading;
  final double topPad;
  final VoidCallback onProfileTap;
  final int activeTournaments;

  const _HeaderMobile({
    required this.profile,
    required this.accent,
    required this.floatAnim,
    required this.isLoading,
    required this.topPad,
    required this.onProfileTap,
    this.activeTournaments = 0,
  });

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 11) return 'Pagi yang cerah ☀️';
    if (h < 15) return 'Selamat siang 🌤';
    if (h < 18) return 'Sore yang seru 🌅';
    return 'Malam ini tanding? 🌙';
  }

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final isNew = p == null || p.displayName == 'Pemain Baru';
    final dark = HSLColor.fromColor(accent)
        .withLightness(
      (HSLColor.fromColor(accent).lightness - 0.16).clamp(0.0, 1.0),
    )
        .toColor();
    final light = HSLColor.fromColor(accent)
        .withLightness(
      (HSLColor.fromColor(accent).lightness + 0.22).clamp(0.0, 1.0),
    )
        .withSaturation(
      (HSLColor.fromColor(accent).saturation - 0.10).clamp(0.0, 1.0),
    )
        .toColor();

    return ClipPath(
      clipper: _BottomCurveClipper(),
      child: Container(
        padding: EdgeInsets.fromLTRB(22, topPad + 20, 18, 44),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [light, accent, dark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _NoisePainter())),
            Positioned(
              right: -30,
              top: -20,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
            ),
            Positioned(
              right: 30,
              top: 10,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _greeting,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.95),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      isLoading
                          ? Container(
                        height: 30,
                        width: 140,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      )
                          : Text(
                        isNew
                            ? 'Halo, Pemain! 👋'
                            : (p?.displayName ?? ''),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.6,
                          height: 1.1,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isNew
                            ? 'Lengkapi profil untuk mulai main'
                            : 'Siap tantang teman hari ini?',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.80),
                        ),
                      ),
                      if (!isNew && activeTournaments > 0) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFFBBF24,
                            ).withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(
                                0xFFFBBF24,
                              ).withValues(alpha: 0.45),
                              width: 1,
                            ),
                          ),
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
                              const SizedBox(width: 7),
                              Text(
                                activeTournaments == 1
                                    ? '1 turnamen sedang berlangsung!'
                                    : '$activeTournaments turnamen sedang berlangsung!',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFFBBF24),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (isNew) ...[
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: onProfileTap,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: dark.withValues(alpha: 0.30),
                                  blurRadius: 0,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '✏️  Atur Profil',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: onProfileTap,
                  child: AnimatedBuilder(
                    animation: floatAnim,
                    builder: (_, child) => Transform.translate(
                      offset: Offset(0, floatAnim.value),
                      child: child!,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 2,
                            ),
                          ),
                        ),
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.50),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: isLoading
                                ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white.withValues(
                                  alpha: 0.70,
                                ),
                              ),
                            )
                                : Text(
                              p?.avatarEmoji ?? '🌟',
                              style: const TextStyle(fontSize: 32),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 2,
                          bottom: 2,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: dark.withValues(alpha: 0.30),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                Icons.edit_rounded,
                                size: 10,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Stat Bar Mobile
class _StatBarMobile extends StatelessWidget {
  final UserProfile profile;
  final int totalRooms, tournamentRooms;
  const _StatBarMobile({
    required this.profile,
    this.totalRooms = 0,
    this.tournamentRooms = 0,
  });

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.border, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            _StatItem(
              emoji: '🎮',
              value: '${p.totalGames}',
              label: 'Main',
              color: const Color(0xFF3B82F6),
            ),
            _StatDivider(),
            _StatItem(
              emoji: '✅',
              value: '${p.totalCorrect}',
              label: 'Benar',
              color: AppTheme.success,
            ),
            _StatDivider(),
            _StatItem(
              emoji: '⭐',
              value: p.totalScore >= 1000
                  ? '${(p.totalScore / 1000).toStringAsFixed(1)}K'
                  : '${p.totalScore}',
              label: 'Poin',
              color: AppTheme.warning,
            ),
            if (p.accuracy != null) ...[
              _StatDivider(),
              _StatItem(
                emoji: '🎯',
                value: '${p.accuracy!.toStringAsFixed(0)}%',
                label: 'Akurat',
                color: const Color(0xFF8B5CF6),
              ),
            ],
            if (totalRooms > 0) ...[
              _StatDivider(),
              _StatItem(
                emoji: tournamentRooms > 0 ? '🏆' : '🏠',
                value: '$totalRooms',
                label: tournamentRooms > 0
                    ? '$tournamentRooms turnamen'
                    : 'Ruang',
                color: tournamentRooms > 0
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFF2B9AA1),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Action Buttons Mobile
class _ActionButtonsMobile extends StatelessWidget {
  final Color accent;
  final bool isSearching;
  final VoidCallback onCreateRoom;
  final VoidCallback onToggleSearch;

  const _ActionButtonsMobile({
    required this.accent,
    required this.isSearching,
    required this.onCreateRoom,
    required this.onToggleSearch,
  });

  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(accent)
        .withLightness(
      (HSLColor.fromColor(accent).lightness - 0.18).clamp(0.0, 1.0),
    )
        .toColor();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: _ActionBtn(
              icon: '🏠',
              label: 'Buat Ruang',
              sublabel: 'Jadilah host',
              isPrimary: true,
              primaryColor: accent,
              darkColor: dark,
              onTap: onCreateRoom,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 5,
            child: _ActionBtn(
              icon: isSearching ? '✕' : '🔍',
              label: isSearching ? 'Tutup' : 'Cari Ruang',
              sublabel: isSearching ? 'Batal cari' : 'Punya kode?',
              isPrimary: false,
              primaryColor: isSearching
                  ? AppTheme.textSecondary
                  : const Color(0xFFF59E0B),
              darkColor: isSearching
                  ? AppTheme.textHint
                  : const Color(0xFFD97706),
              onTap: onToggleSearch,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeaderMobile extends StatelessWidget {
  final String title, emoji;
  final int count;
  final Color accent;
  final Widget? trailing;
  final String? activeBadge;

  const _SectionHeaderMobile({
    required this.title,
    required this.emoji,
    required this.count,
    required this.accent,
    this.trailing,
    this.activeBadge,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1A2332),
              letterSpacing: -0.4,
            ),
          ),
          if (count > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
            ),
          ],
          if (activeBadge != null) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFD97706).withValues(alpha: 0.40),
                    blurRadius: 0,
                    offset: const Offset(0, 1.5),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    activeBadge!,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// WIDGET GLOBAL (DIGUNAKAN BERSAMA DI DESKTOP & MOBILE)
// ═══════════════════════════════════════════════════════════════

class _ActionBtn extends StatefulWidget {
  final String icon, label, sublabel;
  final bool isPrimary;
  final Color primaryColor, darkColor;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.isPrimary,
    required this.primaryColor,
    required this.darkColor,
    required this.onTap,
  });
  @override
  State<_ActionBtn> createState() => _ActionBtnState();
}

class _ActionBtnState extends State<_ActionBtn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.963,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.primaryColor;
    final d = widget.darkColor;
    final light = HSLColor.fromColor(c)
        .withLightness((HSLColor.fromColor(c).lightness + 0.22).clamp(0.0, 1.0))
        .toColor();

    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        _ctrl.forward();
      },
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () {
        _ctrl.reverse();
      },
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.isPrimary ? [light, c, d] : [c, d],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: d.withValues(alpha: 0.50),
                blurRadius: 0,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: c.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.hardEdge,
          child: Stack(
            children: [
              Positioned(
                top: -14,
                left: -14,
                right: -14,
                child: Container(
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.22),
                        Colors.white.withValues(alpha: 0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Text(widget.icon, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.label,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.2,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        widget.sublabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController ctrl;
  final FocusNode focus;
  final String error;
  final bool isLoading;
  final Color accent;
  final VoidCallback onSearch;
  final void Function(String) onChanged;

  const _SearchField({
    required this.ctrl,
    required this.focus,
    required this.error,
    required this.isLoading,
    required this.accent,
    required this.onSearch,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: error.isNotEmpty
              ? AppTheme.error.withValues(alpha: 0.5)
              : accent.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const SizedBox(width: 14),
              Text(
                '🔍',
                style: TextStyle(
                  fontSize: 17,
                  color: accent.withValues(alpha: 0.80),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: ctrl,
                  focusNode: focus,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => onSearch(),
                  onChanged: onChanged,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: AppTheme.textPrimary,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Masukkan kode ruang...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textHint,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
              GestureDetector(
                onTap: isLoading ? null : onSearch,
                child: Container(
                  margin: const EdgeInsets.all(8),
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [accent, AppTheme.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryDark.withValues(alpha: 0.50),
                        blurRadius: 0,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: isLoading
                      ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          if (error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Row(
                children: [
                  const Text('😕', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      error,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String emoji, value, label;
  final Color color;
  const _StatItem({
    required this.emoji,
    required this.value,
    required this.label,
    required this.color,
  });
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 17)),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: color,
            letterSpacing: -0.3,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color.withValues(alpha: 0.60),
            letterSpacing: 0.3,
          ),
        ),
      ],
    ),
  );
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 32, color: AppTheme.border);
}

class _EmptyRooms extends StatelessWidget {
  final Color accent;
  final bool isNewUser;
  final VoidCallback onTap;
  const _EmptyRooms({
    required this.accent,
    required this.isNewUser,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(accent)
        .withLightness(
      (HSLColor.fromColor(accent).lightness - 0.20).clamp(0.0, 1.0),
    )
        .toColor();
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.10),
                border: Border.all(
                  color: accent.withValues(alpha: 0.18),
                  width: 2,
                ),
              ),
              child: Center(
                child: Text(
                  isNewUser ? '👤' : '🎮',
                  style: const TextStyle(fontSize: 44),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isNewUser ? 'Siapa kamu? 🤔' : 'Belum ada ruang',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1E2C2D),
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isNewUser
                  ? 'Isi nama & pilih avatar dulu\nsebelum mulai main bareng!'
                  : 'Buat ruang kuis, bagikan kodenya,\ndan ajak teman bergabung!',
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accent, dark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: dark.withValues(alpha: 0.50),
                      blurRadius: 0,
                      offset: const Offset(0, 4),
                    ),
                    BoxShadow(
                      color: accent.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Text(
                  isNewUser ? '✏️  Atur Profil' : '🏠  Buat Ruang',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 28);
    path.quadraticBezierTo(
      size.width / 2,
      size.height + 14,
      size.width,
      size.height - 28,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_) => false;
}

class _NoisePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.07);
    const gap = 20.0;
    for (double x = 0; x < size.width + gap; x += gap) {
      for (double y = 0; y < size.height + gap; y += gap) {
        canvas.drawCircle(Offset(x, y), 1.3, p);
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}