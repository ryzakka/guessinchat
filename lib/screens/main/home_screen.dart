// Beranda adaptif: tindakan utama, gabung dengan kode, lalu ruang milik pemain.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/room.dart';
import '../../models/user_profile.dart';
import '../../widgets/lobby_design.dart';
import '../../widgets/live_lobby_room_tile.dart';
import '../../widgets/room_detail_sheet.dart';
import '../../widgets/create_room_sheet.dart';
import '../basic/basic_chat_screen.dart';
import '../tournament/tournament_screen.dart';
import '../profile/profile_screen.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';
import 'package:guessinchat/widgets/game_art.dart';

// ─────────────────────────────────────────────────────────────
// KONSTANTA WARNA BACKGROUND & BREAKPOINT
// ─────────────────────────────────────────────────────────────

// ═══════════════════════════════════════════════════════════════
// MAIN SCREEN STATE
// ═══════════════════════════════════════════════════════════════
class HomeScreen extends StatefulWidget {
  final UserProfile? sharedProfile;
  final void Function(UserProfile)? onProfileChanged;
  final VoidCallback? onExplore;
  const HomeScreen({
    super.key,
    this.sharedProfile,
    this.onProfileChanged,
    this.onExplore,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = Supabase.instance.client;

  UserProfile? _profile;
  bool _isLoadingProfile = true;
  late Stream<List<Map<String, dynamic>>> _roomsStream;

  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  bool _isSearching = false; // Hanya digunakan di Mobile
  bool _isSearchLoading = false;
  String _searchError = '';

  @override
  void initState() {
    super.initState();
    final uid = _db.auth.currentUser?.id ?? '';
    _roomsStream = _db
        .from('rooms')
        .stream(primaryKey: ['id'])
        .eq('host_id', uid)
        .order('created_at', ascending: false);

    if (widget.sharedProfile != null) {
      _profile = widget.sharedProfile;
      _isLoadingProfile = false;
    }
    _loadProfile();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.sharedProfile != null &&
        widget.sharedProfile != oldWidget.sharedProfile) {
      _profile = widget.sharedProfile;
      _isLoadingProfile = false;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // ── Data ─────────────────────────────────────────────────────
  Future<void> _loadProfile() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) {
      if (mounted) setState(() => _isLoadingProfile = false);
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
                  child: EmojiText('🔒', style: TextStyle(fontSize: 18)),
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
                    prefixIcon: const AppIcon(
                      Icons.key_rounded,
                      size: 17,
                      color: AppTheme.textHint,
                    ),
                    suffixIcon: GestureDetector(
                      onTap: () => set(() => pwVisible = !pwVisible),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: AppIcon(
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
                    AppIcon(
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
      content: EmojiText(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppTheme.primaryDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
  );

  void _reloadRooms() {
    final uid = _db.auth.currentUser?.id ?? '';
    setState(
          () => _roomsStream = _db
          .from('rooms')
          .stream(primaryKey: ['id'])
          .eq('host_id', uid)
          .order('created_at', ascending: false),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _roomsStream,
        builder: (context, snapshot) {
          final rooms = (snapshot.data ?? []).map(Room.fromJson).toList();
          return LobbyScrollPage(
            slivers: [
              SliverToBoxAdapter(
                child: LobbyPageHeader(
                  title: 'Beranda',
                  profile: _profile,
                  onProfile: _openProfile,
                ),
              ),
              SliverToBoxAdapter(
                child: HomeLobbyHero(
                  displayName: _profile?.displayName,
                  onCreate: _showCreateSheet,
                  onExplore: widget.onExplore ?? _toggleSearchMobile,
                  joinCard: JoinByCodeCard(
                    controller: _searchCtrl,
                    focusNode: _searchFocus,
                    loading: _isSearchLoading,
                    error: _searchError,
                    onJoin: _doSearch,
                    onChanged: (_) {
                      if (_searchError.isNotEmpty)
                        setState(() => _searchError = '');
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: LobbyStats(rooms: rooms.length, profile: _profile),
              ),
              if (!_isLoadingProfile &&
                  (_profile == null || _profile!.displayName == 'Pemain Baru'))
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                      ),
                      tileColor: WD.paperLight,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: const BorderSide(color: WD.edge, width: 1.3),
                      ),
                      leading: const AppIcon(
                        Icons.person_outline_rounded,
                        color: WD.ink,
                      ),
                      title: Text(
                        'Lengkapi profilmu',
                        style: WD.heading(size: 19),
                      ),
                      subtitle: Text(
                        'Pilih nama yang akan dilihat temanmu.',
                        style: WD.typed(size: 11.5, color: WD.textMuted),
                      ),
                      trailing: const AppIcon(
                        Icons.chevron_right_rounded,
                        color: WD.ink,
                      ),
                      onTap: _openProfile,
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: LobbySectionHeading(
                  title: 'Ruang saya',
                  count: rooms.length,
                  subtitle:
                  'Buka kembali ruangmu atau bagikan kodenya ke teman.',
                ),
              ),
              if (snapshot.hasError)
                SliverToBoxAdapter(
                  child: LobbyMessage(
                    title: 'Ruang belum bisa dimuat',
                    isError: true,
                    message: 'Periksa koneksi, lalu coba lagi.',
                    action: _reloadRooms,
                  ),
                )
              else if (!snapshot.hasData)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: TextBanner(TextBanners.memuat, width: 220),
                    ),
                  ),
                )
              else if (rooms.isEmpty)
                  SliverToBoxAdapter(
                    child: LobbyMessage(
                      title: 'Ruang pertamamu menunggu',
                      message: 'Buat ruang baru untuk mengajak teman bermain.',
                      action: _showCreateSheet,
                      actionLabel: 'Buat ruang',
                    ),
                  )
                else
                  SliverLobbyRooms(
                    rooms: rooms,
                    tileBuilder: (room) => LiveLobbyRoomTile(
                      key: ValueKey(room.code),
                      room: room,
                      owned: true,
                      onOpen: () => _showDetail(room),
                    ),
                  ),
            ],
          );
        },
      ),
    ),
  );
}