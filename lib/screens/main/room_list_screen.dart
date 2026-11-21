// lib/screens/main/room_list_screen.dart
// Jelajah Ruang v9.0 — "Polished Arena" Redesign (Responsive Mobile & Windows)
//
// Perubahan utama:
//   • Mendukung Layout Windows (Desktop) via LayoutBuilder.
//   • Mode Desktop: Menggunakan SliverGrid, Header bergaya banner lurus,
//     dan Filter Bar sebaris yang menggabungkan Segment Control & Dropdown.
//   • Mode Mobile: Tetap menggunakan list, header melengkung.

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/room.dart';
import '../../models/user_profile.dart';
import '../../widgets/room_card.dart';
import '../../widgets/room_detail_sheet.dart';
import '../basic/basic_chat_screen.dart';
import '../tournament/tournament_screen.dart';
import '../profile/profile_screen.dart';
import 'package:guessinchat/app_theme.dart';

// ─────────────────────────────────────────────────────────────
const _kBg = AppTheme.quizBg;
const double _kDesktopBreakpoint = 960.0; // Titik batas layar Windows/Desktop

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

class _TickerEvent {
  final String message, emoji;
  _TickerEvent(this.message, this.emoji);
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

class _RoomListScreenState extends State<RoomListScreen>
    with TickerProviderStateMixin {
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
  StreamSubscription<List<Map<String, dynamic>>>? _roomsSub;
  late final AnimationController _entryCtrl;

  final Map<String, int> _playerCounts = {};
  final List<_TickerEvent> _tickerEvents = [];
  int _tickerIdx = 0;
  Timer? _tickerTimer;
  final Set<String> _knownCodes = {};

  @override
  void initState() {
    super.initState();
    _profile = widget.userProfile;
    _roomsStream = _db
        .from('rooms')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _seedTicker();
    _startTickerTimer();
    _roomsSub = _roomsStream.listen((data) {
      for (final j in data) {
        final code = j['code'] as String? ?? '';
        final name = j['name'] as String? ?? '';
        final icon = j['room_icon'] as String? ?? '🎮';
        final isTournament = j['is_tournament_room'] == true;
        if (code.isNotEmpty && !_knownCodes.contains(code)) {
          if (_knownCodes.isNotEmpty) {
            _addTicker(
              isTournament
                  ? 'Ruang turnamen "$name" baru dibuka!'
                  : 'Ruang baru "$name" dibuat!',
              isTournament ? '🏆' : icon,
            );
          }
          _knownCodes.add(code);
        }
      }
    });
  }

  void _seedTicker() {
    _tickerEvents.addAll([
      _TickerEvent('Arena terbuka — siap bertanding?', '🎯'),
      _TickerEvent('Turnamen menanti, rebut podium!', '🏆'),
      _TickerEvent('Kuis seru sedang berlangsung!', '🎉'),
      _TickerEvent('Kategori Sains lagi ramai nih', '🔬'),
      _TickerEvent('Ruang turnamen aktif sekarang', '⚡'),
    ]);
  }

  void _startTickerTimer() {
    _tickerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _tickerEvents.isEmpty) return;
      setState(() => _tickerIdx = (_tickerIdx + 1) % _tickerEvents.length);
    });
  }

  void _addTicker(String msg, String emoji) {
    _tickerEvents.insert(0, _TickerEvent(msg, emoji));
    if (_tickerEvents.length > 20) _tickerEvents.removeLast();
    _tickerIdx = 0;
    Future.microtask(() {
      if (mounted) setState(() {});
    });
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
    _roomsSub?.cancel();
    _entryCtrl.dispose();
    _tickerTimer?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Widget _stagger(int i, Widget child) {
    final s = (i * 0.07).clamp(0.0, 0.56);
    final e = (s + 0.50).clamp(0.0, 1.0);
    final cv = Interval(s, e, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: CurvedAnimation(parent: _entryCtrl, curve: cv),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _entryCtrl, curve: cv)),
        child: child,
      ),
    );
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

  _FilterDef get _activeFilter => _filterCategory.isEmpty
      ? _kFilters.first
      : _kFilters.firstWhere(
        (f) => f.label == _filterCategory,
    orElse: () => _kFilters.first,
  );

  Color _hex(String h) {
    try {
      return Color(int.parse(h.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppTheme.primary;
    }
  }

  int get _totalLive => _playerCounts.values.fold(0, (a, b) => a + b);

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
      content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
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
                    prefixIcon: const Icon(
                      Icons.key_rounded,
                      size: 17,
                      color: AppTheme.textHint,
                    ),
                    suffixIcon: GestureDetector(
                      onTap: () => set(() => visible = !visible),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Icon(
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

  void _openCategorySheet() {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _CategorySheet(
        current: _filterCategory,
        onSelect: (label) {
          HapticFeedback.selectionClick();
          setState(() => _filterCategory = label == 'Semua' ? '' : label);
          Navigator.pop(context);
        },
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // ADAPTIVE BUILD
  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final accent = _profile != null
        ? _hex(_profile!.avatarColor)
        : AppTheme.primary;
    final topPad = MediaQuery.of(context).padding.top;
    final liveTotal = _totalLive;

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
                final allRooms = snap.hasData
                    ? snap.data!.map((r) => Room.fromJson(r)).toList()
                    : <Room>[];
                final rooms = _applyFilter(allRooms);
                final loading = !snap.hasData;
                final tourCount = allRooms
                    .where((r) => r.isTournamentRoom)
                    .length;
                final activeTourn = allRooms
                    .where((r) => r.isTournamentRoom && r.tournamentMode)
                    .length;
                final regCount = allRooms
                    .where((r) => !r.isTournamentRoom)
                    .length;

                // ── LAYOUT WINDOWS/DESKTOP ──
                if (isDesktop) {
                  // Konten dibatasi 1200 px & dipusatkan (selaras dengan Beranda)
                  final hPad = math.max(32.0, (constraints.maxWidth - 1200) / 2);
                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // Header Desktop Lurus (dengan Search terintegrasi)
                      SliverToBoxAdapter(
                        child: _stagger(
                          0,
                          _DesktopHeader(
                            hPad: hPad,
                            accent: accent,
                            topPad: topPad,
                            totalRooms: allRooms.length,
                            liveCount: liveTotal,
                            activeTournCount: activeTourn,
                            tickerEvents: _tickerEvents,
                            tickerIdx: _tickerIdx,
                            searchCtrl: _searchCtrl,
                            searchFocus: _searchFocus,
                            searchError: _searchError,
                            isSearchLoading: _isSearchLoading,
                            onSearch: _doSearch,
                            onSearchChanged: (_) {
                              if (_searchError.isNotEmpty)
                                setState(() => _searchError = '');
                            },
                          ),
                        ),
                      ),

                      // Desktop Filter Bar Gabungan
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _DesktopFilterBarDelegate(
                          hPad: hPad,
                          filterCategory: _filterCategory,
                          activeFilter: _activeFilter,
                          sortMode: _sortMode,
                          roomTypeFilter: _roomTypeFilter,
                          roomCount: rooms.length,
                          allCount: allRooms.length,
                          regularCount: regCount,
                          tournamentCount: tourCount,
                          activeTourCount: activeTourn,
                          loading: loading,
                          onOpenSheet: _openCategorySheet,
                          onSortToggle: _toggleSort,
                          onTypeChanged: (t) {
                            HapticFeedback.selectionClick();
                            setState(() => _roomTypeFilter = t);
                          },
                          onClearFilter: () {
                            HapticFeedback.selectionClick();
                            setState(() => _filterCategory = '');
                          },
                        ),
                      ),

                      // Konten Desktop (Grid atau Empty/Loading)
                      if (snap.hasError)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _ErrorState(
                            onRetry: () => setState(() {
                              _roomsStream = _db
                                  .from('rooms')
                                  .stream(primaryKey: ['id'])
                                  .order('created_at', ascending: false);
                            }),
                          ),
                        )
                      else if (loading)
                        SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: hPad,
                            vertical: 16,
                          ),
                          sliver: SliverGrid(
                            gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 380,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 16,
                              mainAxisExtent: 110,
                            ),
                            delegate: SliverChildBuilderDelegate(
                                  (_, i) => _stagger(i, _ShimmerCard(index: i)),
                              childCount: 8,
                            ),
                          ),
                        )
                      else if (rooms.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _EmptyState(
                              filterLabel: _filterCategory,
                              roomTypeFilter: _roomTypeFilter,
                              accent: accent,
                              onClearFilter: () => setState(() {
                                _filterCategory = '';
                                _roomTypeFilter = _RoomTypeFilter.all;
                              }),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.symmetric(
                              horizontal: hPad,
                              vertical: 24,
                            ),
                            sliver: SliverGrid(
                              gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 380,
                                mainAxisSpacing: 16,
                                crossAxisSpacing: 16,
                                mainAxisExtent: 110,
                              ),
                              delegate: SliverChildBuilderDelegate((_, i) {
                                final room = rooms[i];
                                return _stagger(
                                  2 + (i % 5),
                                  _LiveCard(
                                    key: ValueKey(room.code),
                                    room: room,
                                    isOwned: _profile?.userId == room.hostId,
                                    onJoin: () => _showDetail(room),
                                    onCountChanged: (count) {
                                      final prev = _playerCounts[room.code] ?? 0;
                                      if (prev != count) {
                                        _playerCounts[room.code] = count;
                                        Future.microtask(() {
                                          if (!mounted) return;
                                          if (count > prev) {
                                            _addTicker(
                                              room.isTournamentRoom
                                                  ? 'Peserta baru di turnamen "${room.name}"'
                                                  : 'Ada yang masuk ke "${room.name}"',
                                              room.roomIcon,
                                            );
                                          } else {
                                            setState(() {});
                                          }
                                        });
                                      }
                                    },
                                  ),
                                );
                              }, childCount: rooms.length),
                            ),
                          ),
                    ],
                  );
                }

                // ── LAYOUT PONSEL/MOBILE ──
                return CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _stagger(
                        0,
                        _Header(
                          accent: accent,
                          topPad: topPad,
                          totalRooms: allRooms.length,
                          liveCount: liveTotal,
                          activeTournCount: activeTourn,
                          isSearching: _isSearching,
                          onSearchToggle: _toggleSearch,
                          tickerEvents: _tickerEvents,
                          tickerIdx: _tickerIdx,
                          searchCtrl: _searchCtrl,
                          searchFocus: _searchFocus,
                          searchError: _searchError,
                          isSearchLoading: _isSearchLoading,
                          onSearch: _doSearch,
                          onSearchChanged: (_) {
                            if (_searchError.isNotEmpty)
                              setState(() => _searchError = '');
                          },
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _stagger(
                        1,
                        _TypeSegment(
                          current: _roomTypeFilter,
                          allCount: allRooms.length,
                          regularCount: regCount,
                          tournamentCount: tourCount,
                          activeTourCount: activeTourn,
                          onChanged: (t) {
                            HapticFeedback.selectionClick();
                            setState(() => _roomTypeFilter = t);
                          },
                        ),
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _FilterBarDelegate(
                        filterCategory: _filterCategory,
                        activeFilter: _activeFilter,
                        sortMode: _sortMode,
                        roomCount: rooms.length,
                        loading: loading,
                        onOpenSheet: _openCategorySheet,
                        onSortToggle: _toggleSort,
                        onClearFilter: () {
                          HapticFeedback.selectionClick();
                          setState(() => _filterCategory = '');
                        },
                      ),
                    ),
                    if (snap.hasError)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _ErrorState(
                          onRetry: () => setState(() {
                            _roomsStream = _db
                                .from('rooms')
                                .stream(primaryKey: ['id'])
                                .order('created_at', ascending: false);
                          }),
                        ),
                      )
                    else if (loading)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                                (_, i) => _stagger(i, _ShimmerCard(index: i)),
                            childCount: 6,
                          ),
                        ),
                      )
                    else if (rooms.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _EmptyState(
                            filterLabel: _filterCategory,
                            roomTypeFilter: _roomTypeFilter,
                            accent: accent,
                            onClearFilter: () => setState(() {
                              _filterCategory = '';
                              _roomTypeFilter = _RoomTypeFilter.all;
                            }),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate((_, i) {
                              final room = rooms[i];
                              return _stagger(
                                2 + (i % 5),
                                _LiveCard(
                                  key: ValueKey(room.code),
                                  room: room,
                                  isOwned: _profile?.userId == room.hostId,
                                  onJoin: () => _showDetail(room),
                                  onCountChanged: (count) {
                                    final prev = _playerCounts[room.code] ?? 0;
                                    if (prev != count) {
                                      _playerCounts[room.code] = count;
                                      Future.microtask(() {
                                        if (!mounted) return;
                                        if (count > prev) {
                                          _addTicker(
                                            room.isTournamentRoom
                                                ? 'Peserta baru di turnamen "${room.name}"'
                                                : 'Ada yang masuk ke "${room.name}"',
                                            room.roomIcon,
                                          );
                                        } else {
                                          setState(() {});
                                        }
                                      });
                                    }
                                  },
                                ),
                              );
                            }, childCount: rooms.length),
                          ),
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
}

// ══════════════════════════════════════════════════════════════
// DESKTOP WIDGETS
// ══════════════════════════════════════════════════════════════

// Header Khusus Desktop: Tidak melengkung dan search langsung terintegrasi
class _DesktopHeader extends StatefulWidget {
  final Color accent;
  final double topPad, hPad;
  final int totalRooms, liveCount, activeTournCount, tickerIdx;
  final bool isSearchLoading;
  final String searchError;
  final VoidCallback onSearch;
  final List<_TickerEvent> tickerEvents;
  final TextEditingController searchCtrl;
  final FocusNode searchFocus;
  final void Function(String) onSearchChanged;

  const _DesktopHeader({
    required this.hPad,
    required this.accent,
    required this.topPad,
    required this.totalRooms,
    required this.liveCount,
    required this.activeTournCount,
    required this.tickerEvents,
    required this.tickerIdx,
    required this.searchCtrl,
    required this.searchFocus,
    required this.searchError,
    required this.isSearchLoading,
    required this.onSearch,
    required this.onSearchChanged,
  });

  @override
  State<_DesktopHeader> createState() => _DesktopHeaderState();
}

class _DesktopHeaderState extends State<_DesktopHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tickAnim;

  Color get _dark => HSLColor.fromColor(widget.accent)
      .withLightness(
    (HSLColor.fromColor(widget.accent).lightness - 0.18).clamp(0, 1.0),
  )
      .toColor();
  Color get _light => HSLColor.fromColor(widget.accent)
      .withLightness(
    (HSLColor.fromColor(widget.accent).lightness + 0.18).clamp(0, 1.0),
  )
      .withSaturation(
    (HSLColor.fromColor(widget.accent).saturation - 0.06).clamp(0, 1.0),
  )
      .toColor();

  @override
  void initState() {
    super.initState();
    _tickAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void didUpdateWidget(_DesktopHeader old) {
    super.didUpdateWidget(old);
    if (old.tickerIdx != widget.tickerIdx) _tickAnim.forward(from: 0);
  }

  @override
  void dispose() {
    _tickAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.tickerEvents.isNotEmpty
        ? widget.tickerEvents[widget.tickerIdx % widget.tickerEvents.length]
        : null;

    return Container(
      padding: EdgeInsets.fromLTRB(widget.hPad, widget.topPad + 24, widget.hPad, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_light, widget.accent, _dark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _NoisePainter())),
          Positioned(
            right: -18,
            top: -18,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Kiri: Judul dan Statistik
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Jelajah Ruang',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.5,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _StatPill(
                          emoji: '🏠',
                          value: '${widget.totalRooms}',
                          label: 'arena total',
                        ),
                        const SizedBox(width: 8),
                        _StatPill(
                          emoji: '👥',
                          value: '${widget.liveCount}',
                          label: 'online sekarang',
                          highlight: widget.liveCount > 0,
                        ),
                        if (widget.activeTournCount > 0) ...[
                          const SizedBox(width: 8),
                          _StatPill(
                            emoji: '⚡',
                            value: '${widget.activeTournCount}',
                            label: 'turnamen aktif',
                            gold: true,
                          ),
                        ],
                      ],
                    ),
                    if (event != null) ...[
                      const SizedBox(height: 12),
                      FadeTransition(
                        opacity: CurvedAnimation(
                          parent: _tickAnim,
                          curve: Curves.easeOut,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.8),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${event.emoji} ${event.message}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Kanan: Search bar selalu tampil
              SizedBox(
                width: 350,
                child: _SearchField(
                  ctrl: widget.searchCtrl,
                  focus: widget.searchFocus,
                  error: widget.searchError,
                  isLoading: widget.isSearchLoading,
                  accent: widget.accent,
                  onSearch: widget.onSearch,
                  onChanged: widget.onSearchChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Delegate Sticky Filter Desktop yang menggabungkan Filter Bar dan TypeSegment
class _DesktopFilterBarDelegate extends SliverPersistentHeaderDelegate {
  final String filterCategory;
  final _FilterDef activeFilter;
  final _SortMode sortMode;
  final _RoomTypeFilter roomTypeFilter;
  final int roomCount, allCount, regularCount, tournamentCount, activeTourCount;
  final bool loading;
  final double hPad;
  final VoidCallback onOpenSheet, onSortToggle, onClearFilter;
  final void Function(_RoomTypeFilter) onTypeChanged;

  const _DesktopFilterBarDelegate({
    required this.hPad,
    required this.filterCategory,
    required this.activeFilter,
    required this.sortMode,
    required this.roomTypeFilter,
    required this.roomCount,
    required this.allCount,
    required this.regularCount,
    required this.tournamentCount,
    required this.activeTourCount,
    required this.loading,
    required this.onOpenSheet,
    required this.onSortToggle,
    required this.onTypeChanged,
    required this.onClearFilter,
  });

  @override
  double get minExtent => 64;
  @override
  double get maxExtent => 64;

  @override
  bool shouldRebuild(_DesktopFilterBarDelegate o) =>
      o.filterCategory != filterCategory ||
          o.hPad != hPad ||
          o.sortMode != sortMode ||
          o.roomTypeFilter != roomTypeFilter ||
          o.roomCount != roomCount ||
          o.loading != loading;

  bool get _hasFilter => filterCategory.isNotEmpty;

  @override
  Widget build(BuildContext ctx, double shrink, bool overlaps) {
    return SizedBox.expand(
      child: Container(
        decoration: BoxDecoration(
          color: _kBg,
          border: Border(
            bottom: BorderSide(
              color: AppTheme.border.withValues(alpha: 0.8),
              width: 1.5,
            ),
          ),
          boxShadow: overlaps
              ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ]
              : [],
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          child: Row(
            children: [
              // Kiri: Segmented Control
              Container(
                height: 44,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border, width: 1.2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _DesktopSegTab(
                      label: 'Semua',
                      emoji: '🌐',
                      count: allCount,
                      active: roomTypeFilter == _RoomTypeFilter.all,
                      color: AppTheme.primary,
                      dark: AppTheme.primaryDark,
                      onTap: () => onTypeChanged(_RoomTypeFilter.all),
                    ),
                    _DesktopSegTab(
                      label: 'Biasa',
                      emoji: '💬',
                      count: regularCount,
                      active: roomTypeFilter == _RoomTypeFilter.regular,
                      color: const Color(0xFF6366F1),
                      dark: const Color(0xFF4338CA),
                      onTap: () => onTypeChanged(_RoomTypeFilter.regular),
                    ),
                    _DesktopSegTab(
                      label: 'Turnamen',
                      emoji: '🏆',
                      count: tournamentCount,
                      active: roomTypeFilter == _RoomTypeFilter.tournament,
                      color: const Color(0xFFF59E0B),
                      dark: const Color(0xFF92400E),
                      liveDot: activeTourCount > 0,
                      onTap: () => onTypeChanged(_RoomTypeFilter.tournament),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Kanan: Hasil Count
              if (!loading)
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Text(
                    key: ValueKey(roomCount),
                    '$roomCount arena',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _hasFilter ? activeFilter.color : AppTheme.textHint,
                    ),
                  ),
                )
              else
                Container(
                  width: 50,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppTheme.border,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              const SizedBox(width: 16),

              // Dropdown Kategori
              GestureDetector(
                onTap: onOpenSheet,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: _hasFilter
                        ? LinearGradient(
                      colors: [activeFilter.color, activeFilter.dark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                        : null,
                    color: _hasFilter ? null : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: _hasFilter
                        ? null
                        : Border.all(color: AppTheme.border, width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        activeFilter.emoji,
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _hasFilter ? activeFilter.label : 'Kategori Kuis',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: _hasFilter
                              ? Colors.white
                              : AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: _hasFilter
                            ? Colors.white.withValues(alpha: 0.80)
                            : AppTheme.textHint,
                      ),
                    ],
                  ),
                ),
              ),

              if (_hasFilter) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onClearFilter,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: activeFilter.color.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: activeFilter.color.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: activeFilter.color,
                    ),
                  ),
                ),
              ],

              const SizedBox(width: 12),
              Container(width: 1, height: 24, color: AppTheme.border),
              const SizedBox(width: 12),

              // Sort Toggle
              GestureDetector(
                onTap: onSortToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: sortMode == _SortMode.popular
                        ? const Color(0xFFEF4444).withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: sortMode == _SortMode.popular
                          ? const Color(0xFFEF4444).withValues(alpha: 0.35)
                          : AppTheme.border,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        sortMode == _SortMode.newest
                            ? Icons.schedule_rounded
                            : Icons.local_fire_department_rounded,
                        size: 16,
                        color: sortMode == _SortMode.popular
                            ? const Color(0xFFEF4444)
                            : AppTheme.textHint,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        sortMode == _SortMode.newest
                            ? 'Urut Terbaru'
                            : 'Terpopuler',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: sortMode == _SortMode.popular
                              ? const Color(0xFFEF4444)
                              : AppTheme.textHint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Tab Segment untuk Desktop (Tidak Expanded, menyesuaikan konten)
class _DesktopSegTab extends StatelessWidget {
  final String label, emoji;
  final int count;
  final bool active, liveDot;
  final Color color, dark;
  final VoidCallback onTap;

  const _DesktopSegTab({
    required this.label,
    required this.emoji,
    required this.count,
    required this.active,
    required this.color,
    required this.dark,
    required this.onTap,
    this.liveDot = false,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: active
            ? LinearGradient(
          colors: [color, dark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        )
            : null,
        borderRadius: BorderRadius.circular(9),
        boxShadow: active
            ? [
          BoxShadow(
            color: dark.withValues(alpha: 0.35),
            blurRadius: 0,
            offset: const Offset(0, 2),
          ),
        ]
            : null,
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: active ? Colors.white : AppTheme.textSecondary,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: active
                      ? Colors.white.withValues(alpha: 0.25)
                      : color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: active ? Colors.white : color,
                  ),
                ),
              ),
            ],
            if (liveDot) ...[
              const SizedBox(width: 4),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? Colors.white : const Color(0xFFF59E0B),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.7),
                      blurRadius: 4,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// MOBILE WIDGETS
// ══════════════════════════════════════════════════════════════

class _Header extends StatefulWidget {
  final Color accent;
  final double topPad;
  final int totalRooms, liveCount, activeTournCount, tickerIdx;
  final bool isSearching, isSearchLoading;
  final String searchError;
  final VoidCallback onSearchToggle, onSearch;
  final List<_TickerEvent> tickerEvents;
  final TextEditingController searchCtrl;
  final FocusNode searchFocus;
  final void Function(String) onSearchChanged;

  const _Header({
    required this.accent,
    required this.topPad,
    required this.totalRooms,
    required this.liveCount,
    required this.activeTournCount,
    required this.isSearching,
    required this.onSearchToggle,
    required this.tickerEvents,
    required this.tickerIdx,
    required this.searchCtrl,
    required this.searchFocus,
    required this.searchError,
    required this.isSearchLoading,
    required this.onSearch,
    required this.onSearchChanged,
  });

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> with SingleTickerProviderStateMixin {
  late final AnimationController _tickAnim;

  Color get _dark => HSLColor.fromColor(widget.accent)
      .withLightness(
    (HSLColor.fromColor(widget.accent).lightness - 0.18).clamp(0, 1.0),
  )
      .toColor();
  Color get _light => HSLColor.fromColor(widget.accent)
      .withLightness(
    (HSLColor.fromColor(widget.accent).lightness + 0.18).clamp(0, 1.0),
  )
      .withSaturation(
    (HSLColor.fromColor(widget.accent).saturation - 0.06).clamp(0, 1.0),
  )
      .toColor();

  @override
  void initState() {
    super.initState();
    _tickAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void didUpdateWidget(_Header old) {
    super.didUpdateWidget(old);
    if (old.tickerIdx != widget.tickerIdx) _tickAnim.forward(from: 0);
  }

  @override
  void dispose() {
    _tickAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.tickerEvents.isNotEmpty
        ? widget.tickerEvents[widget.tickerIdx % widget.tickerEvents.length]
        : null;

    return ClipPath(
      clipper: _BottomCurveClipper(),
      child: Container(
        padding: EdgeInsets.fromLTRB(16, widget.topPad + 18, 16, 48),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [_light, widget.accent, _dark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _NoisePainter())),
            Positioned(
              right: -18,
              top: -18,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
            ),
            Positioned(
              right: 36,
              bottom: 12,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Jelajah Ruang',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.5,
                          height: 1.1,
                        ),
                      ),
                    ),
                    _SearchToggleBtn(
                      isSearching: widget.isSearching,
                      accent: widget.accent,
                      onTap: widget.onSearchToggle,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _StatPill(
                      emoji: '🏠',
                      value: '${widget.totalRooms}',
                      label: 'arena',
                    ),
                    const SizedBox(width: 6),
                    _StatPill(
                      emoji: '👥',
                      value: '${widget.liveCount}',
                      label: 'online',
                      highlight: widget.liveCount > 0,
                    ),
                    if (widget.activeTournCount > 0) ...[
                      const SizedBox(width: 6),
                      _StatPill(
                        emoji: '⚡',
                        value: '${widget.activeTournCount}',
                        label: 'aktif',
                        gold: true,
                      ),
                    ],
                    const Spacer(),
                    if (event != null)
                      FadeTransition(
                        opacity: CurvedAnimation(
                          parent: _tickAnim,
                          curve: Curves.easeOut,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.60),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 130),
                              child: Text(
                                '${event.emoji} ${event.message}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: widget.isSearching
                      ? Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _SearchField(
                      ctrl: widget.searchCtrl,
                      focus: widget.searchFocus,
                      error: widget.searchError,
                      isLoading: widget.isSearchLoading,
                      accent: widget.accent,
                      onSearch: widget.onSearch,
                      onChanged: widget.onSearchChanged,
                    ),
                  )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchToggleBtn extends StatelessWidget {
  final bool isSearching;
  final Color accent;
  final VoidCallback onTap;
  const _SearchToggleBtn({
    required this.isSearching,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isSearching
            ? Colors.white
            : Colors.white.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.30),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isSearching ? '✕' : '🔍',
            style: TextStyle(
              fontSize: 13,
              color: isSearching ? accent : Colors.white,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            isSearching ? 'Tutup' : 'Cari Kode',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isSearching ? accent : Colors.white,
            ),
          ),
        ],
      ),
    ),
  );
}

class _StatPill extends StatelessWidget {
  final String emoji, value, label;
  final bool highlight, gold;
  const _StatPill({
    required this.emoji,
    required this.value,
    required this.label,
    this.highlight = false,
    this.gold = false,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: gold
          ? const Color(0xFFFBBF24).withValues(alpha: 0.28)
          : highlight
          ? Colors.white.withValues(alpha: 0.28)
          : Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: gold
            ? const Color(0xFFFBBF24).withValues(alpha: 0.55)
            : Colors.white.withValues(alpha: 0.25),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 11)),
        const SizedBox(width: 4),
        Text(
          '$value ',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: -0.2,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.80),
          ),
        ),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ══════════════════════════════════════════════════════════════

class _TypeSegment extends StatelessWidget {
  final _RoomTypeFilter current;
  final int allCount, regularCount, tournamentCount, activeTourCount;
  final void Function(_RoomTypeFilter) onChanged;

  const _TypeSegment({
    required this.current,
    required this.allCount,
    required this.regularCount,
    required this.tournamentCount,
    required this.activeTourCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: Container(
      height: 48,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppTheme.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          _SegTab(
            label: 'Semua',
            emoji: '🌐',
            count: allCount,
            active: current == _RoomTypeFilter.all,
            color: AppTheme.primary,
            dark: AppTheme.primaryDark,
            onTap: () => onChanged(_RoomTypeFilter.all),
          ),
          _SegTab(
            label: 'Biasa',
            emoji: '💬',
            count: regularCount,
            active: current == _RoomTypeFilter.regular,
            color: const Color(0xFF6366F1),
            dark: const Color(0xFF4338CA),
            onTap: () => onChanged(_RoomTypeFilter.regular),
          ),
          _SegTab(
            label: 'Turnamen',
            emoji: '🏆',
            count: tournamentCount,
            active: current == _RoomTypeFilter.tournament,
            color: const Color(0xFFF59E0B),
            dark: const Color(0xFF92400E),
            liveDot: activeTourCount > 0,
            onTap: () => onChanged(_RoomTypeFilter.tournament),
          ),
        ],
      ),
    ),
  );
}

class _SegTab extends StatelessWidget {
  final String label, emoji;
  final int count;
  final bool active, liveDot;
  final Color color, dark;
  final VoidCallback onTap;

  const _SegTab({
    required this.label,
    required this.emoji,
    required this.count,
    required this.active,
    required this.color,
    required this.dark,
    required this.onTap,
    this.liveDot = false,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: active
              ? LinearGradient(
            colors: [color, dark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : null,
          borderRadius: BorderRadius.circular(11),
          boxShadow: active
              ? [
            BoxShadow(
              color: dark.withValues(alpha: 0.35),
              blurRadius: 0,
              offset: const Offset(0, 2),
            ),
          ]
              : null,
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : AppTheme.textSecondary,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: active
                        ? Colors.white.withValues(alpha: 0.25)
                        : color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: active ? Colors.white : color,
                    ),
                  ),
                ),
              ],
              if (liveDot) ...[
                const SizedBox(width: 3),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active ? Colors.white : const Color(0xFFF59E0B),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.7),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _FilterBarDelegate extends SliverPersistentHeaderDelegate {
  final String filterCategory;
  final _FilterDef activeFilter;
  final _SortMode sortMode;
  final int roomCount;
  final bool loading;
  final VoidCallback onOpenSheet, onSortToggle, onClearFilter;

  const _FilterBarDelegate({
    required this.filterCategory,
    required this.activeFilter,
    required this.sortMode,
    required this.roomCount,
    required this.loading,
    required this.onOpenSheet,
    required this.onSortToggle,
    required this.onClearFilter,
  });

  @override
  double get minExtent => 52;
  @override
  double get maxExtent => 52;

  @override
  bool shouldRebuild(_FilterBarDelegate o) =>
      o.filterCategory != filterCategory ||
          o.sortMode != sortMode ||
          o.roomCount != roomCount ||
          o.loading != loading;

  bool get _hasFilter => filterCategory.isNotEmpty;

  @override
  Widget build(BuildContext ctx, double shrink, bool overlaps) {
    return SizedBox.expand(
      child: Container(
        decoration: BoxDecoration(
          color: _kBg,
          border: Border(
            top: BorderSide(color: AppTheme.border.withValues(alpha: 0.6)),
            bottom: BorderSide(color: AppTheme.border.withValues(alpha: 0.5)),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(
            children: [
              // Dropdown kategori
              GestureDetector(
                onTap: onOpenSheet,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    gradient: _hasFilter
                        ? LinearGradient(
                      colors: [activeFilter.color, activeFilter.dark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                        : null,
                    color: _hasFilter ? null : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: _hasFilter
                        ? null
                        : Border.all(color: AppTheme.border, width: 1.2),
                    boxShadow: _hasFilter
                        ? [
                      BoxShadow(
                        color: activeFilter.dark.withValues(alpha: 0.35),
                        blurRadius: 0,
                        offset: const Offset(0, 2),
                      ),
                    ]
                        : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        activeFilter.emoji,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _hasFilter ? activeFilter.label : 'Kategori Kuis',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: _hasFilter
                              ? Colors.white
                              : AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 14,
                        color: _hasFilter
                            ? Colors.white.withValues(alpha: 0.80)
                            : AppTheme.textHint,
                      ),
                    ],
                  ),
                ),
              ),

              // Tombol X hapus filter
              if (_hasFilter) ...[
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onClearFilter,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: activeFilter.color.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: activeFilter.color.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: activeFilter.color,
                    ),
                  ),
                ),
              ],

              const Spacer(),

              // Jumlah hasil
              if (!loading)
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Text(
                    key: ValueKey(roomCount),
                    '$roomCount arena',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _hasFilter ? activeFilter.color : AppTheme.textHint,
                    ),
                  ),
                )
              else
                Container(
                  width: 50,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppTheme.border,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),

              const SizedBox(width: 10),

              // Sort toggle
              GestureDetector(
                onTap: onSortToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: sortMode == _SortMode.popular
                        ? const Color(0xFFEF4444).withValues(alpha: 0.08)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: sortMode == _SortMode.popular
                          ? const Color(0xFFEF4444).withValues(alpha: 0.35)
                          : AppTheme.border,
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        sortMode == _SortMode.newest
                            ? Icons.schedule_rounded
                            : Icons.local_fire_department_rounded,
                        size: 13,
                        color: sortMode == _SortMode.popular
                            ? const Color(0xFFEF4444)
                            : AppTheme.textHint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        sortMode == _SortMode.newest ? 'Terbaru' : 'Populer',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: sortMode == _SortMode.popular
                              ? const Color(0xFFEF4444)
                              : AppTheme.textHint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategorySheet extends StatelessWidget {
  final String current;
  final void Function(String) onSelect;

  const _CategorySheet({required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final hasActive = current.isNotEmpty;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 0),
            child: Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),

          // Header bar
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Pilih Kategori',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const Spacer(),
                if (hasActive)
                  GestureDetector(
                    onTap: () => onSelect('Semua'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.20),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.clear_rounded,
                            size: 12,
                            color: AppTheme.primary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Reset',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Grid kategori
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(16, 4, 16, 20 + bottomPad),
              child: _CategoryGrid(current: current, onSelect: onSelect),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  final String current;
  final void Function(String) onSelect;
  const _CategoryGrid({required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    const cols = 4;
    final rows = (_kFilters.length / cols).ceil();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(rows, (row) {
        final start = row * cols;
        final end = math.min(start + cols, _kFilters.length);
        final slice = _kFilters.sublist(start, end);
        final pad = cols - slice.length;

        return Padding(
          padding: EdgeInsets.only(bottom: row < rows - 1 ? 8 : 0),
          child: Row(
            children: [
              ...List.generate(slice.length, (col) {
                final f = slice[col];
                final isActive =
                    (current.isEmpty && f.label == 'Semua') ||
                        f.label == current;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: col > 0 ? 8 : 0),
                    child: _CategoryCell(
                      filter: f,
                      isActive: isActive,
                      onTap: () => onSelect(f.label),
                    ),
                  ),
                );
              }),
              ...List.generate(pad, (_) => const Expanded(child: SizedBox())),
            ],
          ),
        );
      }),
    );
  }
}

class _CategoryCell extends StatefulWidget {
  final _FilterDef filter;
  final bool isActive;
  final VoidCallback onTap;
  const _CategoryCell({
    required this.filter,
    required this.isActive,
    required this.onTap,
  });
  @override
  State<_CategoryCell> createState() => _CategoryCellState();
}

class _CategoryCellState extends State<_CategoryCell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.92,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.filter;
    return GestureDetector(
      onTapDown: (_) => _c.forward(),
      onTapUp: (_) {
        _c.reverse();
        widget.onTap();
      },
      onTapCancel: () => _c.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: widget.isActive
                ? LinearGradient(
              colors: [f.color, f.dark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
                : null,
            color: widget.isActive ? null : _kBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.isActive
                  ? Colors.transparent
                  : AppTheme.border.withValues(alpha: 0.8),
              width: 1.2,
            ),
            boxShadow: widget.isActive
                ? [
              BoxShadow(
                color: f.dark.withValues(alpha: 0.38),
                blurRadius: 0,
                offset: const Offset(0, 2.5),
              ),
              BoxShadow(
                color: f.color.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ]
                : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: widget.isActive
                      ? Colors.white.withValues(alpha: 0.22)
                      : f.color.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(f.emoji, style: const TextStyle(fontSize: 19)),
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  f.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: widget.isActive
                        ? Colors.white
                        : AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveCard extends StatefulWidget {
  final Room room;
  final bool isOwned;
  final VoidCallback onJoin;
  final void Function(int) onCountChanged;

  const _LiveCard({
    super.key,
    required this.room,
    required this.isOwned,
    required this.onJoin,
    required this.onCountChanged,
  });

  @override
  State<_LiveCard> createState() => _LiveCardState();
}

class _LiveCardState extends State<_LiveCard> {
  StreamSubscription? _sub;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _sub = Supabase.instance.client
        .from('presence')
        .stream(primaryKey: ['id'])
        .eq('room_code', widget.room.code)
        .listen((rows) {
      final cutoff = DateTime.now()
          .subtract(const Duration(seconds: 45))
          .toIso8601String();
      final n = rows
          .where(
            (r) => (r['last_seen'] as String? ?? '').compareTo(cutoff) >= 0,
      )
          .length;
      if (mounted && n != _count) {
        setState(() => _count = n);
        widget.onCountChanged(n);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RoomCard(
    room: widget.room,
    index: 0,
    isOwned: widget.isOwned,
    mode: RoomCardMode.full,
    onJoin: widget.onJoin,
  );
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
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: error.isNotEmpty
            ? AppTheme.error.withValues(alpha: 0.6)
            : Colors.white.withValues(alpha: 0.50),
        width: 1.5,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.12),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const SizedBox(width: 12),
            const Text('🔍', style: TextStyle(fontSize: 16)),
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
                  hintText: 'Kode arena, contoh: ABC123',
                  hintStyle: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textHint,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
            GestureDetector(
              onTap: isLoading ? null : onSearch,
              child: Container(
                margin: const EdgeInsets.all(7),
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accent, AppTheme.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryDark.withValues(alpha: 0.40),
                      blurRadius: 0,
                      offset: const Offset(0, 2.5),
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
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        if (error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Row(
              children: [
                const Text('😕', style: TextStyle(fontSize: 11)),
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

class _ShimmerCard extends StatefulWidget {
  final int index;
  const _ShimmerCard({required this.index});
  @override
  State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _s;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();
    _s = Tween<double>(
      begin: -1.5,
      end: 2.5,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTour = widget.index % 3 == 1;
    return AnimatedBuilder(
      animation: _s,
      builder: (_, __) {
        final base = isTour ? const Color(0xFFFEF3C7) : const Color(0xFFE8ECF0);
        final glow = isTour ? const Color(0xFFFFFBEB) : const Color(0xFFF4F7FA);
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          height: isTour ? 108 : 90,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: [
                (_s.value - 0.4).clamp(0.0, 1.0),
                _s.value.clamp(0.0, 1.0),
                (_s.value + 0.4).clamp(0.0, 1.0),
              ],
              colors: [base, glow, base],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 5,
                decoration: BoxDecoration(
                  color: isTour
                      ? const Color(0xFFFDE68A).withValues(alpha: 0.60)
                      : const Color(0xFFD1D9E0),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isTour
                                  ? const Color(
                                0xFFFDE68A,
                              ).withValues(alpha: 0.50)
                                  : const Color(0xFFDDE1E7),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 14,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: isTour
                                        ? const Color(
                                      0xFFFDE68A,
                                    ).withValues(alpha: 0.50)
                                        : const Color(0xFFDDE1E7),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  height: 11,
                                  width: 100,
                                  decoration: BoxDecoration(
                                    color: isTour
                                        ? const Color(
                                      0xFFFDE68A,
                                    ).withValues(alpha: 0.35)
                                        : const Color(0xFFE4E8ED),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            height: 15,
                            width: 60,
                            decoration: BoxDecoration(
                              color: isTour
                                  ? const Color(
                                0xFFFDE68A,
                              ).withValues(alpha: 0.40)
                                  : const Color(0xFFE4E8ED),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            height: 15,
                            width: 46,
                            decoration: BoxDecoration(
                              color: isTour
                                  ? const Color(
                                0xFFFDE68A,
                              ).withValues(alpha: 0.40)
                                  : const Color(0xFFE4E8ED),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: 52,
                decoration: BoxDecoration(
                  color: isTour
                      ? const Color(0xFFFDE68A).withValues(alpha: 0.45)
                      : const Color(0xFFDDE1E7),
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String filterLabel;
  final _RoomTypeFilter roomTypeFilter;
  final Color accent;
  final VoidCallback onClearFilter;

  const _EmptyState({
    required this.filterLabel,
    required this.roomTypeFilter,
    required this.accent,
    required this.onClearFilter,
  });

  @override
  Widget build(BuildContext context) {
    final hasFilter = filterLabel.isNotEmpty;
    final isTour = roomTypeFilter == _RoomTypeFilter.tournament;
    final isRegular = roomTypeFilter == _RoomTypeFilter.regular;
    final dark = HSLColor.fromColor(accent)
        .withLightness(
      (HSLColor.fromColor(accent).lightness - 0.18).clamp(0, 1),
    )
        .toColor();

    final String emoji, title, subtitle;
    if (hasFilter && isTour) {
      emoji = '🏆';
      title = 'Tidak Ada Turnamen "$filterLabel"';
      subtitle = 'Tidak ada turnamen dengan kategori ini.\nCoba filter lain.';
    } else if (isTour) {
      emoji = '🏆';
      title = 'Belum Ada Turnamen';
      subtitle = 'Belum ada turnamen dibuat.\nJadilah yang pertama!';
    } else if (hasFilter && isRegular) {
      emoji = '🔭';
      title = 'Tidak Ada Ruang "$filterLabel"';
      subtitle = 'Coba kategori lain atau hapus filter.';
    } else if (isRegular) {
      emoji = '💬';
      title = 'Belum Ada Ruang Biasa';
      subtitle = 'Buat arena baru dan ajak teman kuis bareng!';
    } else if (hasFilter) {
      emoji = '🔭';
      title = 'Tidak Ada Ruang "$filterLabel"';
      subtitle = 'Coba kategori lain atau hapus filter.';
    } else {
      emoji = '🎮';
      title = 'Belum Ada Ruang Aktif';
      subtitle =
      'Jadilah yang pertama buat arena seru\ndan ajak teman ikut kuis bareng!';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.10),
                border: Border.all(
                  color: accent.withValues(alpha: 0.18),
                  width: 2,
                ),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 40)),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppTheme.textPrimary,
                letterSpacing: -0.3,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.6,
              ),
              textAlign: TextAlign.center,
            ),
            if (hasFilter || roomTypeFilter != _RoomTypeFilter.all) ...[
              const SizedBox(height: 22),
              GestureDetector(
                onTap: onClearFilter,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [accent, dark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: dark.withValues(alpha: 0.40),
                        blurRadius: 0,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.clear_rounded, size: 14, color: Colors.white),
                      SizedBox(width: 5),
                      Text(
                        'Hapus Filter',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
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
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.errorLight,
              border: Border.all(
                color: AppTheme.error.withValues(alpha: 0.25),
                width: 2,
              ),
            ),
            child: const Center(
              child: Text('⚠️', style: TextStyle(fontSize: 36)),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Gagal Memuat',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Periksa koneksimu dan coba lagi.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primaryLight, AppTheme.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: AppTheme.primaryDark,
                    blurRadius: 0,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.refresh_rounded, color: Colors.white, size: 15),
                  SizedBox(width: 5),
                  Text(
                    'Coba Lagi',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _BottomCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final p = Path();
    p.lineTo(0, size.height - 26);
    p.quadraticBezierTo(
      size.width / 2,
      size.height + 12,
      size.width,
      size.height - 26,
    );
    p.lineTo(size.width, 0);
    p.close();
    return p;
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