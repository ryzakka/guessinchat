// lib/screens/tournament_chat_screen.dart
//
// Screen KHUSUS RUANG TURNAMEN — terpisah dari ChatScreen biasa
//
// Mode:
//   WAITING  → ruang tunggu: daftar pemain online, status siap, info turnamen
//   ACTIVE   → arena turnamen: chat + quiz panel + race/start overlay
//
// Perbedaan utama dari ChatScreen:
//   • TIDAK ada tombol 🎯 kuis tunggal
//   • WAITING ROOM selalu tampil saat tidak ada turnamen
//   • Chat tetap tersedia di kedua mode
//   • Presence di-fetch langsung (polling + realtime), bukan pakai last_seen filter

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guessinchat/widgets/responsive_pane_view.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/models/chat_message.dart';
import 'package:guessinchat/models/user_profile.dart';
import 'package:guessinchat/widgets/quiz_effects_overlay.dart';
import 'package:guessinchat/widgets/tournament_race_overlay.dart';
import 'package:guessinchat/widgets/tournament_start_overlay.dart';
import '../shared/quiz_controller.dart';
import '../shared/game_feature_service.dart';
import '../shared/tournament_controller.dart';
import '../shared/host_controls.dart';
import 'tournament_chat_widgets.dart' show QuizResultBubble;
import '../shared/room_panel.dart';
import '../shared/quiz_constants.dart';
import '../shared/player_profile_sheet.dart';
import 'package:guessinchat/screens/main/home_screen.dart';
import 'package:guessinchat/app_theme.dart';

// ─────────────────────────────────────────────────────────────
// TEMA WARNA ARENA TURNAMEN
// ─────────────────────────────────────────────────────────────
const _kBg      = Color(0xFF0D0A16);
const _kRed     = Color(0xFFDC2626);
const _kRedDk   = Color(0xFF7F1D1D);
const _kYellow  = Color(0xFFFBBF24);
const _kYellDk  = Color(0xFFD97706);
const _kGreen   = Color(0xFF10B981);
const _kGreenDk = Color(0xFF065F46);

Color _darken(Color c, [double a = 0.15]) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness - a).clamp(0.0, 1.0)).toColor();
}


bool _isWideArena(BuildContext context) => MediaQuery.sizeOf(context).width >= 980;
bool _isDesktopArena(BuildContext context) => MediaQuery.sizeOf(context).width >= 1180;

double _arenaMaxWidth(BuildContext context) {
  final w = MediaQuery.sizeOf(context).width;
  if (w >= 1600) return math.min(w - 72, 1520);
  if (w >= 1180) return math.max(1080, w - 56);
  return w;
}

bool _useInlineQuizPanel(Size size) {
  // Di Windows/tablet landscape, panel kuis jangan overlay chat.
  // Overlay hanya dipakai untuk layar sempit seperti Android portrait.
  return size.width >= 900 && size.height >= 520;
}

double _clampDouble(double value, double min, double max) =>
    math.max(min, math.min(max, value));

Color _surface(double alpha) => Colors.white.withValues(alpha: alpha);

BoxDecoration _arenaCardDecoration({
  Color? accent,
  double alpha = 0.075,
  double borderAlpha = 0.12,
  double radius = 24,
}) {
  final ac = accent ?? _kYellow;
  return BoxDecoration(
    color: _surface(alpha),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: ac.withValues(alpha: borderAlpha), width: 1.25),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.22),
        blurRadius: 24,
        offset: const Offset(0, 14),
      ),
      BoxShadow(
        color: ac.withValues(alpha: 0.055),
        blurRadius: 34,
        offset: const Offset(0, 0),
      ),
    ],
  );
}

// ══════════════════════════════════════════════════════════════
class TournamentScreen extends StatefulWidget {
  final String userName;
  final String roomCode;
  final String roomName;
  final UserProfile? userProfile;
  final String roomIcon;
  final String roomColor;

  const TournamentScreen({
    super.key,
    required this.userName,
    required this.roomCode,
    required this.roomName,
    this.userProfile,
    this.roomIcon  = '🏆',
    this.roomColor = '#F59E0B',
  });

  @override
  State<TournamentScreen> createState() => _TCSState();
}

class _TCSState extends State<TournamentScreen>
    with TickerProviderStateMixin,
        QuizControllerMixin,
        TournamentMixin,
        HostControlsMixin {

  final _sb = Supabase.instance.client;

  // ── Controllers ──────────────────────────────────────────
  final _msgCtrl    = TextEditingController();
  final _scrollCtrl = ScrollController();
  late String _userId;

  // ── Streams ───────────────────────────────────────────────
  late final Stream<List<Map<String, dynamic>>> _msgStream;
  late final Stream<List<Map<String, dynamic>>> _eventStream;

  // ── Presence (dikelola manual — polling + realtime) ───────
  // PENTING: tidak pakai .stream() agar tidak bergantung pada filter last_seen
  List<Map<String, dynamic>> _presenceRows = [];
  Timer?           _presenceTimer;
  RealtimeChannel? _presenceChannel;

  // ── Room state ────────────────────────────────────────────
  String _hostName        = '';
  String _hostId          = '';
  bool   _tournamentMode  = false;
  int    _tournamentTotal = 5;
  int    _tournamentCurr  = 0;
  Map<String, int> _tScores = {};
  String _nextCat   = '';
  String _nextDiff  = 'mudah';
  int    _nextTotal = 5;
  RealtimeChannel? _roomChannel;

  // ── Signal subscription (non-host) ──────────────────────────
  StreamSubscription<List<Map<String, dynamic>>>? _signalSub;

  // ── Status siap pemain ini ────────────────────────────────
  bool _isReady = false;

  // ── Leave room guard ─────────────────────────────────────
  // Mencegah tombol keluar/back diproses berkali-kali saat cleanup presence berjalan.
  bool _isLeavingRoom = false;

  // ── Race overlay ─────────────────────────────────────────
  List<RaceEntry> _prevRace = [];
  List<RaceEntry> _currRace = [];

  // ── Signal guards ─────────────────────────────────────────
  String? _startGuard, _raceGuard, _podiumGuard;

  // ── Overlays ──────────────────────────────────────────────
  bool _showStart       = false;
  bool _nonHostBotLoad  = false;

  // ── Player profiles cache ─────────────────────────────────
  final Map<String, Map<String, String>> _cache = {};

  // ══════════════════════════════════════════════════════════
  // QUIZ CONTROLLER MIXIN — required getters/setters
  // ══════════════════════════════════════════════════════════
  @override String get roomCode      => widget.roomCode;
  @override String get userName      => widget.userName;
  @override String get roomName      => widget.roomName;
  @override String get currentUserId => _userId;
  @override bool   get isTournamentMode => _tournamentMode;
  @override int    get tournamentTotal  => _tournamentTotal;
  @override int    get tournamentCurrent => _tournamentCurr;

  @override
  set isTournamentMode(bool v) {
    setState(() => _tournamentMode = v);
    if (isHost) {
      _sb.from('rooms').update({
        'tournament_mode': v,
        if (!v) 'tournament_current': 0,
      }).eq('code', widget.roomCode).catchError((_) {});
    }
  }

  @override
  set tournamentCurrent(int v) {
    setState(() => _tournamentCurr = v);
    if (isHost) {
      _sb.from('rooms').update({'tournament_current': v})
          .eq('code', widget.roomCode).catchError((_) {});
    }
  }

  @override
  void onTournamentNextQuestion() {
    if (_showStart) return; // tunggu overlay selesai
    if (isHost) {
      snapshotScoresBeforeRound();
      nextTournamentQuestion(); // cek antrian dulu, generate jika kosong
    }
  }

  @override Future<void> onTournamentEnd() => endTournament();

  @override
  void onTournamentScoreUpdate(int point) {
    setState(() {
      _tScores[widget.userName] = (_tScores[widget.userName] ?? 0) + point;
    });
  }

  // ══════════════════════════════════════════════════════════
  // TOURNAMENT MIXIN — required
  // ══════════════════════════════════════════════════════════
  @override bool get isTournamentRoom => true;
  @override Map<String, int> get tournamentScores => _tScores;

  @override
  void onStartTournamentQuestion() {
    if (_showStart) return;
    // Pre-generate semua soal turnamen sekaligus dalam batch.
    // Soal pertama langsung insert ke DB, sisanya masuk _questionQueue.
    // Soal berikutnya diambil dari antrian saat setiap ronde selesai → 0ms jeda Gemini.
    generateAndQueueQuestions(
      count: _tournamentTotal,
      fromTournament: true,
    );
  }

  @override
  Future<void> resetAllReadyStatus() async {
    setState(() => _isReady = false);
    try {
      await _sb.rpc('reset_room_ready_status', params: {
        'p_room_code': widget.roomCode,
        'p_host_id': _userId.isNotEmpty ? _userId : null,
      });
    } catch (e) {
      debugPrint('reset_room_ready_status RPC gagal, fallback direct update: $e');
      try {
        await _sb.from('presence').update({'is_ready': false})
            .eq('room_code', widget.roomCode);
      } catch (e2) {
        debugPrint('resetAllReady fallback gagal: $e2');
      }
    }
  }

  // ══════════════════════════════════════════════════════════
  // HOST CONTROLS MIXIN — required
  // ══════════════════════════════════════════════════════════
  @override List<String> get onlinePlayers =>
      _presenceRows.map((r) => r['player_name'] as String? ?? '').toList();

  /// Ruang turnamen: tampilkan opsi "Mode Turnamen" di menu host.
  @override bool get showTournamentMenuOption => true;

  // Langsung mulai turnamen dengan nilai yang sudah diset di ruang tunggu.
  // Tidak ada panel setup ulang — kategori/kesulitan/total sudah diset host.
  @override
  void onShowTournamentSetup() {
    // Resolve kategori dari _nextCat (format label: '🌍 Umum')
    String catKey   = _nextCat.isNotEmpty ? _nextCat : '🌍 Umum';
    String catLabel = catKey;
    for (final c in kCategories) {
      if (c.$1 == _nextCat) { catKey = c.$2; catLabel = c.$1; break; }
    }
    // Resolve kesulitan dari _nextDiff (key: mudah/sedang/sulit)
    String diffLabel = _nextDiff;
    String diffKeyEx = _nextDiff;
    for (final d in kDifficulties) {
      if (d.$3 == _nextDiff) { diffLabel = d.$1; diffKeyEx = d.$3; break; }
    }
    final total = _nextTotal > 0 ? _nextTotal : 5;

    setState(() {
      _tournamentMode         = true;
      _tournamentTotal        = total;
      _tournamentCurr         = 0;
      _tScores                = {};
      currentStreak           = 0;
      selectedCategory        = catKey;
      selectedCategoryLabel   = catLabel;
      selectedDifficulty      = diffKeyEx;
      selectedDifficultyLabel = diffLabel;
      selectedDifficultyKey   = diffKeyEx;
      _showStart              = true;
    });
    resetForNewTournament();

    // Kirim sinyal START ke semua non-host via messages
    final payload = jsonEncode({
      'total': total,
      'category': catLabel,
      'difficulty': diffLabel,
      'difficulty_key': diffKeyEx,
    });
    _emitRoomEvent('tournament_start', jsonDecode(payload) as Map<String, dynamic>)
        .catchError((e) => debugPrint('Gagal kirim START event: $e'));

    _sb.from('rooms').update({
      'tournament_mode':    true,
      'tournament_total':   total,
      'tournament_current': 0,
    }).eq('code', widget.roomCode).catchError((_) {});

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        resetAllReadyStatus();
      }
    });
  }

  @override void showSnack(String msg) => _snack(msg);
  @override Color avatarColorForSender(String n) => _avatarColor(n);
  @override String initialsFor(String n) => _initials(n);

  // ══════════════════════════════════════════════════════════
  // SCORE SNAPSHOT / RACE OVERLAY
  // ══════════════════════════════════════════════════════════
  @override
  Future<void> snapshotScoresBeforeRound() async {
    try {
      final rows = await _sb.from('scores')
          .select('player_name, score, user_id')
          .eq('room_code', widget.roomCode)
          .order('score', ascending: false);
      final list = List<Map<String, dynamic>>.from(rows as List);
      if (!mounted) return;
      setState(() {
        previousScoreSnapshot = list;
        _prevRace = list.map((r) => RaceEntry(
          name:  r['player_name'] as String? ?? '',
          score: r['score'] as int? ?? 0,
          isMe:  _userId.isNotEmpty
              ? r['user_id'] == _userId
              : (r['player_name'] as String? ?? '') == widget.userName,
        )).toList();
      });
    } catch (e) { debugPrint('snapshot: $e'); }
  }

  @override
  void triggerRaceOverlay() {
    if (!_tournamentMode || showRaceOverlay) return;
    _fetchAndShowRace();
  }

  Future<void> _fetchAndShowRace() async {
    try {
      final rows = await _sb.from('scores')
          .select('player_name, score, user_id')
          .eq('room_code', widget.roomCode)
          .order('score', ascending: false);
      final list = List<Map<String, dynamic>>.from(rows as List);
      if (!mounted) return;
      setState(() {
        _currRace = list.map((r) => RaceEntry(
          name:  r['player_name'] as String? ?? '',
          score: r['score'] as int? ?? 0,
          isMe:  _userId.isNotEmpty
              ? r['user_id'] == _userId
              : (r['player_name'] as String? ?? '') == widget.userName,
        )).toList();
        if (_prevRace.isEmpty) _prevRace = List.from(_currRace);
        showRaceOverlay = true;
      });
    } catch (e) { debugPrint('fetchRace: $e'); }
  }

  void _dismissRace() => setState(() {
    showRaceOverlay = false;
    _prevRace = List.from(_currRace);
  });

  // ══════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════
  bool get isHost => _hostId.isNotEmpty
      ? _hostId == _userId
      : _hostName == widget.userName; // fallback untuk room lama tanpa host_id

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
  }

  Color _avatarColor(String name) {
    const cols = [
      Color(0xFFDC2626), Color(0xFFF59E0B), Color(0xFF10B981),
      Color(0xFF3B82F6), Color(0xFF8B5CF6), Color(0xFFEC4899),
      Color(0xFF14B8A6), Color(0xFFF97316),
    ];
    final hex = _cache[name]?['color'];
    if (hex != null) {
      try { return Color(int.parse(hex.replaceFirst('#', '0xFF'))); }
      catch (_) {}
    }
    return cols[name.codeUnits.fold(0, (a, b) => a + b) % cols.length];
  }

  String _initials(String name) {
    final p = name.trim().split(' ');
    if (p.length >= 2) return '${p[0][0]}${p[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  // ── Pemain aktif = last_seen dalam 45 detik ───────────────
  // Fallback: jika last_seen null/parse gagal → tetap ditampilkan
  List<Map<String, dynamic>> get _activePlayers {
    final cutoff = DateTime.now().subtract(const Duration(seconds: 45));
    return _presenceRows.where((r) {
      final ls = r['last_seen'] as String?;
      if (ls == null || ls.isEmpty) return true; // fallback: tampilkan
      try { return DateTime.parse(ls).isAfter(cutoff); }
      catch (_) { return true; } // parse gagal → tampilkan saja
    }).toList();
  }

  int get _readyCount =>
      _activePlayers.where((r) => r['is_ready'] == true).length;
  int get _totalCount => _activePlayers.length;
  bool get _canStart  => _totalCount >= 2 && _readyCount == _totalCount;

  // ══════════════════════════════════════════════════════════
  // LIFECYCLE
  // ══════════════════════════════════════════════════════════
  @override
  void initState() {
    super.initState();
    _userId = _sb.auth.currentUser?.id ?? '';

    _msgStream = _sb.from('messages')
        .stream(primaryKey: ['id'])
        .eq('room_code', widget.roomCode)
        .order('created_at', ascending: true);

    _eventStream = _sb.from('room_events')
        .stream(primaryKey: ['id'])
        .eq('room_code', widget.roomCode)
        .order('created_at', ascending: true);

    initQuiz();               // QuizControllerMixin → upsert presence, subscribe
    GameFeatureService.logRoomVisit(
      roomCode: widget.roomCode,
      userId: _userId,
      playerName: widget.userName,
      role: 'player',
    );
    GameFeatureService.grantDefaultPowerups(
      roomCode: widget.roomCode,
      userId: _userId,
      playerName: widget.userName,
    );
    _loadHostThenRoomState(); // host harus diketahui dulu sebelum loadRoomState
    _subscribeRoom();
    _loadProfiles();
    _startPresencePolling();  // tambahan: polling khusus daftar pemain + is_ready
    _listenSignals();           // non-host: deteksi START/RACE/PODIUM
    _countGame();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    _roomChannel?.unsubscribe();
    _presenceChannel?.unsubscribe();
    _presenceTimer?.cancel();
    _signalSub?.cancel();
    disposeQuiz();
    super.dispose();
  }


  /// Keluar dari room dengan membersihkan presence terlebih dahulu.
  /// Ini membuat indikator pemain lain berubah realtime, bukan menunggu timeout.
  Future<void> _leaveRoomAndGoHome() async {
    if (_isLeavingRoom) return;
    _isLeavingRoom = true;

    try {
      await leaveRoomPresence().timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('Keluar room: cleanup presence timeout/gagal: $e');
    }
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionDuration: Duration.zero,
      ),
    );
  }


  // ══════════════════════════════════════════════════════════
  // SIGNAL LISTENER (non-host) — deteksi START/RACE/PODIUM
  // dari room_events secara langsung tanpa bergantung StreamBuilder widget
  // ══════════════════════════════════════════════════════════
  // Flag: true setelah emit pertama diproses, agar signal lama
  // saat join tidak langsung ditrigger jika turnamen sudah selesai.
  bool _signalBootDone = false;

  void _listenSignals() {
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      _signalSub = _eventStream.listen((rows) {
        if (!mounted) return;
        String? pt, pi, st, si, rt, ri;
        for (int i = rows.length - 1; i >= 0; i--) {
          final row = rows[i];
          final type = row['event_type'] as String? ?? '';
          final id = row['id']?.toString() ?? "$type-${row['created_at']}";
          final payload = row['payload'];
          final payloadText = payload is String ? payload : jsonEncode(payload ?? <String, dynamic>{});
          if (pt == null && type == 'tournament_podium') { pt = '🏆PODIUM:$payloadText'; pi = id; }
          if (st == null && type == 'tournament_start')  { st = '🏆START:$payloadText'; si = id; }
          if (rt == null && type == 'tournament_race')   { rt = '🏁RACE:$payloadText'; ri = id; }
          if (pt != null && st != null && rt != null) break;
        }

        final isFirstEmit = !_signalBootDone;
        _signalBootDone = true;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (isFirstEmit && pt != null && !_tournamentMode) {
            _podiumGuard = pi;
            return;
          }
          if (pt != null) _onPodium(pt!, pi!);
          if (st != null) _onStart(st!, si!);
          if (rt != null) _onRace(rt!, ri!);
        });
      });
    });
  }

  // ══════════════════════════════════════════════════════════
  // PRESENCE POLLING (INDEPENDEN)
  // ══════════════════════════════════════════════════════════
  // QuizControllerMixin sudah handle upsert & ping, tapi untuk
  // MEMBACA daftar pemain + is_ready kita kelola sendiri agar
  // tidak tergantung pada get_online_players RPC (yang tidak
  // mengembalikan kolom is_ready).
  void _startPresencePolling() {
    _refreshPresence();
    _presenceTimer = Timer.periodic(
        const Duration(seconds: 8), (_) => _refreshPresence());

    _presenceChannel = _sb
        .channel('t_pres_${widget.roomCode}')
        .onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public', table: 'presence',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'room_code', value: widget.roomCode,
      ),
      callback: (_) => _refreshPresence(),
    )
        .subscribe();
  }

  Future<void> _refreshPresence() async {
    try {
      // Ambil hanya pemain yang benar-benar masih aktif.
      // Sebelumnya screen turnamen membaca semua row presence, sehingga pemain
      // yang sudah keluar masih tampak berada di room bila row belum terhapus.
      final rows = await _sb.rpc(
        'get_online_players',
        params: {'p_room_code': widget.roomCode},
      );
      if (!mounted) return;

      final list = List<Map<String, dynamic>>.from(rows as List);
      Map<String, dynamic>? mine;
      for (final r in list) {
        final samePlayer = _userId.isNotEmpty
            ? r['user_id'] == _userId
            : r['player_name'] == widget.userName;
        if (samePlayer) {
          mine = r;
          break;
        }
      }

      setState(() {
        _presenceRows = list;
        _isReady = mine?['is_ready'] == true;
      });
    } catch (e) {
      debugPrint('refreshPresence: $e');
    }
  }

  // ══════════════════════════════════════════════════════════
  // READY TOGGLE
  // ══════════════════════════════════════════════════════════
  Future<void> _toggleReady() async {
    final nv = !_isReady;
    setState(() => _isReady = nv);
    try {
      var query = _sb.from('presence')
          .update({'is_ready': nv})
          .eq('room_code', widget.roomCode);
      if (_userId.isNotEmpty) {
        await query.eq('user_id', _userId);
      } else {
        await query.eq('player_name', widget.userName);
      }
      await _refreshPresence();
    } catch (e) {
      setState(() => _isReady = !nv);
      debugPrint('toggleReady: $e');
    }
  }

  // ══════════════════════════════════════════════════════════
  // ROOM STATE
  // ══════════════════════════════════════════════════════════
  /// Load host_name dulu, baru load room state.
  /// Ini penting agar `isHost` sudah benar saat _loadRoomState dieksekusi,
  /// sehingga blok "tulis default ke DB" berjalan hanya untuk host.
  Future<void> _loadHostThenRoomState() async {
    try {
      final d = await _sb.from('rooms')
          .select('host_name, host_id').eq('code', widget.roomCode).maybeSingle();
      if (!mounted || d == null) return;
      setState(() {
        _hostName = d['host_name'] as String? ?? '';
        _hostId = d['host_id'] as String? ?? '';
      });
    } catch (e) { debugPrint('loadHost: $e'); }
    await _loadRoomState();
  }

  void _subscribeRoom() {
    _roomChannel = _sb.channel('t_room_${widget.roomCode}')
        .onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public', table: 'rooms',
      // Filter by room_code agar payload.newRecord berisi semua kolom
      // yang relevan dan tidak terpicu oleh update ruangan lain.
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'code', value: widget.roomCode,
      ),
      callback: (_) => _loadRoomState(),
    )
        .subscribe();
  }

  Future<void> _loadRoomState() async {
    try {
      final d = await _sb.from('rooms')
          .select('tournament_mode, tournament_total, tournament_current, '
          'next_tournament_category, next_tournament_difficulty')
          .eq('code', widget.roomCode).maybeSingle();
      if (!mounted || d == null) return;

      final dbCat   = d['next_tournament_category']  as String? ?? '';
      final dbDiff  = d['next_tournament_difficulty'] as String? ?? '';
      final dbTotal = d['tournament_total'] as int?   ?? 5;

      // Jika host dan ada kolom yang belum diisi DB,
      // tulis semua default sekarang agar non-host langsung sinkron.
      // (isHost sudah benar karena dipanggil setelah _loadHostThenRoomState)
      if (isHost && (dbCat.isEmpty || dbDiff.isEmpty)) {
        final defaultCat   = dbCat.isNotEmpty  ? dbCat  : '🌍 Umum';
        final defaultDiff  = dbDiff.isNotEmpty ? dbDiff : 'mudah';
        final defaultTotal = dbTotal > 0        ? dbTotal : 5;
        // Tulis semua tiga kolom sekaligus agar non-host dapat satu update
        unawaited(_sb.from('rooms').update({
          'next_tournament_category':   defaultCat,
          'next_tournament_difficulty': defaultDiff,
          'tournament_total':           defaultTotal,
        }).eq('code', widget.roomCode));
        if (mounted) setState(() {
          _tournamentMode  = d['tournament_mode']  as bool? ?? false;
          _tournamentTotal = defaultTotal;
          _tournamentCurr  = d['tournament_current'] as int? ?? 0;
          _nextCat   = defaultCat;
          _nextDiff  = defaultDiff;
          _nextTotal = defaultTotal;
        });
        return;
      }

      final isActive = d['tournament_mode'] as bool? ?? false;
      final resolvedCat  = dbCat.isNotEmpty  ? dbCat  : '🌍 Umum';
      final resolvedDiff = dbDiff.isNotEmpty ? dbDiff : 'mudah';
      final resolvedTotal = dbTotal > 0 ? dbTotal : 5;

      // Jika turnamen sedang berjalan saat rejoin, resolve category/difficulty
      // ke format yang dipakai QuizControllerMixin agar soal dilanjutkan
      // dengan kategori & kesulitan yang benar (bukan default Umum/Mudah).
      String catKey   = resolvedCat;
      String catLabel = resolvedCat;
      for (final c in kCategories) {
        if (c.$1 == resolvedCat) { catKey = c.$2; catLabel = c.$1; break; }
      }
      String diffLabel = resolvedDiff;
      String diffKey   = resolvedDiff;
      for (final d2 in kDifficulties) {
        if (d2.$3 == resolvedDiff) { diffLabel = d2.$1; diffKey = d2.$3; break; }
      }

      setState(() {
        _tournamentMode  = isActive;
        _tournamentTotal = resolvedTotal;
        _tournamentCurr  = d['tournament_current'] as int? ?? 0;
        _nextCat   = resolvedCat;
        _nextDiff  = resolvedDiff;
        _nextTotal = resolvedTotal;
        // Selalu sinkronkan selectedCategory/Difficulty dari DB
        // agar soal berikutnya pakai kategori & kesulitan yang tepat.
        selectedCategory        = catKey;
        selectedCategoryLabel   = catLabel;
        selectedDifficulty      = diffKey;
        selectedDifficultyLabel = diffLabel;
        selectedDifficultyKey   = diffKey;
      });
    } catch (e) { debugPrint('loadRoomState: $e'); }
  }

  Future<void> _updateNextInfo(String cat, String diff, int total) async {
    // Update state lokal dulu agar UI host langsung responsif
    if (mounted) setState(() { _nextCat = cat; _nextDiff = diff; _nextTotal = total; });
    try {
      await _sb.from('rooms').update({
        'next_tournament_category':   cat,
        'next_tournament_difficulty': diff,
        'tournament_total':           total,
      }).eq('code', widget.roomCode).select();
      // .select() diperlukan agar Supabase Flutter benar-benar
      // mengeksekusi query (tanpa .select(), beberapa versi SDK
      // tidak mengirim request jika tidak ada subscriber hasil)
    } catch (e) {
      debugPrint('[updateNextInfo] ERROR: $e');
      // Tampilkan snackbar agar host tahu ada masalah
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal menyimpan: $e'),
          backgroundColor: _kRed,
          duration: const Duration(seconds: 3),
        ));
      }
    }
  }

  Future<void> _countGame() async {
    try {
      final uid = _sb.auth.currentUser?.id;
      if (uid != null) {
        await _sb.rpc('increment_total_games', params: {'p_user_id': uid});
      }
    } catch (_) {}
  }

  Future<void> _loadProfiles() async {
    try {
      final pres = await _sb.from('presence')
          .select('player_name, user_id').eq('room_code', widget.roomCode);
      final id2n = <String, String>{};
      for (final r in (pres as List)) {
        final uid = r['user_id'] as String?;
        final nm  = r['player_name'] as String?;
        if (uid != null && nm != null) id2n[uid] = nm;
      }
      if (id2n.isEmpty) return;
      final profs = await _sb.from('profiles')
          .select('id, avatar_color, avatar_frame')
          .inFilter('id', id2n.keys.toList());
      final map = <String, Map<String, String>>{};
      for (final p in (profs as List)) {
        final uid = p['id'] as String?;
        if (uid == null) continue;
        final nm = id2n[uid]; if (nm == null) continue;
        map[nm] = {
          'color': p['avatar_color'] as String? ?? '#F59E0B',
          'frame': p['avatar_frame'] as String? ?? 'none',
        };
      }
      if (mounted) setState(() => _cache.addAll(map));
    } catch (e) { debugPrint('loadProfiles: $e'); }
  }

  // ══════════════════════════════════════════════════════════
  // SEND MESSAGE
  // ══════════════════════════════════════════════════════════
  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();
    try {
      await _sb.from('messages').insert({
        'room_code': widget.roomCode,
        'sender':    widget.userName,
        'sender_id': _userId,
        'text':      text,
        'is_bot':    false,
        if (_userId.isNotEmpty) 'user_id': _userId,
      });
      _scrollToBottom(force: true);
    } catch (e) { debugPrint('sendMsg: $e'); }
  }

  void _scrollToBottom({bool force = false}) {
    Future.delayed(const Duration(milliseconds: 280), () {
      if (!_scrollCtrl.hasClients) return;
      final pos = _scrollCtrl.position;
      if (force || pos.maxScrollExtent - pos.pixels <= 120) {
        _scrollCtrl.animateTo(pos.maxScrollExtent,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOut);
      }
    });
  }

  Future<void> _emitRoomEvent(String type, Map<String, dynamic> payload) async {
    await _sb.from('room_events').insert({
      'room_code': widget.roomCode,
      'event_type': type,
      'payload': payload,
      if (_userId.isNotEmpty) 'sender_id': _userId,
    });
  }

  // ══════════════════════════════════════════════════════════
  // SIGNAL HANDLERS (non-host)
  // ══════════════════════════════════════════════════════════
  void _onStart(String text, String id) {
    if (isHost || _startGuard == id) return;
    if (_startGuard != null && !_tournamentMode) return;
    if (_hostName.isEmpty) {
      Future.delayed(const Duration(milliseconds: 400),
              () { if (mounted) _onStart(text, id); });
      return;
    }
    _startGuard = id;
    try {
      final p = jsonDecode(text.substring('🏆START:'.length));
      setState(() {
        _tournamentMode         = true;
        _tournamentTotal        = p['total'] as int? ?? 5;
        selectedCategoryLabel   = p['category'] as String? ?? '';
        selectedDifficultyLabel = p['difficulty'] as String? ?? '';
        selectedDifficultyKey   = p['difficulty_key'] as String? ?? 'mudah';
        _showStart              = true;
      });
    } catch (e) { debugPrint('_onStart: $e'); }
  }

  void _onRace(String text, String id) {
    if (isHost || _raceGuard == id) return;
    _raceGuard = id;
    if (!_tournamentMode) {
      Future.delayed(const Duration(milliseconds: 600),
              () { if (mounted && _tournamentMode) triggerRaceOverlay(); });
      return;
    }
    triggerRaceOverlay();
  }

  void _onPodium(String text, String id) {
    if (isHost || _podiumGuard == id) return;
    _podiumGuard = id;           // simpan guard — JANGAN di-reset di sini
    try {
      final p = jsonDecode(text.substring('🏆PODIUM:'.length));
      final scores = List<Map<String, dynamic>>.from(
          p['scores'] as List? ?? []);
      final rounds = p['total_rounds'] as int? ?? _tournamentTotal;
      _startGuard = null;
      _raceGuard  = null;
      // _podiumGuard dibiarkan tetap berisi id agar signal yg sama
      // tidak ditrigger ulang saat StreamBuilder rebuild
      setState(() { _tournamentMode = false; _tournamentCurr = 0; });
      showTournamentPodium(scores, rounds);
    } catch (e) { debugPrint('_onPodium: $e'); }
  }

  // ══════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final quizOpen = activeQuiz?['status'] == 'open';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _leaveRoomAndGoHome();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          type: MaterialType.transparency,
          child: Stack(children: [
            Scaffold(
              backgroundColor: _kBg,
              appBar: _appBar(),
              body: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, anim) =>
                    FadeTransition(opacity: anim, child: child),
                child: _tournamentMode
                    ? KeyedSubtree(
                    key: const ValueKey('active'),
                    child: _activeArena(quizOpen))
                    : KeyedSubtree(
                    key: const ValueKey('waiting'),
                    child: _waitingRoom()),
              ),
            ),

            // Quiz effects
            QuizEffectsOverlay(event: quizEffectEvent),

            // Race overlay
            if (showRaceOverlay && _tournamentMode)
              Positioned.fill(child: TournamentRaceOverlay(
                previousRanking: _prevRace,
                currentRanking: _currRace.isEmpty ? _prevRace : _currRace,
                roundNumber: _tournamentCurr,
                totalRounds: _tournamentTotal,
                myName: widget.userName,
                onDismiss: _dismissRace,
              )),

            // Start overlay
            if (_showStart)
              Positioned.fill(child: TournamentStartOverlay(
                totalQuestions: _tournamentTotal,
                categoryLabel: selectedCategoryLabel,
                difficultyLabel: selectedDifficultyLabel,
                difficultyKey: selectedDifficultyKey,
                onDismiss: () {
                  if (!mounted) return;
                  setState(() => _showStart = false);
                  if (isHost) onStartTournamentQuestion();
                },
              )),

            // Bot loading banner (mode aktif saja)
            if (_tournamentMode)
              Positioned(top: 0, left: 0, right: 0,
                child: AnimatedSlide(
                  offset: (isLoadingBot || _nonHostBotLoad)
                      ? Offset.zero : const Offset(0, -1),
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: (isLoadingBot || _nonHostBotLoad) ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: _BotBanner(),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // APP BAR
  // ══════════════════════════════════════════════════════════
  PreferredSizeWidget _appBar() => PreferredSize(
    preferredSize: const Size.fromHeight(72),
    child: Builder(builder: (context) {
      final wide = _isWideArena(context);
      final maxW = _arenaMaxWidth(context);
      return Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF120713), Color(0xFF1B0F2E), Color(0xFF111827)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          border: Border(bottom: BorderSide(color: (_tournamentMode ? _kYellow : _kRed).withValues(alpha: 0.28))),
          boxShadow: [
            BoxShadow(
              color: (_tournamentMode ? _kYellow : _kRed).withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW + (wide ? 44 : 0)),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: wide ? 22 : 8),
                child: Row(children: [
                  _Btn(icon: Icons.arrow_back_ios_new_rounded, onTap: _leaveRoomAndGoHome),
                  SizedBox(width: wide ? 14 : 8),
                  Container(
                    width: wide ? 48 : 40,
                    height: wide ? 48 : 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFFFF1A8), _kYellow, _kYellDk]),
                      borderRadius: BorderRadius.circular(wide ? 16 : 12),
                      boxShadow: [
                        BoxShadow(color: _kYellow.withValues(alpha: 0.26), blurRadius: 18, offset: const Offset(0, 8)),
                        BoxShadow(color: _kYellDk.withValues(alpha: 0.65), blurRadius: 0, offset: const Offset(0, 3)),
                      ],
                    ),
                    child: Center(child: Text(widget.roomIcon, style: TextStyle(fontSize: wide ? 23 : 20))),
                  ),
                  SizedBox(width: wide ? 14 : 10),
                  Expanded(child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(child: Text(
                          widget.roomName,
                          style: TextStyle(
                            fontSize: wide ? 18 : 15,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -0.35,
                          ),
                          overflow: TextOverflow.ellipsis,
                        )),
                        const SizedBox(width: 8),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: wide ? 8 : 6, vertical: wide ? 3 : 2),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [_kYellDk, _kYellow]),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            wide ? 'QUIZ TOURNAMENT' : '🏆',
                            style: TextStyle(
                              fontSize: wide ? 9 : 7.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 3),
                      Row(children: [
                        _HeaderStatusDot(active: _tournamentMode),
                        const SizedBox(width: 6),
                        Flexible(child: Text(
                          _tournamentMode
                              ? 'Arena aktif · ronde $_tournamentCurr dari $_tournamentTotal'
                              : 'Lobby turnamen · $_readyCount/$_totalCount siap',
                          style: TextStyle(
                            fontSize: wide ? 12 : 10,
                            color: _tournamentMode ? _kYellow.withValues(alpha: 0.88) : Colors.white.withValues(alpha: 0.52),
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        )),
                      ]),
                    ],
                  )),
                  if (wide) ...[
                    _HeaderMetric(label: 'Pemain', value: '$_totalCount', icon: Icons.groups_2_rounded, color: _kGreen),
                    const SizedBox(width: 10),
                    _HeaderMetric(label: 'Siap', value: '$_readyCount', icon: Icons.task_alt_rounded, color: _kYellow),
                    const SizedBox(width: 12),
                  ],
                  _Btn(
                    icon: Icons.leaderboard_rounded,
                    iconColor: _kYellow,
                    accent: _kYellow,
                    onTap: () => showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      isScrollControlled: true,
                      builder: (_) => RoomInfoPanel(
                        roomCode: widget.roomCode,
                        myName: widget.userName,
                        myUserId: _userId,
                        hostName: _hostName,
                        onlinePlayers: onlinePlayers,
                        avatarColorForName: _avatarColor,
                        initialsForName: _initials,
                        initialTab: 1,
                        onTapPlayer: (name, id) => showPlayerProfile(
                          context: context,
                          playerName: name,
                          senderId: id,
                          fallbackColor: _avatarColor(name),
                          fallbackInitials: _initials(name),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
    }),
  );

  // ══════════════════════════════════════════════════════════
  // WAITING ROOM — Split panel, NO scroll
  //
  // Layout portrait:
  //   ┌──────────────────────────────┐
  //   │  TOP BAR compact (info+siap) │  ← ~100px
  //   ├─────────────┬────────────────┤
  //   │  PEMAIN     │  💬 CHAT live  │  ← Expanded
  //   │  (grid)     │  + input bar   │
  //   ├─────────────┴────────────────┤
  //   │  [Tandai Siap]  [Mulai]      │  ← action bar
  //   └──────────────────────────────┘
  // ══════════════════════════════════════════════════════════
  Widget _waitingRoom() {
    return LayoutBuilder(builder: (context, constraints) {
      final tallEnough = constraints.maxHeight >= 560;
      final wide = constraints.maxWidth >= 980 && tallEnough;
      final desktop = constraints.maxWidth >= 1180 && tallEnough;
      final maxW = _arenaMaxWidth(context);
      final keyboardOpen = View.of(context).viewInsets.bottom > 0;
      if (constraints.maxWidth < 700 || constraints.maxHeight < 500) {
        return SafeArea(
          top: false,
          bottom: false,
          child: Column(children: [
            if (!keyboardOpen && constraints.maxHeight >= 420)
              _WaitingTopBar(
                category: _nextCat, difficulty: _nextDiff, total: _nextTotal,
                readyCount: _readyCount, totalCount: _totalCount, isHost: isHost,
                onEditTap: isHost ? _showEditInfoSheet : null,
              ),
            Expanded(
              child: ResponsivePaneView(
                primaryId: 'waiting-players',
                primaryLabel: 'Pemain',
                primaryIcon: Icons.groups_rounded,
                primaryOnRight: false,
                dark: true,
                accent: _kYellow,
                primary: _PlayersPanel(
                  players: _activePlayers, myName: widget.userName,
                  myUserId: _userId, readyCount: _readyCount, totalCount: _totalCount,
                  avatarColor: _avatarColor, initials: _initials,
                ),
                secondary: _WaitingChatPanel(
                  msgStream: _msgStream, userId: _userId, userName: widget.userName,
                  msgCtrl: _msgCtrl, onSend: _sendMessage,
                  avatarColor: _avatarColor, initials: _initials,
                ),
              ),
            ),
            if (!keyboardOpen)
              _ActionBar(
                isHost: isHost, isReady: _isReady, canStart: _canStart,
                readyCount: _readyCount, totalCount: _totalCount,
                onReady: _toggleReady,
                onStart: _canStart ? onShowTournamentSetup : null,
              ),
          ]),
        );
      }

      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF080712), Color(0xFF14091F), Color(0xFF07101B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.85, -0.92),
                  radius: 1.15,
                  colors: [
                    _kYellow.withValues(alpha: 0.18),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.92, 0.78),
                  radius: 1.05,
                  colors: [
                    _kRed.withValues(alpha: 0.13),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(top: 0, left: 0, right: 0, height: desktop ? 230 : 170,
              child: IgnorePointer(child: _FireBg())),

          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  wide ? 22 : 12,
                  wide ? 18 : 10,
                  wide ? 22 : 12,
                  wide ? 18 : 0,
                ),
                child: wide
                    ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SizedBox(
                    width: desktop ? 330 : 300,
                    child: Column(children: [
                      _WaitingTopBar(
                        category: _nextCat,
                        difficulty: _nextDiff,
                        total: _nextTotal,
                        readyCount: _readyCount,
                        totalCount: _totalCount,
                        isHost: isHost,
                        onEditTap: isHost ? _showEditInfoSheet : null,
                      ),
                      const SizedBox(height: 14),
                      _TournamentBriefCard(
                        category: _nextCat,
                        difficulty: _nextDiff,
                        total: _nextTotal,
                        readyCount: _readyCount,
                        totalCount: _totalCount,
                        canStart: _canStart,
                        isHost: isHost,
                      ),
                      const Spacer(),
                      _ActionBar(
                        isHost: isHost,
                        isReady: _isReady,
                        canStart: _canStart,
                        readyCount: _readyCount,
                        totalCount: _totalCount,
                        onReady: _toggleReady,
                        onStart: _canStart ? onShowTournamentSetup : null,
                        vertical: true,
                      ),
                    ]),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 11,
                    child: _PlayersPanel(
                      players: _activePlayers,
                      myName: widget.userName,
                      myUserId: _userId,
                      readyCount: _readyCount,
                      totalCount: _totalCount,
                      avatarColor: _avatarColor,
                      initials: _initials,
                      gridMode: true,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 13,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: DecoratedBox(
                        decoration: _arenaCardDecoration(accent: _kYellow),
                        child: _WaitingChatPanel(
                          msgStream: _msgStream,
                          userId: _userId,
                          userName: widget.userName,
                          msgCtrl: _msgCtrl,
                          onSend: _sendMessage,
                          avatarColor: _avatarColor,
                          initials: _initials,
                        ),
                      ),
                    ),
                  ),
                ])
                    : Column(children: [
                  _WaitingTopBar(
                    category: _nextCat,
                    difficulty: _nextDiff,
                    total: _nextTotal,
                    readyCount: _readyCount,
                    totalCount: _totalCount,
                    isHost: isHost,
                    onEditTap: isHost ? _showEditInfoSheet : null,
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Row(children: [
                      Flexible(
                        flex: 38,
                        child: _PlayersPanel(
                          players: _activePlayers,
                          myName: widget.userName,
                          myUserId: _userId,
                          readyCount: _readyCount,
                          totalCount: _totalCount,
                          avatarColor: _avatarColor,
                          initials: _initials,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        flex: 62,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: DecoratedBox(
                            decoration: _arenaCardDecoration(accent: _kYellow, alpha: 0.06),
                            child: _WaitingChatPanel(
                              msgStream: _msgStream,
                              userId: _userId,
                              userName: widget.userName,
                              msgCtrl: _msgCtrl,
                              onSend: _sendMessage,
                              avatarColor: _avatarColor,
                              initials: _initials,
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  _ActionBar(
                    isHost: isHost,
                    isReady: _isReady,
                    canStart: _canStart,
                    readyCount: _readyCount,
                    totalCount: _totalCount,
                    onReady: _toggleReady,
                    onStart: _canStart ? onShowTournamentSetup : null,
                  ),
                ]),
              ),
            ),
          ),
        ]),
      );
    });
  }

  // ══════════════════════════════════════════════════════════
  // ACTIVE ARENA
  // ══════════════════════════════════════════════════════════
  Widget _activeArena(bool quizOpen) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final h = constraints.maxHeight;
      final maxW = _arenaMaxWidth(context);

      final canInlineQuiz = activeQuiz != null && _useInlineQuizPanel(Size(w, h));
      final threePane = canInlineQuiz && w >= 1260 && h >= 560;
      final twoPane = w >= 900 && h >= 480 && !threePane;

      final sideW = _clampDouble(w * 0.22, 238, w >= 1500 ? 320 : 286);
      final quizW = _clampDouble(w * 0.31, 372, w >= 1500 ? 500 : 456);
      final gap = w >= 1280 ? 14.0 : 10.0;

      final chat = ClipRRect(
        borderRadius: BorderRadius.circular(w >= 900 ? 24 : 0),
        child: DecoratedBox(
          decoration: w >= 900
              ? _arenaCardDecoration(accent: _kYellow, alpha: 0.052, radius: 24)
              : const BoxDecoration(),
          child: Column(children: [
            if (w >= 900)
              _ArenaChatHeader(round: _tournamentCurr, total: _tournamentTotal, quizOpen: quizOpen),
            Expanded(child: _activeChat()),
            _InputBar(controller: _msgCtrl, quizOpen: quizOpen, onSend: _sendMessage),
          ]),
        ),
      );

      Widget content;
      if (threePane) {
        content = Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: sideW,
            child: Column(children: [
              _ProgressBanner(
                current: _tournamentCurr,
                total: _tournamentTotal,
                quizOpen: quizOpen,
                desktop: true,
              ),
              SizedBox(height: gap),
              Expanded(
                child: _ArenaParticipantsPanel(
                  players: _activePlayers,
                  scores: _tScores,
                  myName: widget.userName,
                  myUserId: _userId,
                  avatarColor: _avatarColor,
                  initials: _initials,
                ),
              ),
            ]),
          ),
          SizedBox(width: gap),
          Expanded(child: chat),
          SizedBox(width: gap),
          SizedBox(
            width: quizW,
            child: SlideTransition(
              position: panelSlide,
              child: _quizPanel(docked: true),
            ),
          ),
        ]);
      } else if (twoPane) {
        final compactQuizHeight = activeQuiz == null
            ? 0.0
            : _clampDouble(h * 0.48, 285, h >= 720 ? 430 : 370);
        content = Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: _clampDouble(w * 0.26, 230, 300),
            child: Column(children: [
              _ProgressBanner(
                current: _tournamentCurr,
                total: _tournamentTotal,
                quizOpen: quizOpen,
                desktop: true,
              ),
              SizedBox(height: gap),
              Expanded(
                child: _ArenaParticipantsPanel(
                  players: _activePlayers,
                  scores: _tScores,
                  myName: widget.userName,
                  myUserId: _userId,
                  avatarColor: _avatarColor,
                  initials: _initials,
                ),
              ),
            ]),
          ),
          SizedBox(width: gap),
          Expanded(
            child: Column(children: [
              if (activeQuiz != null) ...[
                SizedBox(
                  height: compactQuizHeight,
                  child: SlideTransition(
                    position: panelSlide,
                    child: _quizPanel(docked: true, compact: true),
                  ),
                ),
                SizedBox(height: gap),
              ],
              Expanded(child: chat),
            ]),
          ),
        ]);
      } else {
        content = SafeArea(
          top: false,
          bottom: false,
          child: Column(children: [
            if (h >= 460 && MediaQuery.viewInsetsOf(context).bottom == 0)
              _ProgressBanner(current: _tournamentCurr, total: _tournamentTotal, quizOpen: quizOpen),
            Expanded(
              child: activeQuiz == null
                  ? _activeChat()
                  : ResponsivePaneView(
                      primaryId: activeQuiz!['id'] ?? 'quiz',
                      primaryLabel: 'Soal',
                      dark: true,
                      accent: _kYellow,
                      primary: SlideTransition(
                        position: panelSlide,
                        child: _quizPanel(docked: true, compact: true),
                      ),
                      secondary: _activeChat(),
                    ),
            ),
            _InputBar(controller: _msgCtrl, quizOpen: quizOpen, onSend: _sendMessage),
          ]),
        );
      }

      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF070712), Color(0xFF12091E), Color(0xFF07111B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.88, -0.90),
                  radius: 1.10,
                  colors: [_kYellow.withValues(alpha: 0.11), Colors.transparent],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.95, 0.95),
                  radius: 1.0,
                  colors: [_kRed.withValues(alpha: 0.10), Colors.transparent],
                ),
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  w >= 900 ? 16 : 0,
                  w >= 900 ? 14 : 0,
                  w >= 900 ? 16 : 0,
                  w >= 900 ? 14 : 0,
                ),
                child: content,
              ),
            ),
          ),
        ]),
      );
    });
  }

  Widget _activeChat() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _msgStream,
      builder: (_, snap) {
        final raw = snap.data ?? [];
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

        // Bot loading dari pesan chat tetap dipertahankan; sinyal turnamen
        // sekarang dipisah ke tabel room_events agar tidak bercampur dengan chat.
        if (raw.isNotEmpty && !isHost) {
          final last = raw.last;
          final looksLoading = last['is_bot'] == true &&
              (last['text'] as String? ?? '').toLowerCase()
                  .contains('menyiapkan soal') &&
              activeQuiz == null;
          if (looksLoading != _nonHostBotLoad) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _nonHostBotLoad = looksLoading);
            });
          }
        }

        final msgs = raw.map(ChatMessage.fromJson).toList();
        if (msgs.isEmpty) {
          return Center(child: Text('Arena siap! Turnamen dimulai sebentar lagi.',
              style: TextStyle(fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.40))));
        }

        return ListView.builder(
          controller: _scrollCtrl,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          itemCount: msgs.length,
          itemBuilder: (_, i) {
            final msg = msgs[i];
            if (msg.isBot) {
              return msg.text.startsWith('📊RESULT:')
                  ? QuizResultBubble(rawText: msg.text)
                  : const SizedBox.shrink();
            }
            final isMe = _userId.isNotEmpty
                ? msg.isMe(_userId) : msg.sender == widget.userName;
            final prev = i > 0 ? msgs[i - 1] : null;
            final next = i < msgs.length - 1 ? msgs[i + 1] : null;
            final sameP = prev != null && !prev.isBot && prev.sender == msg.sender &&
                msg.createdAt.difference(prev.createdAt).inMinutes < 3;
            final sameN = next != null && !next.isBot && next.sender == msg.sender &&
                next.createdAt.difference(msg.createdAt).inMinutes < 3;
            return _ActiveBubble(
              msg: msg, isMe: isMe,
              avatarColor: _avatarColor(msg.sender),
              initials: _initials(msg.sender),
              isGrouped: sameP, isLastInGroup: !sameN,
              onAvatarTap: () => showPlayerProfile(
                  context:          context,
                  playerName:       msg.sender,
                  senderId:         msg.senderId,
                  fallbackColor:    _avatarColor(msg.sender),
                  fallbackInitials: _initials(msg.sender)),
            );
          },
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════
  // QUIZ PANEL
  // ══════════════════════════════════════════════════════════
  Widget _quizPanel({bool docked = false, bool compact = false}) {
    final quiz = activeQuiz!;
    final correctKey = quiz['correct_key'] as String;
    final isClosed = quiz['status'] == 'closed';
    final diffKey = (quiz['difficulty'] as String? ?? selectedDifficultyKey).toLowerCase();
    final wide = _isWideArena(context);

    final raw = quiz['options'];
    final List<String> opts;
    if (raw is String) {
      final d = jsonDecode(raw);
      opts = d is Map
          ? ['A', 'B', 'C', 'D'].where((k) => d.containsKey(k)).map((k) => '$k. ${d[k]}').toList()
          : List<String>.from(d as List);
    } else if (raw is Map) {
      opts = ['A', 'B', 'C', 'D'].where((k) => raw.containsKey(k)).map((k) => '$k. ${raw[k]}').toList();
    } else {
      opts = List<String>.from(raw as List);
    }

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Align(
          alignment: docked ? Alignment.center : Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: docked ? double.infinity : (wide ? 780 : double.infinity),
              maxHeight: docked
                  ? (compact
                  ? double.infinity
                  : MediaQuery.of(context).size.height - 126)
                  : MediaQuery.of(context).size.height * (wide ? 0.74 : 0.82),
            ),
            child: Container(
              margin: docked
                  ? EdgeInsets.zero
                  : EdgeInsets.fromLTRB(wide ? 22 : 0, 0, wide ? 22 : 0, wide ? 18 : 0),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF241006), Color(0xFF351A07), Color(0xFF181023)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: docked
                    ? BorderRadius.circular(28)
                    : BorderRadius.vertical(
                  top: const Radius.circular(30),
                  bottom: Radius.circular(wide ? 30 : 0),
                ),
                border: Border.all(color: _kYellow.withValues(alpha: 0.26), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.48),
                    blurRadius: 34,
                    offset: const Offset(0, -12),
                  ),
                  BoxShadow(
                    color: _kYellow.withValues(alpha: 0.16),
                    blurRadius: 46,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              child: Column(mainAxisSize: docked ? MainAxisSize.max : MainAxisSize.min, children: [
                Padding(
                  padding: EdgeInsets.only(top: compact ? 8 : 11),
                  child: Container(
                    width: compact ? 40 : 48,
                    height: compact ? 3 : 4,
                    decoration: BoxDecoration(
                      color: _kYellow.withValues(alpha: 0.42),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(wide ? (compact ? 16 : 22) : 16, compact ? 10 : 14, wide ? (compact ? 16 : 22) : 16, compact ? 14 : 22),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        _RoundPill(current: _tournamentCurr, total: _tournamentTotal),
                        const Spacer(),
                        if (isClosed)
                          _StatePill(label: 'Hasil ronde', icon: Icons.fact_check_rounded, color: _kGreen)
                        else if (secondsLeft > 0)
                          _TimerChip(seconds: secondsLeft, diffKey: diffKey),
                      ]),
                      const SizedBox(height: 16),
                      Container(
                        padding: EdgeInsets.all(wide ? (compact ? 14 : 20) : 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.075),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                        ),
                        child: Text(
                          quiz['question'] as String? ?? '',
                          style: TextStyle(
                            fontSize: wide ? (compact ? 15.5 : 18) : 14.8,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.42,
                            letterSpacing: -0.15,
                          ),
                        ),
                      ),
                      SizedBox(height: compact ? 10 : 14),
                      ...opts.map((opt) {
                        final key = opt.substring(0, 1);
                        final text = opt.length > 3 ? opt.substring(3) : opt;
                        final isCorrect = key == correctKey;
                        final revealCorrect = isClosed;
                        final showAsCorrect = revealCorrect && isCorrect;
                        final isSelected = myChosenKey == key;
                        Color bg, border, textCol;
                        Widget? trail;

                        if (isClosed) {
                          if (isCorrect) {
                            bg = _kGreen.withValues(alpha: 0.17);
                            border = _kGreen;
                            textCol = Colors.white;
                            trail = const Icon(Icons.check_circle_rounded, color: _kGreen, size: 22);
                          } else if (isSelected) {
                            bg = _kRed.withValues(alpha: 0.15);
                            border = _kRed;
                            textCol = Colors.white.withValues(alpha: 0.80);
                            trail = const Icon(Icons.cancel_rounded, color: _kRed, size: 22);
                          } else {
                            bg = Colors.white.withValues(alpha: 0.045);
                            border = Colors.white.withValues(alpha: 0.09);
                            textCol = Colors.white.withValues(alpha: 0.48);
                          }
                        } else if (isSelected) {
                          bg = _kYellow.withValues(alpha: 0.17);
                          border = _kYellow;
                          textCol = Colors.white;
                          trail = Icon(Icons.radio_button_checked_rounded, color: _kYellow, size: 20);
                        } else {
                          bg = Colors.white.withValues(alpha: 0.065);
                          border = Colors.white.withValues(alpha: 0.12);
                          textCol = Colors.white.withValues(alpha: 0.88);
                        }

                        return Padding(
                          padding: EdgeInsets.only(bottom: compact ? 8 : 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: (!hasAnswered && !isClosed) ? () => submitAnswer(key) : null,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: EdgeInsets.symmetric(horizontal: wide ? (compact ? 12 : 16) : 13, vertical: wide ? (compact ? 10 : 14) : 12),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: border, width: isSelected || showAsCorrect ? 1.8 : 1.2),
                                boxShadow: (isSelected || showAsCorrect)
                                    ? [BoxShadow(color: border.withValues(alpha: 0.18), blurRadius: 18, offset: const Offset(0, 8))]
                                    : null,
                              ),
                              child: Row(children: [
                                Container(
                                  width: wide ? (compact ? 32 : 38) : 34,
                                  height: wide ? (compact ? 32 : 38) : 34,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      border.withValues(alpha: 0.28),
                                      border.withValues(alpha: 0.10),
                                    ]),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: border.withValues(alpha: 0.45)),
                                  ),
                                  child: Center(child: Text(key, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: border))),
                                ),
                                const SizedBox(width: 13),
                                Expanded(child: Text(text, style: TextStyle(fontSize: wide ? (compact ? 13.8 : 15.5) : 13.8, fontWeight: FontWeight.w700, color: textCol, height: 1.3))),
                                if (trail != null) ...[const SizedBox(width: 10), trail],
                              ]),
                            ),
                          ),
                        );
                      }),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  // ── Edit info sheet ───────────────────────────────────────
  void _showEditInfoSheet() {
    String sc = _nextCat.isNotEmpty ? _nextCat : '🌍 Umum';
    String sd = _nextDiff.isNotEmpty ? _nextDiff : 'mudah';
    int    st = _nextTotal > 0 ? _nextTotal : 5;
    const cats = ['🌍 Umum','🔬 Sains','🎬 Hiburan','⚽ Olahraga',
      '🏛️ Sejarah','🇮🇩 Indonesia','🍔 Makanan','🌿 Alam',
      '🎮 Game','💻 Teknologi','🎵 Musik','📚 Sastra',
      '🧠 Logika','🌏 Geografi','🎨 Seni','🚀 Luar Angkasa'];
    const diffs = [
      ('mudah',  '⭐', 'Mudah',  _kGreen),
      ('sedang', '⚡', 'Sedang', _kYellow),
      ('sulit',  '🔥', 'Sulit',  _kRed),
    ];
    const totals = [3, 5, 7, 10];
    showModalBottomSheet(
      context: context, backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setM) => Container(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.80),
          decoration: const BoxDecoration(
              color: Color(0xFF1A1028),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            Container(width: 36, height: 4,
                decoration: BoxDecoration(color: Colors.white24,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 14),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 20),
                child: Row(children: [
                  Text('🏆', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 8),
                  Text('Info Turnamen Berikutnya',
                      style: TextStyle(fontSize: 16,
                          fontWeight: FontWeight.w800, color: Colors.white)),
                ])),
            Flexible(child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              children: [
                const _Label('JUMLAH SOAL'), const SizedBox(height: 8),
                Row(children: totals.map((n) => Expanded(child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => setM(() => st = n),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 130),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                          color: st == n
                              ? _kYellow.withValues(alpha: 0.15)
                              : Colors.white10,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: st == n
                                  ? _kYellow.withValues(alpha: 0.65)
                                  : Colors.transparent,
                              width: 2)),
                      child: Column(children: [
                        Text('$n', style: TextStyle(fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: st == n ? _kYellow : Colors.white54)),
                        Text('soal', style: TextStyle(fontSize: 9,
                            color: st == n
                                ? _kYellow.withValues(alpha: 0.70)
                                : Colors.white38)),
                      ]),
                    ),
                  ),
                ))).toList()),
                const SizedBox(height: 16),
                const _Label('KESULITAN'), const SizedBox(height: 8),
                Row(children: diffs.map((d) => Expanded(child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setM(() => sd = d.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                          color: sd == d.$1
                              ? d.$4.withValues(alpha: 0.18) : Colors.white10,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: sd == d.$1 ? d.$4 : Colors.transparent,
                              width: 2)),
                      child: Column(children: [
                        Text(d.$2,
                            style: const TextStyle(fontSize: 22)),
                        const SizedBox(height: 4),
                        Text(d.$3, style: TextStyle(fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: sd == d.$1 ? d.$4 : Colors.white54)),
                      ]),
                    ),
                  ),
                ))).toList()),
                const SizedBox(height: 16),
                const _Label('KATEGORI'), const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: cats.map((cat) {
                  final sel = cat == sc;
                  return GestureDetector(
                    onTap: () => setM(() => sc = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 130),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                          color: sel
                              ? _kYellow.withValues(alpha: 0.15) : Colors.white10,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: sel
                                  ? _kYellow.withValues(alpha: 0.55)
                                  : Colors.transparent)),
                      child: Text(cat, style: TextStyle(fontSize: 12,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                          color: sel ? _kYellow : Colors.white70)),
                    ),
                  );
                }).toList()),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () async {
                    // Pop dulu agar sheet tertutup, lalu simpan ke DB.
                    // PENTING: jangan panggil setState setelah Navigator.pop(ctx)
                    // karena ctx (StatefulBuilder sheet) sudah di-dispose.
                    // _updateNextInfo memanggil setState pada _TCSState (bukan ctx)
                    // sehingga aman dipanggil setelah sheet ditutup.
                    Navigator.pop(ctx);
                    await _updateNextInfo(sc, sd, st);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [_kYellDk, _kYellow]),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(
                            color: _kYellDk.withValues(alpha: 0.6),
                            blurRadius: 0, offset: const Offset(0, 4))]),
                    child: const Center(child: Text('✅ Simpan',
                        style: TextStyle(fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white))),
                  ),
                ),
              ],
            )),
          ]),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// WAITING ROOM WIDGETS — Split Panel v2
// ══════════════════════════════════════════════════════════════

// ── TOP BAR compact: info turnamen + ready progress ───────────
class _WaitingTopBar extends StatelessWidget {
  final String category, difficulty;
  final int    total, readyCount, totalCount;
  final bool   isHost;
  final VoidCallback? onEditTap;

  const _WaitingTopBar({
    required this.category, required this.difficulty,
    required this.total,    required this.readyCount,
    required this.totalCount, required this.isHost,
    this.onEditTap,
  });

  @override
  Widget build(BuildContext context) {
    final allReady = totalCount >= 2 && readyCount == totalCount;
    final frac     = totalCount > 0 ? (readyCount / totalCount).clamp(0.0, 1.0) : 0.0;
    final (String em, Color col) = switch (difficulty) {
      'sulit'  => ('🔥', _kRed),
      'sedang' => ('⚡', _kYellow),
      _        => ('⭐', _kGreen),
    };
    final catEmoji = category.isNotEmpty ? category.split(' ').first : '❓';
    final catName  = category.isNotEmpty
        ? category.split(' ').skip(1).join(' ') : 'Belum ditentukan';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        border: Border(bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.07))),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Baris 1: info kategori + tombol edit
        Row(children: [
          // Trophy compact + badge
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFFDE68A), _kYellow, _kYellDk]),
              borderRadius: BorderRadius.circular(9),
              boxShadow: [BoxShadow(
                  color: _kYellow.withValues(alpha: 0.35),
                  blurRadius: 6, offset: const Offset(0, 2))],
            ),
            child: const Center(
                child: Text('🏆', style: TextStyle(fontSize: 16))),
          ),
          const SizedBox(width: 9),

          // Kategori + difficulty
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$catEmoji  $catName',
                  style: const TextStyle(fontSize: 13,
                      fontWeight: FontWeight.w800, color: Colors.white),
                  overflow: TextOverflow.ellipsis),
              Wrap(spacing: 5, runSpacing: 4, children: [
                _SmallBadge(label: '$em  ${_diffLabel(difficulty)}',
                    color: col),
                _SmallBadge(label: '$total soal',
                    color: Colors.white.withValues(alpha: 0.45)),
              ]),
            ],
          )),

          // Tombol atur (host saja)
          if (isHost && onEditTap != null)
            GestureDetector(
              onTap: onEditTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.tune_rounded, size: 12,
                      color: Colors.white.withValues(alpha: 0.60)),
                  const SizedBox(width: 4),
                  Text('Atur', style: TextStyle(fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.60))),
                ]),
              ),
            ),
        ]),

        const SizedBox(height: 8),

        // Baris 2: progress bar siap + label
        Row(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Stack(children: [
                Container(height: 4,
                    color: Colors.white.withValues(alpha: 0.08)),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: frac),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => FractionallySizedBox(
                    widthFactor: v,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: allReady
                            ? [_kGreenDk, _kGreen]
                            : [_kYellDk, _kYellow]),
                        boxShadow: [BoxShadow(
                            color: (allReady ? _kGreen : _kYellow)
                                .withValues(alpha: 0.55),
                            blurRadius: 5)],
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              key: ValueKey('$readyCount/$totalCount'),
              totalCount == 0
                  ? '⏳ Menunggu...'
                  : allReady
                  ? '✅ Semua siap!'
                  : '$readyCount/$totalCount siap',
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w700,
                  color: allReady
                      ? _kGreen
                      : Colors.white.withValues(alpha: 0.55)),
            ),
          ),
        ]),

        const SizedBox(height: 8),
      ]),
    );
  }

  static String _diffLabel(String d) => switch (d) {
    'sulit'  => 'Sulit',
    'sedang' => 'Sedang',
    _        => 'Mudah',
  };
}

class _SmallBadge extends StatelessWidget {
  final String label; final Color color;
  const _SmallBadge({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: color.withValues(alpha: 0.30)),
    ),
    child: Text(label, style: TextStyle(
        fontSize: 9.5, fontWeight: FontWeight.w700, color: color)),
  );
}

// ── PLAYERS PANEL kiri — grid tile compact, no scroll ─────────
class _PlayersPanel extends StatelessWidget {
  final List<Map<String, dynamic>> players;
  final String myName;
  final String myUserId;
  final int readyCount, totalCount;
  final Color Function(String) avatarColor;
  final String Function(String) initials;
  final bool gridMode;

  const _PlayersPanel({
    required this.players,
    required this.myName,
    required this.myUserId,
    required this.readyCount,
    required this.totalCount,
    required this.avatarColor,
    required this.initials,
    this.gridMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final allReady = totalCount >= 2 && readyCount == totalCount;
    return DecoratedBox(
      decoration: _arenaCardDecoration(accent: allReady ? _kGreen : _kYellow, alpha: 0.06),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _kYellow.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kYellow.withValues(alpha: 0.23)),
              ),
              child: const Icon(Icons.groups_2_rounded, size: 18, color: _kYellow),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Peserta Arena',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white)),
                SizedBox(height: 2),
                Text('Siap sebelum host memulai',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white38)),
              ]),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: allReady ? _kGreen.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.075),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: allReady ? _kGreen.withValues(alpha: 0.40) : Colors.white.withValues(alpha: 0.12)),
              ),
              child: Text('$readyCount/$totalCount',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: allReady ? _kGreen : Colors.white.withValues(alpha: 0.62))),
            ),
          ]),
        ),
        Container(height: 1, color: Colors.white.withValues(alpha: 0.06)),
        Expanded(
          child: players.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('🎮', style: TextStyle(fontSize: 30, color: Colors.white.withValues(alpha: 0.18))),
            const SizedBox(height: 8),
            Text('Menunggu pemain...',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.30))),
          ]))
              : LayoutBuilder(builder: (context, c) {
            final useGrid = gridMode && c.maxWidth >= 360;
            if (useGrid) {
              return GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: c.maxWidth >= 520 ? 3 : 2,
                  mainAxisExtent: 82,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: players.length,
                itemBuilder: (_, i) => _PlayerReadyTile(
                  player: players[i],
                  index: i,
                  myName: myName,
                  myUserId: myUserId,
                  avatarColor: avatarColor,
                  initials: initials,
                  compact: false,
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              itemCount: players.length,
              itemBuilder: (_, i) => _PlayerReadyTile(
                player: players[i],
                index: i,
                myName: myName,
                myUserId: myUserId,
                avatarColor: avatarColor,
                initials: initials,
                compact: true,
              ),
            );
          }),
        ),
      ]),
    );
  }
}

class _PlayerReadyTile extends StatelessWidget {
  final Map<String, dynamic> player;
  final int index;
  final String myName;
  final String myUserId;
  final Color Function(String) avatarColor;
  final String Function(String) initials;
  final bool compact;

  const _PlayerReadyTile({
    required this.player,
    required this.index,
    required this.myName,
    required this.myUserId,
    required this.avatarColor,
    required this.initials,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final name = player['player_name'] as String? ?? '?';
    final uid = player['user_id']?.toString() ?? '';
    final ready = player['is_ready'] == true;
    final isMe = myUserId.isNotEmpty ? uid == myUserId : name == myName;
    final col = avatarColor(name);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 260 + index * 32),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 10 * (1 - v)), child: child),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: compact ? 8 : 0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12, vertical: compact ? 9 : 10),
          decoration: BoxDecoration(
            gradient: ready
                ? LinearGradient(colors: [_kGreen.withValues(alpha: 0.15), _kGreenDk.withValues(alpha: 0.08)])
                : LinearGradient(colors: [Colors.white.withValues(alpha: 0.055), Colors.white.withValues(alpha: 0.03)]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ready ? _kGreen.withValues(alpha: 0.32) : Colors.white.withValues(alpha: 0.085)),
          ),
          child: Row(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: compact ? 34 : 38,
                height: compact ? 34 : 38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [col, _darken(col)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: col.withValues(alpha: 0.24), blurRadius: 12, offset: const Offset(0, 5))],
                ),
                child: Center(child: Text(initials(name), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white))),
              ),
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: ready ? _kGreen : Colors.white.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF0D0A16), width: 1.6),
                  ),
                  child: Icon(ready ? Icons.check_rounded : Icons.more_horiz_rounded, size: 8, color: Colors.white),
                ),
              ),
            ]),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Row(children: [
                Flexible(child: Text(name,
                    style: TextStyle(fontSize: compact ? 12 : 12.5, fontWeight: FontWeight.w800, color: Colors.white.withValues(alpha: 0.92)),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1)),
                if (isMe) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: _kYellow.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: _kYellow.withValues(alpha: 0.26)),
                    ),
                    child: const Text('Kamu', style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.w900, color: _kYellow)),
                  ),
                ],
              ]),
              const SizedBox(height: 3),
              Text(ready ? 'Siap bertanding' : 'Belum siap',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: ready ? _kGreen.withValues(alpha: 0.90) : Colors.white.withValues(alpha: 0.34))),
            ])),
          ]),
        ),
      ),
    );
  }
}

// ── CHAT PANEL kanan — scroll internal + input di bawah ───────
class _WaitingChatPanel extends StatefulWidget {
  final Stream<List<Map<String, dynamic>>> msgStream;
  final String userId, userName;
  final TextEditingController msgCtrl;
  final VoidCallback onSend;
  final Color Function(String) avatarColor;
  final String Function(String) initials;

  const _WaitingChatPanel({
    required this.msgStream,   required this.userId,
    required this.userName,    required this.msgCtrl,
    required this.onSend,      required this.avatarColor,
    required this.initials,
  });

  @override
  State<_WaitingChatPanel> createState() => _WaitingChatPanelState();
}

class _WaitingChatPanelState extends State<_WaitingChatPanel> {
  final _scroll = ScrollController();

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOut);
      }
    });
  }

  @override
  void dispose() { _scroll.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Label header chat
      Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.03),
          border: Border(bottom: BorderSide(
              color: Colors.white.withValues(alpha: 0.06))),
        ),
        child: Row(children: [
          const Text('💬', style: TextStyle(fontSize: 12)),
          const SizedBox(width: 5),
          const Text('Obrolan',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800,
                  color: Colors.white)),
          const Spacer(),
          Flexible(
            child: Text('sambil menunggu',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 9.5,
                    color: Colors.white.withValues(alpha: 0.30),
                    fontStyle: FontStyle.italic)),
          ),
        ]),
      ),

      // Bubble list — scrollable
      Expanded(
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: widget.msgStream,
          builder: (_, snap) {
            final raw = (snap.data ?? [])
                .where((m) => m['is_bot'] != true).toList();

            if (raw.isEmpty) {
              return Center(child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('💬', style: TextStyle(fontSize: 28,
                      color: Colors.white.withValues(alpha: 0.15))),
                  const SizedBox(height: 8),
                  Text('Belum ada pesan...',
                      style: TextStyle(fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.25))),
                ],
              ));
            }

            final msgs = raw.map(ChatMessage.fromJson).toList();
            _scrollToBottom();

            return ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              itemCount: msgs.length,
              itemBuilder: (_, i) {
                final msg  = msgs[i];
                final isMe = widget.userId.isNotEmpty
                    ? msg.isMe(widget.userId)
                    : msg.sender == widget.userName;
                return _WaitingBubble(
                  msg:         msg,
                  isMe:        isMe,
                  avatarColor: widget.avatarColor(msg.sender),
                  initials:    widget.initials(msg.sender),
                );
              },
            );
          },
        ),
      ),

      // Input bar
      _ChatInputBar(
        controller: widget.msgCtrl,
        onSend:     widget.onSend,
      ),
    ]);
  }
}

// Input bar ringan khusus panel chat waiting
class _ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  const _ChatInputBar({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          8, 8, 8, 8 + MediaQuery.of(context).padding.bottom * 0.5),
      decoration: BoxDecoration(
        color: const Color(0xFF100D1E),
        border: Border(top: BorderSide(
            color: Colors.white.withValues(alpha: 0.09))),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: _kYellow.withValues(alpha: 0.25), width: 1),
            ),
            child: TextField(
              controller: controller,
              style: const TextStyle(
                  fontSize: 13.5,
                  color: Colors.white,
                  height: 1.4),
              maxLines: 3,
              minLines: 1,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: 'Ketik pesan...',
                hintStyle: TextStyle(fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.38)),
                isDense: false,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 7),
        GestureDetector(
          onTap: () { HapticFeedback.lightImpact(); onSend(); },
          child: Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [_kYellDk, _kYellow],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [BoxShadow(
                  color: _kYellDk.withValues(alpha: 0.45),
                  blurRadius: 0, offset: const Offset(0, 2.5))],
            ),
            child: const Icon(Icons.send_rounded,
                size: 18, color: Colors.white),
          ),
        ),
      ]),
    );
  }
}

// ── HEADER LAMA (tidak dipakai lagi, tapi tetap ada agar tidak
// error jika ada referensi lain) ─────────────────────────────
class _WaitingHeader extends StatefulWidget {
  final int totalCount, readyCount;
  const _WaitingHeader({required this.totalCount, required this.readyCount});
  @override State<_WaitingHeader> createState() => _WaitingHeaderState();
}
class _WaitingHeaderState extends State<_WaitingHeader> {
  @override void dispose() { super.dispose(); }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

// ── ACTION BAR ────────────────────────────────────────────────
class _ActionBar extends StatelessWidget {
  final bool isHost, isReady, canStart;
  final int readyCount, totalCount;
  final VoidCallback onReady;
  final VoidCallback? onStart;
  final bool vertical;

  const _ActionBar({
    required this.isHost,
    required this.isReady,
    required this.canStart,
    required this.readyCount,
    required this.totalCount,
    required this.onReady,
    this.onStart,
    this.vertical = false,
  });

  @override
  Widget build(BuildContext context) {
    final hint = totalCount < 2
        ? 'Butuh minimal 2 pemain untuk memulai duel arena.'
        : 'Menunggu semua peserta menekan siap ($readyCount/$totalCount).';

    final readyButton = _PillBtn(
      label: isReady ? '✅  Kamu Siap' : '👋  Tandai Siap',
      colors: isReady ? [_kGreenDk, _kGreen] : [_kYellDk, _kYellow],
      glowColor: isReady ? _kGreen : _kYellow,
      onTap: onReady,
    );

    final startButton = _PillBtn(
      label: canStart ? '🚀  Mulai Turnamen' : '🔒  Belum Bisa Mulai',
      colors: canStart ? [_kRedDk, _kRed] : [const Color(0xFF1A1A2A), const Color(0xFF222234)],
      textColor: canStart ? Colors.white : Colors.white.withValues(alpha: 0.24),
      glowColor: canStart ? _kRed : null,
      onTap: canStart ? onStart : null,
    );

    return Container(
      padding: EdgeInsets.fromLTRB(vertical ? 0 : 14, vertical ? 0 : 12, vertical ? 0 : 14,
          vertical ? 0 : MediaQuery.of(context).padding.bottom + 12),
      decoration: vertical
          ? null
          : BoxDecoration(
        color: const Color(0xFF0D0A16).withValues(alpha: 0.96),
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.07))),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (isHost && !canStart && MediaQuery.sizeOf(context).height >= 520) ...[
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: Container(
              key: ValueKey('$totalCount-$readyCount'),
              margin: EdgeInsets.only(bottom: vertical ? 12 : 10),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.055),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
              ),
              child: Row(children: [
                Icon(totalCount < 2 ? Icons.group_add_rounded : Icons.hourglass_bottom_rounded,
                    size: 16, color: totalCount < 2 ? _kYellow : _kGreen),
                const SizedBox(width: 9),
                Expanded(child: Text(
                  hint,
                  style: TextStyle(fontSize: 11.5, height: 1.25, color: Colors.white.withValues(alpha: 0.56), fontWeight: FontWeight.w700),
                )),
              ]),
            ),
          ),
        ],
        if (vertical)
          Column(children: [
            readyButton,
            if (isHost) ...[const SizedBox(height: 10), startButton],
          ])
        else
          Row(children: [
            Expanded(child: readyButton),
            if (isHost) ...[const SizedBox(width: 10), Expanded(child: startButton)],
          ]),
      ]),
    );
  }
}

// ── PILL BUTTON ───────────────────────────────────────────────
class _PillBtn extends StatefulWidget {
  final String label;
  final List<Color> colors;
  final Color? textColor, glowColor;
  final VoidCallback? onTap;
  const _PillBtn({required this.label, required this.colors,
    this.textColor, this.glowColor, this.onTap});
  @override State<_PillBtn> createState() => _PillBtnState();
}
class _PillBtnState extends State<_PillBtn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _s;
  @override void initState() {
    super.initState();
    _c = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 70));
    _s = Tween<double>(begin: 1.0, end: 0.95)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeOut));
  }
  @override void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final en = widget.onTap != null;
    final disabled = !en;
    return GestureDetector(
      onTapDown: en ? (_) { HapticFeedback.lightImpact(); _c.forward(); } : null,
      onTapUp: en ? (_) { _c.reverse(); widget.onTap?.call(); } : null,
      onTapCancel: () => _c.reverse(),
      child: AnimatedBuilder(
        animation: _s,
        builder: (_, child) => Transform.scale(scale: _s.value, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 54,
          decoration: BoxDecoration(
            gradient: !disabled
                ? LinearGradient(colors: widget.colors,
                begin: Alignment.topLeft, end: Alignment.bottomRight)
                : null,
            color: disabled ? widget.colors.first : null,
            borderRadius: BorderRadius.circular(16),
            border: disabled
                ? Border.all(color: Colors.white.withValues(alpha: 0.08)) : null,
            boxShadow: !disabled ? [
              BoxShadow(
                  color: (widget.glowColor ?? widget.colors.first)
                      .withValues(alpha: 0.45),
                  blurRadius: 0, offset: const Offset(0, 3.5)),
              if (widget.glowColor != null)
                BoxShadow(
                    color: widget.glowColor!.withValues(alpha: 0.18),
                    blurRadius: 14, offset: const Offset(0, 6)),
            ] : null,
          ),
          child: Stack(children: [
            if (!disabled)
              Positioned(top: 0, left: 0, right: 0,
                child: Container(height: 22,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.white.withValues(alpha: 0.18),
                      Colors.white.withValues(alpha: 0.0),
                    ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16)),
                  ),
                ),
              ),
            Center(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(widget.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                    color: widget.textColor ?? Colors.white,
                    letterSpacing: 0.2)))),
          ]),
        ),
      ),
    );
  }
}

// ── WAITING CHAT BUBBLE ───────────────────────────────────────
class _WaitingBubble extends StatelessWidget {
  final ChatMessage msg;
  final bool isMe;
  final Color avatarColor;
  final String initials;
  const _WaitingBubble({required this.msg, required this.isMe,
    required this.avatarColor, required this.initials});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
        left: isMe ? 52 : 0, right: isMe ? 0 : 52, bottom: 6),
    child: Row(
      mainAxisAlignment:
      isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!isMe) ...[
          Container(
            width: 26, height: 26,
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [avatarColor, _darken(avatarColor)]),
                shape: BoxShape.circle),
            child: Center(child: Text(initials,
                style: const TextStyle(fontSize: 9,
                    fontWeight: FontWeight.w900, color: Colors.white))),
          ),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
                color: isMe
                    ? _kYellow.withValues(alpha: 0.13)
                    : Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(isMe ? 16 : 4),
                    bottomRight: Radius.circular(isMe ? 4 : 16)),
                border: Border.all(
                    color: isMe
                        ? _kYellow.withValues(alpha: 0.20)
                        : Colors.white.withValues(alpha: 0.07))),
            child: Text(msg.text,
                style: TextStyle(fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.90), height: 1.4)),
          ),
        ),
      ],
    ),
  );
}


// ══════════════════════════════════════════════════════════════
// ACTIVE ARENA WIDGETS
// ══════════════════════════════════════════════════════════════

class _ProgressBanner extends StatelessWidget {
  final int current, total;
  final bool quizOpen;
  final bool desktop;
  const _ProgressBanner({
    required this.current,
    required this.total,
    required this.quizOpen,
    this.desktop = false,
  });

  @override
  Widget build(BuildContext context) {
    final done = (current - (quizOpen ? 1 : 0)).clamp(0, total);
    final frac = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: EdgeInsets.fromLTRB(desktop ? 18 : 14, desktop ? 18 : 10, desktop ? 18 : 14, desktop ? 18 : 11),
      decoration: desktop
          ? _arenaCardDecoration(accent: _kYellow, alpha: 0.07)
          : BoxDecoration(
        gradient: LinearGradient(colors: [_kYellDk.withValues(alpha: 0.14), _kYellow.withValues(alpha: 0.06)]),
        border: Border(bottom: BorderSide(color: _kYellow.withValues(alpha: 0.20))),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: desktop ? 11 : 9, vertical: desktop ? 6 : 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_kYellDk, _kYellow]),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [BoxShadow(color: _kYellDk.withValues(alpha: 0.50), blurRadius: 0, offset: const Offset(0, 2))],
            ),
            child: Text(desktop ? 'LIVE QUIZ ARENA' : '🏆 TURNAMEN',
                style: TextStyle(fontSize: desktop ? 10 : 9, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.8)),
          ),
          const Spacer(),
          _StatePill(
            label: quizOpen ? 'Menjawab' : 'Transisi',
            icon: quizOpen ? Icons.bolt_rounded : Icons.sync_rounded,
            color: quizOpen ? _kYellow : _kGreen,
          ),
        ]),
        SizedBox(height: desktop ? 14 : 8),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('Ronde', style: TextStyle(fontSize: desktop ? 12 : 11, fontWeight: FontWeight.w800, color: Colors.white.withValues(alpha: 0.45))),
          const SizedBox(width: 8),
          Text('$done', style: TextStyle(fontSize: desktop ? 36 : 18, fontWeight: FontWeight.w900, color: Colors.white, height: 0.9)),
          Text(' / $total', style: TextStyle(fontSize: desktop ? 18 : 13, fontWeight: FontWeight.w900, color: _kYellow.withValues(alpha: 0.82))),
          const Spacer(),
          Text('${(frac * 100).toInt()}%', style: TextStyle(fontSize: desktop ? 15 : 12, fontWeight: FontWeight.w900, color: _kYellow.withValues(alpha: 0.95))),
        ]),
        SizedBox(height: desktop ? 12 : 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Stack(children: [
            Container(height: desktop ? 9 : 5, color: Colors.white.withValues(alpha: 0.10)),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: frac),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => FractionallySizedBox(
                widthFactor: v,
                child: Container(
                  height: desktop ? 9 : 5,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_kYellDk, _kYellow]),
                    boxShadow: [BoxShadow(color: _kYellow.withValues(alpha: 0.50), blurRadius: 7)],
                  ),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _ActiveBubble extends StatelessWidget {
  final ChatMessage msg;
  final bool isMe, isGrouped, isLastInGroup;
  final Color avatarColor;
  final String initials;
  final VoidCallback? onAvatarTap;
  const _ActiveBubble({required this.msg, required this.isMe,
    required this.avatarColor, required this.initials,
    required this.isGrouped, required this.isLastInGroup,
    this.onAvatarTap});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          left: isMe ? 48 : 0, right: isMe ? 0 : 48, bottom: 4),
      child: Row(
        mainAxisAlignment:
        isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe && !isGrouped) ...[
            GestureDetector(onTap: onAvatarTap,
                child: Container(width: 30, height: 30,
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [avatarColor, _darken(avatarColor)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight),
                      shape: BoxShape.circle),
                  child: Center(child: Text(initials,
                      style: const TextStyle(fontSize: 11,
                          fontWeight: FontWeight.w900, color: Colors.white))),
                )),
            const SizedBox(width: 7),
          ] else if (!isMe) const SizedBox(width: 37),
          Flexible(child: Column(
            crossAxisAlignment: isMe
                ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (!isMe && !isGrouped) Padding(
                padding: const EdgeInsets.only(bottom: 3, left: 3),
                child: Text(msg.sender, style: TextStyle(fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: avatarColor.withValues(alpha: 0.90))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 13, vertical: 9),
                decoration: BoxDecoration(
                    color: isMe
                        ? _kYellow.withValues(alpha: 0.17)
                        : Colors.white.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(
                            isMe ? 18 : (isLastInGroup ? 5 : 18)),
                        bottomRight: Radius.circular(
                            isMe ? (isLastInGroup ? 5 : 18) : 18)),
                    border: Border.all(
                        color: isMe
                            ? _kYellow.withValues(alpha: 0.26)
                            : Colors.white.withValues(alpha: 0.09))),
                child: Text(msg.text, style: TextStyle(fontSize: 13.5,
                    height: 1.35,
                    color: Colors.white.withValues(alpha: 0.92))),
              ),
            ],
          )),
        ],
      ),
    );
  }
}

class _InputBar extends StatefulWidget {
  final TextEditingController controller;
  final bool quizOpen;
  final VoidCallback onSend;
  const _InputBar({required this.controller, required this.quizOpen,
    required this.onSend});
  @override State<_InputBar> createState() => _InputBarState();
}
class _InputBarState extends State<_InputBar> {
  late final FocusNode _f;
  bool _hasText = false, _focused = false;
  @override void initState() {
    super.initState();
    _f = FocusNode()
      ..addListener(() => setState(() => _focused = _f.hasFocus));
    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onTextChanged);
  }
  void _onTextChanged() {
    if (mounted) setState(() => _hasText = widget.controller.text.trim().isNotEmpty);
  }

  @override void dispose() { widget.controller.removeListener(_onTextChanged); _f.dispose(); super.dispose(); }
  void _send() {
    if (!_hasText || widget.quizOpen) return;
    HapticFeedback.lightImpact();
    widget.onSend();
  }
  @override
  Widget build(BuildContext context) {
    final canSend = _hasText && !widget.quizOpen;
    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFF12091E),
          border: Border(top: BorderSide(
              color: _focused
                  ? _kYellow.withValues(alpha: 0.28)
                  : Colors.white.withValues(alpha: 0.07)))),
      child: SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(maxHeight: 100),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: _focused ? 0.09 : 0.06),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: _focused
                        ? _kYellow.withValues(alpha: 0.42)
                        : Colors.white.withValues(alpha: 0.10),
                    width: _focused ? 1.8 : 1.2)),
            child: TextField(
                controller: widget.controller, focusNode: _f,
                textCapitalization: TextCapitalization.sentences,
                maxLines: null, enabled: !widget.quizOpen,
                style: const TextStyle(fontSize: 13.5,
                    color: Colors.white, height: 1.4),
                decoration: InputDecoration(
                    hintText: widget.quizOpen
                        ? '⏳ Kuis berlangsung...' : '💬 Tulis pesan...',
                    hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.30),
                        fontSize: 13.5),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10)),
                onSubmitted: (_) => _send()),
          )),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: canSend ? _send : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 44, height: 44,
              decoration: BoxDecoration(
                  gradient: canSend
                      ? const LinearGradient(colors: [_kYellDk, _kYellow])
                      : null,
                  color: canSend ? null : Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: canSend
                      ? [BoxShadow(color: _kYellDk.withValues(alpha: 0.55),
                      blurRadius: 0, offset: const Offset(0, 3))]
                      : null),
              child: Icon(
                  canSend ? Icons.send_rounded : Icons.send_outlined,
                  color: canSend
                      ? Colors.white : Colors.white.withValues(alpha: 0.22),
                  size: 19),
            ),
          ),
        ]),
      )),
    );
  }
}


class _TournamentBriefCard extends StatelessWidget {
  final String category, difficulty;
  final int total, readyCount, totalCount;
  final bool canStart, isHost;

  const _TournamentBriefCard({
    required this.category,
    required this.difficulty,
    required this.total,
    required this.readyCount,
    required this.totalCount,
    required this.canStart,
    required this.isHost,
  });

  @override
  Widget build(BuildContext context) {
    final catEmoji = category.isNotEmpty ? category.split(' ').first : '🌍';
    final catName = category.isNotEmpty ? category.split(' ').skip(1).join(' ') : 'Umum';
    final diff = switch (difficulty) {
      'sulit' => ('Sulit', '🔥', _kRed),
      'sedang' => ('Sedang', '⚡', _kYellow),
      _ => ('Mudah', '⭐', _kGreen),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _arenaCardDecoration(accent: canStart ? _kGreen : _kYellow, alpha: 0.065),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFFE7A1), _kYellow, _kYellDk]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: _kYellow.withValues(alpha: 0.24), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: const Center(child: Text('🏆', style: TextStyle(fontSize: 24))),
          ),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Arena berikutnya', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white38, letterSpacing: 0.8)),
            const SizedBox(height: 4),
            Text('$catEmoji $catName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.2)),
          ])),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: _BriefMetric(icon: diff.$2, label: 'Kesulitan', value: diff.$1, color: diff.$3)),
          const SizedBox(width: 10),
          Expanded(child: _BriefMetric(icon: '🎯', label: 'Jumlah', value: '$total soal', color: _kYellow)),
        ]),
        const SizedBox(height: 10),
        _BriefMetric(
          icon: canStart ? '🚀' : '⏳',
          label: isHost ? 'Status host' : 'Status lobby',
          value: canStart ? 'Siap dimulai' : '$readyCount/$totalCount peserta siap',
          color: canStart ? _kGreen : _kYellow,
        ),
      ]),
    );
  }
}

class _BriefMetric extends StatelessWidget {
  final String icon, label, value;
  final Color color;
  const _BriefMetric({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.105),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: color.withValues(alpha: 0.20)),
    ),
    child: Row(children: [
      Text(icon, style: const TextStyle(fontSize: 17)),
      const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.white.withValues(alpha: 0.36), letterSpacing: 0.65)),
        const SizedBox(height: 2),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: color)),
      ])),
    ]),
  );
}

class _ArenaParticipantsPanel extends StatelessWidget {
  final List<Map<String, dynamic>> players;
  final Map<String, int> scores;
  final String myName, myUserId;
  final Color Function(String) avatarColor;
  final String Function(String) initials;

  const _ArenaParticipantsPanel({
    required this.players,
    required this.scores,
    required this.myName,
    required this.myUserId,
    required this.avatarColor,
    required this.initials,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = [...players]..sort((a, b) {
      final an = a['player_name'] as String? ?? '';
      final bn = b['player_name'] as String? ?? '';
      return (scores[bn] ?? 0).compareTo(scores[an] ?? 0);
    });

    return Container(
      decoration: _arenaCardDecoration(accent: _kGreen, alpha: 0.055),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
          child: Row(children: [
            const Icon(Icons.military_tech_rounded, size: 18, color: _kYellow),
            const SizedBox(width: 8),
            const Expanded(child: Text('Live peserta', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white))),
            Text('${sorted.length}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Colors.white.withValues(alpha: 0.55))),
          ]),
        ),
        Container(height: 1, color: Colors.white.withValues(alpha: 0.06)),
        Expanded(
          child: sorted.isEmpty
              ? Center(child: Text('Belum ada peserta aktif', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.30))))
              : ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: sorted.length,
            itemBuilder: (_, i) {
              final p = sorted[i];
              final name = p['player_name'] as String? ?? '?';
              final uid = p['user_id']?.toString() ?? '';
              final isMe = myUserId.isNotEmpty ? uid == myUserId : name == myName;
              final score = scores[name] ?? 0;
              final col = avatarColor(name);
              return Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isMe ? _kYellow.withValues(alpha: 0.115) : Colors.white.withValues(alpha: 0.045),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isMe ? _kYellow.withValues(alpha: 0.30) : Colors.white.withValues(alpha: 0.075)),
                ),
                child: Row(children: [
                  Text('#${i + 1}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: i == 0 ? _kYellow : Colors.white.withValues(alpha: 0.35))),
                  const SizedBox(width: 9),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [col, _darken(col)]),
                      shape: BoxShape.circle,
                    ),
                    child: Center(child: Text(initials(name), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white))),
                  Text('$score', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: _kYellow)),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _ArenaChatHeader extends StatelessWidget {
  final int round, total;
  final bool quizOpen;
  const _ArenaChatHeader({required this.round, required this.total, required this.quizOpen});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.065)))),
    child: Row(children: [
      const Icon(Icons.chat_bubble_rounded, color: _kYellow, size: 17),
      const SizedBox(width: 8),
      const Expanded(child: Text('Obrolan Arena', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white))),
      _StatePill(label: quizOpen ? 'Kuis aktif' : 'Bebas chat', icon: quizOpen ? Icons.lock_clock_rounded : Icons.forum_rounded, color: quizOpen ? _kRed : _kGreen),
    ]),
  );
}

class _HeaderStatusDot extends StatelessWidget {
  final bool active;
  const _HeaderStatusDot({required this.active});
  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(
      color: active ? _kRed : _kGreen,
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: (active ? _kRed : _kGreen).withValues(alpha: 0.55), blurRadius: 10)],
    ),
  );
}

class _HeaderMetric extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _HeaderMetric({required this.label, required this.value, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.20)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 15, color: color),
      const SizedBox(width: 6),
      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.white.withValues(alpha: 0.35))),
        Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: color, height: 1.1)),
      ]),
    ]),
  );
}

class _RoundPill extends StatelessWidget {
  final int current, total;
  const _RoundPill({required this.current, required this.total});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [_kYellDk, _kYellow]),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [BoxShadow(color: _kYellDk.withValues(alpha: 0.48), blurRadius: 0, offset: const Offset(0, 3))],
    ),
    child: Text('Soal $current / $total', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white)),
  );
}

class _StatePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _StatePill({required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.28)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 5),
      Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: color)),
    ]),
  );
}

// ══════════════════════════════════════════════════════════════
// SHARED SMALL WIDGETS
// ══════════════════════════════════════════════════════════════

class _Btn extends StatelessWidget {
  final IconData? icon; final String? emoji;
  final Color? iconColor, accent;
  final VoidCallback onTap;
  const _Btn({this.icon, this.emoji, this.iconColor,
    this.accent, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final ac = accent ?? Colors.white.withValues(alpha: 0.10);
    return GestureDetector(onTap: onTap,
      child: Container(width: 38, height: 38,
        decoration: BoxDecoration(
            color: ac.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: ac.withValues(alpha: 0.25))),
        child: Center(child: emoji != null
            ? Text(emoji!, style: const TextStyle(fontSize: 18))
            : Icon(icon, size: 18,
            color: iconColor ?? Colors.white.withValues(alpha: 0.75))),
      ),
    );
  }
}

class _TimerChip extends StatelessWidget {
  final int seconds; final String diffKey;
  const _TimerChip({required this.seconds, required this.diffKey});
  @override
  Widget build(BuildContext context) {
    final urgent = switch (diffKey) {
      'sulit'  => seconds <= 15,
      'sedang' => seconds <= 10,
      _        => seconds <= 7,
    };
    final col = urgent ? _kRed : _kYellow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: col.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: col.withValues(alpha: 0.45))),
      child: Text('⏱ $seconds', style: TextStyle(fontSize: 13,
          fontWeight: FontWeight.w900, color: col)),
    );
  }
}

class _BotBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          _kYellDk.withValues(alpha: 0.15), _kYellow.withValues(alpha: 0.06)]),
        border: Border(bottom: BorderSide(
            color: _kYellow.withValues(alpha: 0.20)))),
    child: Row(children: [
      Container(width: 34, height: 34,
          decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_kYellDk, _kYellow]),
              borderRadius: BorderRadius.circular(10)),
          child: const Center(child: Text('✨',
              style: TextStyle(fontSize: 17)))),
      const SizedBox(width: 11),
      const Expanded(child: Text('AI sedang menyiapkan soal...',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
              color: Colors.white))),
      const Text('🧠', style: TextStyle(fontSize: 20)),
    ]),
  );
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
          color: Colors.white38, letterSpacing: 1));
}

// ── Fire background partikel ───────────────────────────────
class _FireBg extends StatefulWidget {
  @override State<_FireBg> createState() => _FireBgState();
}
class _FireBgState extends State<_FireBg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override void initState() {
    super.initState();
    _c = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
  }
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, __) => CustomPaint(
        painter: _FBP(_c.value), child: const SizedBox.expand()),
  );
}
class _FBP extends CustomPainter {
  final double t;
  static final _rng = math.Random(42);
  static final _pts = List.generate(24, (i) => _FP(_rng, i));
  const _FBP(this.t);
  @override void paint(Canvas canvas, Size size) {
    for (final p in _pts) {
      final py = (p.sy - t * p.sp + 1.0) % 1.0;
      final px = p.x + math.sin(t * p.wb * math.pi * 2 + p.ph) * 0.025;
      final alpha = py > 0.8 ? ((1 - py) / 0.2) * p.ma
          : py < 0.15 ? (py / 0.15) * p.ma : p.ma;
      canvas.drawCircle(Offset(px * size.width, py * size.height), p.r,
          Paint()
            ..color = p.c.withValues(alpha: alpha.clamp(0.0, 1.0))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
  }
  @override bool shouldRepaint(_FBP o) => o.t != t;
}
class _FP {
  final double x, sy, sp, wb, ph, r, ma; final Color c;
  _FP(math.Random rng, int i)
      : x  = rng.nextDouble(), sy = rng.nextDouble(),
        sp = 0.06 + rng.nextDouble() * 0.10,
        wb = 0.5  + rng.nextDouble() * 2.0,
        ph = rng.nextDouble() * math.pi * 2,
        r  = 2.0  + rng.nextDouble() * 5.0,
        ma = 0.03 + rng.nextDouble() * 0.07,
        c  = i % 3 == 0 ? const Color(0xFFFBBF24)
            : i % 3 == 1 ? const Color(0xFFDC2626)
            : const Color(0xFFF97316);
}