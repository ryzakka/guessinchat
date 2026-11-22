// Jelajah ruang adaptif dengan pencarian nama, filter, dan daftar ruang.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/room.dart';
import '../../models/user_profile.dart';
import '../../widgets/lobby_design.dart';
import '../../widgets/live_lobby_room_tile.dart';
import '../../widgets/explore_room_filters.dart';
import '../../widgets/game_art.dart';
import '../../widgets/room_detail_sheet.dart';
import '../basic/basic_chat_screen.dart';
import '../tournament/tournament_screen.dart';
import '../profile/profile_screen.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';

// ─────────────────────────────────────────────────────────────

enum _SortMode { newest, popular }

enum _RoomTypeFilter { all, regular, tournament }

const _kFilters = [
  _FilterDef('🌐', 'Semua', Color(0xFF2B9AA1), Color(0xFF1A7A80)),
  _FilterDef('🌍', 'Umum', Color(0xFF6366F1), Color(0xFF4338CA)),
  _FilterDef('🔬', 'Sains', Color(0xFF0EA5E9), Color(0xFF0369A1)),
  _FilterDef('🎬', 'Hiburan', Color(0xFFEC4899), Color(0xFF9D174D)),
  _FilterDef('⚽', 'Olahraga', Color(0xFF22C55E), Color(0xFF15803D)),
  _FilterDef('🏛️', 'Sejarah', Color(0xFFD97706), Color(0xFF92400E)),
  _FilterDef('🇮🇩', 'Indonesia', Color(0xFFEF4444), Color(0xFF991B1B)),
  _FilterDef('🎮', 'Game', Color(0xFF8B5CF6), Color(0xFF5B21B6)),
  _FilterDef('💻', 'Teknologi', Color(0xFF14B8A6), Color(0xFF0F766E)),
  _FilterDef('🍔', 'Makanan', Color(0xFFF97316), Color(0xFFC2410C)),
  _FilterDef('🌿', 'Alam', Color(0xFF10B981), Color(0xFF065F46)),
  _FilterDef('🎵', 'Musik', Color(0xFFA855F7), Color(0xFF6B21A8)),
  _FilterDef('📚', 'Sastra', Color(0xFF64748B), Color(0xFF334155)),
  _FilterDef('🧠', 'Logika', Color(0xFFF59E0B), Color(0xFF92400E)),
  _FilterDef('🌏', 'Geografi', Color(0xFF0EA5E9), Color(0xFF075985)),
  _FilterDef('🎨', 'Seni', Color(0xFFEC4899), Color(0xFF831843)),
  _FilterDef('🚀', 'Luar Angkasa', Color(0xFF6366F1), Color(0xFF312E81)),
];

class _FilterDef {
  final String emoji, label;
  final Color color, dark;
  const _FilterDef(this.emoji, this.label, this.color, this.dark);
}

// ═══════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════
class RoomListScreen extends StatefulWidget {
  final UserProfile? userProfile;
  final void Function(UserProfile)? onProfileChanged;
  const RoomListScreen({super.key, this.userProfile, this.onProfileChanged});
  @override
  State<RoomListScreen> createState() => _RoomListScreenState();
}

class _RoomListScreenState extends State<RoomListScreen> {
  final _db = Supabase.instance.client;
  UserProfile? _profile;

  String _filterCategory = '';
  _SortMode _sortMode = _SortMode.newest;
  _RoomTypeFilter _roomTypeFilter = _RoomTypeFilter.all;

  bool _isSearching = false;
  bool _isSearchLoading = false;
  String _searchError = '';
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();

  late Stream<List<Map<String, dynamic>>> _roomsStream;
  final Map<String, int> _playerCounts = {};
  final _nameSearchCtrl = TextEditingController();
  String _nameQuery = '';

  @override
  void initState() {
    super.initState();
    _profile = widget.userProfile;
    _roomsStream = _db
        .from('rooms')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);
  }

  @override
  void didUpdateWidget(RoomListScreen old) {
    super.didUpdateWidget(old);
    if (widget.userProfile != old.userProfile) {
      setState(() => _profile = widget.userProfile);
    }
  }

  @override
  void dispose() {
    _nameSearchCtrl.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  List<Room> _applyFilter(List<Room> rooms) {
    var result = rooms;
    if (_roomTypeFilter == _RoomTypeFilter.tournament) {
      result = result.where((r) => r.isTournamentRoom).toList();
    } else if (_roomTypeFilter == _RoomTypeFilter.regular) {
      result = result.where((r) => !r.isTournamentRoom).toList();
    }

    if (_filterCategory.isNotEmpty) {
      result = result.where((r) {
        final cats = [
          r.preferredCategory ?? '',
          if (r.isTournamentRoom) r.nextTournamentCategory,
        ];
        String stripped(String s) => s
            .replaceAll(RegExp(r'[^\w\s]', unicode: true), '')
            .trim()
            .toLowerCase();
        final ft = stripped(_filterCategory);
        return cats.any((c) {
          if (c.isEmpty) return false;
          final ct = stripped(c);
          return ct == ft || ct.contains(ft) || ft.contains(ct);
        });
      }).toList();
    }
    if (_nameQuery.trim().isNotEmpty) {
      final query = _nameQuery.trim().toLowerCase();
      result = result
          .where(
            (room) => '${room.name} ${room.hostName} ${room.code}'
            .toLowerCase()
            .contains(query),
      )
          .toList();
    }
    if (_sortMode == _SortMode.popular) {
      result = List.from(result)
        ..sort(
              (a, b) => (_playerCounts[b.code] ?? 0).compareTo(
            _playerCounts[a.code] ?? 0,
          ),
        );
    }
    return result;
  }

  void _toggleSearch() {
    HapticFeedback.mediumImpact();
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

  void _toggleSort() {
    HapticFeedback.selectionClick();
    setState(
          () => _sortMode = _sortMode == _SortMode.newest
          ? _SortMode.popular
          : _SortMode.newest,
    );
  }

  Future<void> _doSearch() async {
    final code = _searchCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _searchError = 'Masukkan kode arena');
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
      _showDetail(room);
    } catch (_) {
      if (mounted)
        setState(() {
          _searchError = 'Koneksi bermasalah 😥';
          _isSearchLoading = false;
        });
    }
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

  void _showDetail(Room room) {
    if (_profile == null || _profile!.displayName == 'Pemain Baru') {
      _snack('Lengkapi profilmu dulu! 👆');
      _openProfile();
      return;
    }
    showRoomDetailSheet(
      context: context,
      room: room,
      mode: RoomDetailMode.guest,
      onEnter: () {
        Navigator.pop(context);
        _enterRoom(room);
      },
    );
  }

  void _enterRoom(Room room) {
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
        transitionsBuilder: (_, a, __, c) =>
            FadeTransition(opacity: a, child: c),
        transitionDuration: const Duration(milliseconds: 220),
      ),
    );
  }

  void _openProfile() => Navigator.push(
    context,
    PageRouteBuilder(
      pageBuilder: (_, a, __) => ProfileScreen(
        onProfileSaved: (p) {
          setState(() => _profile = p);
          widget.onProfileChanged?.call(p);
        },
      ),
      transitionsBuilder: (_, a, __, c) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: c,
      ),
      transitionDuration: const Duration(milliseconds: 300),
    ),
  );

  void _showPassDialog(Room room) {
    final pwCtrl = TextEditingController();
    bool isError = false, isChecking = false, visible = false;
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
                  obscureText: !visible,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(color: AppTheme.textPrimary),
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
                      onTap: () => set(() => visible = !visible),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: AppIcon(
                          visible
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

  void _openCategorySheet() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: WD.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
        side: BorderSide(color: WD.edge, width: 1.5),
      ),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pilih kategori',
                      style: WD.heading(size: 26, weight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const AppIcon(Icons.close_rounded, color: WD.ink),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _kFilters.length,
                itemBuilder: (_, index) {
                  final category = _kFilters[index];
                  final selected = _filterCategory.isEmpty
                      ? index == 0
                      : _filterCategory == category.label;
                  return ListTile(
                    selected: selected,
                    selectedTileColor: const Color(0xFFDCE6C8),
                    leading: Text(
                      category.emoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                    title: Text(
                      category.label,
                      style: WD.heading(size: 19),
                    ),
                    trailing: selected
                        ? const AppIcon(Icons.check_rounded, color: WD.ink)
                        : null,
                    onTap: () {
                      setState(
                            () =>
                        _filterCategory = index == 0 ? '' : category.label,
                      );
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _reloadRooms() => setState(
        () => _roomsStream = _db
        .from('rooms')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false),
  );

  void _clearFilters() => setState(() {
    _filterCategory = '';
    _roomTypeFilter = _RoomTypeFilter.all;
    _nameQuery = '';
    _nameSearchCtrl.clear();
  });

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _roomsStream,
        builder: (context, snapshot) {
          final allRooms = (snapshot.data ?? []).map(Room.fromJson).toList();
          final rooms = _applyFilter(allRooms);
          return LobbyScrollPage(
            slivers: [
              SliverToBoxAdapter(
                child: LobbyPageHeader(
                  title: 'Jelajah ruang',
                  profile: _profile,
                  onProfile: _openProfile,
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: PaperPanel(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const FoxArt(FoxPose.pointing, size: 52),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Cari teman, pilih tantanganmu.',
                            style: WD.hand(size: 24),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: LobbySectionHeading(
                        title: 'Temukan teman main.',
                        subtitle:
                        'Pilih ruang yang cocok atau masuk dengan kode undangan.',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Gabung dengan kode',
                      child: IconButton.outlined(
                        key: const ValueKey('toggle-code-search'),
                        style: IconButton.styleFrom(
                          foregroundColor: WD.paperLight,
                          minimumSize: const Size(48, 48),
                          side: const BorderSide(color: WD.paperDark),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        onPressed: _toggleSearch,
                        icon: AppIcon(
                          _isSearching
                              ? Icons.close_rounded
                              : Icons.login_rounded,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_isSearching)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: JoinByCodeCard(
                      controller: _searchCtrl,
                      focusNode: _searchFocus,
                      onJoin: _doSearch,
                      error: _searchError,
                      loading: _isSearchLoading,
                      onChanged: (_) {
                        if (_searchError.isNotEmpty)
                          setState(() => _searchError = '');
                      },
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: ExploreRoomFilters(
                  controller: _nameSearchCtrl,
                  onSearchChanged: (value) =>
                      setState(() => _nameQuery = value),
                  selectedType: switch (_roomTypeFilter) {
                    _RoomTypeFilter.regular => 'regular',
                    _RoomTypeFilter.tournament => 'tournament',
                    _ => 'all',
                  },
                  onTypeChanged: (value) => setState(
                        () => _roomTypeFilter = switch (value) {
                      'regular' => _RoomTypeFilter.regular,
                      'tournament' => _RoomTypeFilter.tournament,
                      _ => _RoomTypeFilter.all,
                    },
                  ),
                  category: _filterCategory,
                  onCategory: _openCategorySheet,
                  sortLabel: _sortMode == _SortMode.newest
                      ? 'Terbaru'
                      : 'Teramai',
                  onSort: _toggleSort,
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    '${rooms.length} ruang ditampilkan',
                    style: WD.typed(size: 12, color: WD.paperDark),
                  ),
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
                      title: allRooms.isEmpty
                          ? 'Belum ada ruang terbuka'
                          : 'Ruang tidak ditemukan',
                      message: allRooms.isEmpty
                          ? 'Minta kode ruang dari teman atau buat ruang dari Beranda.'
                          : 'Coba kata kunci atau kategori lain.',
                      action: allRooms.isEmpty ? null : _clearFilters,
                      actionLabel: 'Hapus filter',
                      icon: Icons.search_rounded,
                    ),
                  )
                else
                  SliverLobbyRooms(
                    rooms: rooms,
                    tileBuilder: (room) => LiveLobbyRoomTile(
                      key: ValueKey(room.code),
                      room: room,
                      onOpen: () => _showDetail(room),
                      owned:
                      room.hostId != null && room.hostId == _profile?.userId,
                      onCountChanged: (count) {
                        if (_playerCounts[room.code] == count) return;
                        _playerCounts[room.code] = count;
                        if (_sortMode == _SortMode.popular)
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) setState(() {});
                          });
                      },
                    ),
                  ),
            ],
          );
        },
      ),
    ),
  );
}