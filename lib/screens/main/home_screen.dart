import '../../services/room_directory.dart';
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
    _roomsStream = roomDirectory(_db, hostId: uid);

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
      pageBuilder: (_, a, _) => ProfileScreen(
        onProfileSaved: (p) {
          setState(() => _profile = p);
          widget.onProfileChanged?.call(p);
        },
      ),
      transitionsBuilder: (_, anim, _, child) => SlideTransition(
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
    bool spectator = false,
    String? hostId,
  }) async {
    if (_profile == null) return;
    await Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, _) => isTournamentRoom
            ? TournamentScreen(
                userName: _profile!.displayName,
                userProfile: _profile!,
                roomCode: code,
                spectator: spectator,
                hostId: hostId,
                roomName: name,
                roomIcon: icon,
                roomColor: color,
              )
            : BasicChatScreen(
                userName: _profile!.displayName,
                userProfile: _profile!,
                roomCode: code,
                spectator: spectator,
                hostId: hostId,
                roomName: name,
                roomIcon: icon,
                roomColor: color,
              ),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 200),
      ),
    );
    if (!mounted) return;
    _reloadRooms();
    await _loadProfile();
  }

  void _showDetail(Room room) => showRoomDetailSheet(
    context: context,
    room: room,
    mode: room.hostId == _db.auth.currentUser?.id && room.hostId != null
        ? RoomDetailMode.host
        : RoomDetailMode.guest,
    onEnter: (spectator) {
      Navigator.pop(context);
      _goChat(
        room.code,
        room.name,
        icon: room.roomIcon,
        color: room.roomColor,
        isTournamentRoom: room.isTournamentRoom,
        hostId: room.hostId,
        spectator: spectator,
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
      if (mounted) _reloadRooms();
    } catch (_) {
      if (mounted) {
        _snack('Ruang gagal dihapus. Periksa koneksi dan izin host.');
      }
    }
  }

  void _joinRoom(Room room) {
    if (_profile == null || _profile!.displayName == 'Pemain Baru') {
      _snack('Lengkapi profilmu dulu! 👆');
      _openProfile();
      return;
    }
    _showDetail(room);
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
          .select(Room.publicFields)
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
            hostId: _db.auth.currentUser?.id,
          ),
    );
  }

  void _snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: EmojiText(
        msg,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppTheme.primaryDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
  );

  void _reloadRooms() {
    final uid = _db.auth.currentUser?.id ?? '';
    setState(() => _roomsStream = roomDirectory(_db, hostId: uid));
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
                  avatar: _profile?.avatarEmoji,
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
                      if (_searchError.isNotEmpty) {
                        setState(() => _searchError = '');
                      }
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
                        borderRadius: BorderRadius.circular(14),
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
                    onOpen: () => _joinRoom(room),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
