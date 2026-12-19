import '../../widgets/game_feature_widgets.dart' show PowerupBar;
import '../../widgets/message_actions.dart';
// lib/screens/tournament/tournament_screen.dart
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
import '../../theme/arcade.dart' show Sky;
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/widgets/quiz_round_panel.dart';
import 'package:guessinchat/widgets/responsive_pane_view.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/models/chat_message.dart';
import 'package:guessinchat/models/user_profile.dart';
import 'package:guessinchat/widgets/quiz_effects_overlay.dart';
import 'package:guessinchat/widgets/tournament_race_overlay.dart';
import 'package:guessinchat/widgets/tournament_start_overlay.dart';
import '../shared/quiz_controller.dart';
import '../../services/arena_rules.dart';
import '../shared/game_feature_service.dart';
import '../shared/tournament_controller.dart';
import '../shared/host_controls.dart';
import 'tournament_chat_widgets.dart' show QuizResultBubble;
import '../shared/room_panel.dart';
import '../shared/quiz_constants.dart';
import '../shared/player_profile_sheet.dart';

import 'package:guessinchat/widgets/game_art.dart';

// Alias supaya tipe baris Supabase lebih ringkas
typedef Rows = List<Map<String, dynamic>>;

// ─────────────────────────────────────────────────────────────
// TEMA WARNA ARENA TURNAMEN
// ─────────────────────────────────────────────────────────────
const _kBg = AppTheme.podiumBg;
const _kRed = AppTheme.error;
const _kRedDk = AppTheme.errorDark;
const _kYellow = AppTheme.quizGold;
const _kYellDk = AppTheme.quizGoldDeep;
const _kGreen = AppTheme.onlineLight;
const _kGreenDk = AppTheme.successMid;

Color _darken(Color c, [double a = 0.15]) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness - a).clamp(0.0, 1.0)).toColor();
}

bool _isWideArena(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 980;

double _arenaMaxWidth(BuildContext context) {
  final w = MediaQuery.sizeOf(context).width;
  if (w >= 1600) return math.min(w - 72, 1520);
  if (w >= 1180) return math.max(1080, w - 56);
  return w;
}

bool _useInlineQuizPanel(Size size) {
  return size.width >= 900 && size.height >= 520;
}

double _clampDouble(double value, double min, double max) =>
    math.max(min, math.min(max, value));

Color _surface(double alpha) => AppTheme.surface.withValues(alpha: alpha);

BoxDecoration _arenaCardDecoration({
  Color? accent,
  double alpha = 0.075,
  double borderAlpha = 0.12,
  double radius = 8,
}) {
  final ac = accent ?? _kYellow;
  return BoxDecoration(
    color: _surface(alpha),
    borderRadius: BorderRadius.circular(radius.clamp(4.0, 10.0)),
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
  final bool spectator;
  final String? hostId;

  const TournamentScreen({
    super.key,
    required this.userName,
    required this.roomCode,
    required this.roomName,
    this.userProfile,
    this.spectator = false,
    this.hostId,
    this.roomIcon = '🏆',
    this.roomColor = '#F59E0B',
  });

  @override
  State<TournamentScreen> createState() => _TCSState();
}

class _TCSState extends State<TournamentScreen>
    with
        TickerProviderStateMixin,
        QuizControllerMixin,
        TournamentMixin,
        HostControlsMixin {
  final _sb = Supabase.instance.client;

  // ── Controllers ──────────────────────────────────────────
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late String _userId;

  // ── Streams ───────────────────────────────────────────────
  late final Stream<Rows> _msgStream;
  late final Stream<Rows> _eventStream;

  // ── Presence (dikelola manual — polling + realtime) ───────
  Rows _presenceRows = [];
  Timer? _presenceTimer;
  RealtimeChannel? _presenceChannel;

  // ── Room state ────────────────────────────────────────────
  String _hostName = '';
  String _hostId = '';
  bool _tournamentMode = false;
  int _tournamentTotal = 5;
  int _tournamentCurr = 0;
  Map<String, int> _tScores = {};
  String _nextCat = '';
  String _nextDiff = 'mudah';
  int _nextTotal = 5;
  RealtimeChannel? _roomChannel;

  // ── Signal subscription (non-host) ──────────────────────────
  StreamSubscription<Rows>? _signalSub;

  // ── Status siap pemain ini ────────────────────────────────
  bool _isReady = false;

  // ── Leave room guard ─────────────────────────────────────
  bool _isLeavingRoom = false;

  // ── Race overlay ─────────────────────────────────────────
  List<RaceEntry> _prevRace = [];
  List<RaceEntry> _currRace = [];

  // ── Signal guards ─────────────────────────────────────────
  String? _startGuard, _raceGuard, _podiumGuard;

  // ── Overlays ──────────────────────────────────────────────
  bool _showStart = false;
  bool _nonHostBotLoad = false;

  // ── Player profiles cache ─────────────────────────────────
  final Map<String, Map<String, String>> _cache = {};

  // ══════════════════════════════════════════════════════════
  // QUIZ CONTROLLER MIXIN — required getters/setters
  // ══════════════════════════════════════════════════════════
  @override
  String get roomCode => widget.roomCode;
  @override
  String get userName => widget.userName;
  @override
  String get roomName => widget.roomName;
  @override
  String get currentUserId => _userId;
  @override
  bool get isTournamentMode => _tournamentMode;
  @override
  int get tournamentTotal => _tournamentTotal;
  @override
  int get tournamentCurrent => _tournamentCurr;

  @override
  set isTournamentMode(bool v) {
    setState(() => _tournamentMode = v);
    if (isHost) {
      _saveProgress({'tournament_mode': v, if (!v) 'tournament_current': 0});
    }
  }

  Future<void> _saveProgress(Map<String, dynamic> patch) async {
    try {
      await _sb
          .from('rooms')
          .update(patch)
          .eq('code', roomCode)
          .eq('host_id', _userId)
          .select('code')
          .single();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Progres turnamen belum tersimpan.'),
          action: SnackBarAction(
            label: 'Coba lagi',
            onPressed: () {
              if (mounted && isHost) {
                _saveProgress({
                  'tournament_mode': _tournamentMode,
                  'tournament_current': _tournamentMode ? _tournamentCurr : 0,
                });
              }
            },
          ),
        ),
      );
    }
  }

  @override
  set tournamentCurrent(int v) {
    setState(() => _tournamentCurr = v);
    if (isHost) {
      _saveProgress({'tournament_current': v});
    }
  }

  @override
  void onTournamentNextQuestion() {
    if (_showStart || !_tournamentMode) return;
    if (isHost) {
      nextTournamentQuestion();
    }
  }

  @override
  Future<void> onTournamentEnd() async {
    if (!isHost || !_tournamentMode) return;
    try {
      await endTournament();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Hasil turnamen belum terkonfirmasi.'),
          action: SnackBarAction(
            label: 'Coba lagi',
            onPressed: onTournamentEnd,
          ),
        ),
      );
    }
  }

  Map<String, dynamic>? _matchStart;

  Future<Rows> _readScores() => _sb
      .from('scores')
      .select('player_name,score,user_id')
      .eq('room_code', roomCode);

  @override
  Future<Rows> readStandings() async {
    if (_matchStart == null) {
      final event = await _sb
          .from('room_events')
          .select('payload')
          .eq('room_code', roomCode)
          .eq('event_type', 'tournament_start')
          .order('id', ascending: false)
          .limit(1)
          .maybeSingle();
      if (event?['payload'] is Map) {
        _matchStart ??= Map<String, dynamic>.from(event!['payload']);
      }
    }
    final rows = await _readScores();
    final standings = matchStandings(rows, _matchStart ?? {});
    if (mounted && _tournamentMode) {
      setState(() {
        _tScores = {
          for (final row in standings)
            row['player_name'] as String: row['score'] as int,
        };
      });
    }
    return standings;
  }

  Future<void> _syncStandings() async {
    if (!_tournamentMode || !presenceConfirmed) return;
    try {
      await readStandings();
    } catch (e) {
      debugPrint('Standings: $e');
    }
  }

  // ══════════════════════════════════════════════════════════
  // TOURNAMENT MIXIN — required
  // ══════════════════════════════════════════════════════════
  @override
  bool get isTournamentRoom => true;
  @override
  Map<String, int> get tournamentScores => _tScores;

  @override
  void onStartTournamentQuestion() {
    if (_showStart || !_tournamentMode || !isHost) return;
    generateAndQueueQuestions(count: _tournamentTotal, fromTournament: true);
  }

  @override
  Future<void> resetAllReadyStatus() async {
    setState(() => _isReady = false);
    try {
      await _sb.rpc(
        'reset_room_ready_status',
        params: {
          'p_room_code': widget.roomCode,
          'p_host_id': _userId.isNotEmpty ? _userId : null,
        },
      );
    } catch (e) {
      _snack('Status siap belum direset. Coba lagi.');
      await _refreshPresence();
    }
  }

  // ══════════════════════════════════════════════════════════
  // HOST CONTROLS MIXIN — required
  // ══════════════════════════════════════════════════════════
  @override
  bool get separatePresenceFeed => true;
  @override
  List<String> get onlinePlayers =>
      _presenceRows.map((r) => r['player_name'] as String? ?? '').toList();

  @override
  bool get showTournamentMenuOption => true;

  @override
  void onShowTournamentSetup() async {
    if (!isHost || !presenceConfirmed || _tournamentMode || _starting) return;
    if (!_canStart) {
      _snack('Minimal dua pemain dan semuanya harus siap.');
      return;
    }
    _canResume = false;
    _starting = true;
    late final Map<String, dynamic> start;
    bool activated = false;
    try {
      if (!await _refreshPresence()) {
        _snack('Daftar pemain gagal dimuat. Coba lagi.');
        return;
      }
      if (!mounted || !_canStart || _tournamentMode) return;
      final scores = await _readScores();
      if (!mounted || !_canStart || _tournamentMode) return;
      start = {
        'initial_scores': {
          for (final row in scores)
            if (row['user_id'] != null) row['user_id'] as String: row['score'],
        },
        'players': {
          for (final p in _activePlayers)
            if (p['user_id'] != null) p['user_id'] as String: p['player_name'],
        },
        'total': _nextTotal > 0 ? _nextTotal : 5,
        'category': _nextCat,
        'difficulty': _nextDiff,
        'difficulty_key': _nextDiff,
      };
      await _sb
          .from('rooms')
          .update({
            'tournament_mode': true,
            'tournament_total': _nextTotal > 0 ? _nextTotal : 5,
            'tournament_current': 0,
          })
          .eq('code', widget.roomCode)
          .eq('host_id', _userId)
          .eq('tournament_mode', false)
          .select('code')
          .single();
      activated = true;
      await _emitRoomEvent('tournament_start', start);
      _matchStart = start;
    } catch (_) {
      if (activated && mounted) isTournamentMode = false;
      _snack('Turnamen belum bisa dimulai. Coba lagi.');
      return;
    } finally {
      _starting = false;
    }
    if (!mounted) return;
    String catKey = _nextCat.isNotEmpty ? _nextCat : '🌍 Umum';
    String catLabel = catKey;
    for (final c in kCategories) {
      if (c.$1 == _nextCat) {
        catKey = c.$2;
        catLabel = c.$1;
        break;
      }
    }
    String diffLabel = _nextDiff;
    String diffKeyEx = _nextDiff;
    for (final d in kDifficulties) {
      if (d.$3 == _nextDiff) {
        diffLabel = d.$1;
        diffKeyEx = d.$3;
        break;
      }
    }
    final total = _nextTotal > 0 ? _nextTotal : 5;

    setState(() {
      _tournamentMode = true;
      _tournamentTotal = total;
      _tournamentCurr = 0;
      _tScores = {};
      currentStreak = 0;
      selectedCategory = catKey;
      selectedCategoryLabel = catLabel;
      selectedDifficulty = diffKeyEx;
      selectedDifficultyLabel = diffLabel;
      selectedDifficultyKey = diffKeyEx;
      _showStart = true;
    });
    resetForNewTournament();

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted && _tournamentMode) {
        resetAllReadyStatus();
      }
    });
  }

  @override
  void showSnack(String msg) => _snack(msg);
  @override
  Color avatarColorForSender(String n) => _avatarColor(n);
  @override
  String initialsFor(String n) => _initials(n);

  // ══════════════════════════════════════════════════════════
  // SCORE SNAPSHOT / RACE OVERLAY
  // ══════════════════════════════════════════════════════════
  @override
  Future<void> snapshotScoresBeforeRound() async {
    try {
      final list = await readStandings();
      if (!mounted) return;
      setState(() {
        previousScoreSnapshot = list;
        _prevRace = list
            .map(
              (r) => RaceEntry(
                name: r['player_name'] as String? ?? '',
                score: r['score'] as int? ?? 0,
                isMe: _userId.isNotEmpty
                    ? r['user_id'] == _userId
                    : (r['player_name'] as String? ?? '') == widget.userName,
              ),
            )
            .toList();
      });
    } catch (e) {
      debugPrint('snapshot: $e');
    }
  }

  @override
  void triggerRaceOverlay() {
    if (!_tournamentMode || showRaceOverlay) return;
    Future.delayed(const Duration(milliseconds: 450), () {
      if (mounted && _tournamentMode && !showRaceOverlay) _fetchAndShowRace();
    });
  }

  Future<void> _fetchAndShowRace() async {
    try {
      final list = await readStandings();
      if (!mounted || !_tournamentMode || showRaceOverlay) return;
      setState(() {
        _currRace = list
            .map(
              (r) => RaceEntry(
                name: r['player_name'] as String? ?? '',
                score: r['score'] as int? ?? 0,
                isMe: _userId.isNotEmpty
                    ? r['user_id'] == _userId
                    : (r['player_name'] as String? ?? '') == widget.userName,
              ),
            )
            .toList();
        if (_prevRace.isEmpty) _prevRace = List.from(_currRace);
        showRaceOverlay = true;
      });
    } catch (e) {
      debugPrint('fetchRace: $e');
    }
  }

  void _dismissRace() => setState(() {
    showRaceOverlay = false;
    _prevRace = List.from(_currRace);
  });

  // ══════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════
  @override
  bool get isHost => _hostId.isNotEmpty && _hostId == _userId;
  @override
  bool get spectator => widget.spectator;
  @override
  Future<void> onJoinedRoom() async {
    _listenSignals();
    await _loadRoomState();
    if (!mounted) return;
    if (_tournamentMode) {
      await _syncStandings();
      if (isHost && mounted && !_starting && !_showStart && !isBotProcessing) {
        await loadActiveQuiz();
        if (mounted && activeQuiz == null && _tournamentMode) {
          setState(() => _canResume = true);
        }
      }
    }
    if (!spectator) await _countGame();
  }

  @override
  Future<void> onRemovedFromRoom() => _leaveRoomAndGoHome();

  @override
  void showSnackFromController(String msg) => _snack(msg);
  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: EmojiText(msg), duration: const Duration(seconds: 2)),
    );
  }

  Color _avatarColor(String name) {
    const cols = [
      AppTheme.error,
      AppTheme.warningAmber,
      AppTheme.onlineLight,
      Color(0xFF3B82F6),
      Color(0xFF8B5CF6),
      Color(0xFFEC4899),
      Color(0xFF14B8A6),
      Color(0xFFF97316),
    ];
    final hex = _cache[name]?['color'];
    if (hex != null) {
      try {
        return Color(int.parse(hex.replaceFirst('#', '0xFF')));
      } catch (_) {}
    }
    return cols[name.codeUnits.fold(0, (a, b) => a + b) % cols.length];
  }

  String _initials(String name) {
    final p = name.trim().split(' ');
    if (p.length >= 2) return '${p[0][0]}${p[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  Rows get _activePlayers => _presenceRows.where(isParticipant).toList();

  int get _readyCount =>
      _activePlayers.where((r) => r['is_ready'] == true).length;
  int get _totalCount => _activePlayers.length;
  bool get _canStart => _totalCount >= 2 && _readyCount == _totalCount;

  // ══════════════════════════════════════════════════════════
  // LIFECYCLE
  // ══════════════════════════════════════════════════════════
  @override
  void initState() {
    super.initState();
    _userId = _sb.auth.currentUser?.id ?? '';

    _msgStream = _sb
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('room_code', widget.roomCode)
        .order('created_at', ascending: false)
        .limit(200)
        .map((rows) => rows.reversed.toList());

    _eventStream = _sb
        .from('room_events')
        .stream(primaryKey: ['id'])
        .eq('room_code', widget.roomCode)
        .order('created_at', ascending: false)
        .limit(60);

    _hostId = widget.hostId ?? '';
    initQuiz();
    _loadHostThenRoomState();
    _subscribeRoom();
    _loadProfiles();
    _startPresencePolling();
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

  Future<void> _leaveRoomAndGoHome() async {
    if (_isLeavingRoom) return;
    _isLeavingRoom = true;

    try {
      await leaveRoomPresence().timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('Keluar room: cleanup presence timeout/gagal: $e');
    }
    if (!mounted) return;

    // Return to the same lobby and preserve the active filters.
    final route = ModalRoute.of(context);
    if (route != null) {
      Navigator.of(
        context,
      ).popUntil((current) => current == route || current.isFirst);
    }
    if (mounted && route?.isFirst == false) Navigator.of(context).pop();
  }

  // ══════════════════════════════════════════════════════════
  // SIGNAL LISTENER (non-host)
  // ══════════════════════════════════════════════════════════
  bool _canResume = false;
  Future<void> _resume() async {
    if (!isHost || !_canResume || !_tournamentMode || isBotProcessing) return;
    setState(() => _canResume = false);
    await loadActiveQuiz();
    if (!mounted || activeQuiz != null || !_tournamentMode || _showStart) {
      return;
    }
    if (_tournamentCurr >= _tournamentTotal) {
      await onTournamentEnd();
    } else {
      await generateAndQueueQuestions(
        count: _tournamentTotal - _tournamentCurr,
        fromTournament: true,
      );
    }
  }

  static const _spectatorNote = SafeArea(
    top: false,
    child: Padding(
      padding: EdgeInsets.all(12),
      child: Text(
        'Mode penonton · Ikuti obrolan sambil menunggu ronde.',
        style: TextStyle(color: Colors.white),
      ),
    ),
  );
  bool _starting = false;
  final _signalJoined = DateTime.now().toUtc();
  final _seenSignals = <String>{};
  void _listenSignals() {
    _signalSub = _eventStream.listen(
      (rows) {
        if (!mounted) return;
        for (final row in rows.reversed) {
          final id = row['id'].toString();
          if (!_seenSignals.add(id)) continue;
          final at = DateTime.tryParse(row['created_at'] ?? '');
          if (at == null || at.isBefore(_signalJoined)) continue;
          final payload = row['payload'];
          final body = payload is String ? payload : jsonEncode(payload ?? {});
          switch (row['event_type']) {
            case 'tournament_start':
              _onStart('🏆START:$body', id);
            case 'tournament_race':
              _onRace('🏁RACE:$body', id);
            case 'tournament_podium':
              _onPodium('🏆PODIUM:$body', id);
            case 'rematch_requested':
              if (isHost && payload is Map) {
                _snack("${payload['player_name']} ingin tanding ulang.");
              }
            case 'rematch_started':
              _refreshPresence();
              _snack('Tanding ulang disiapkan. Pemain perlu siap lagi.');
          }
        }
      },
      onError: (_) =>
          _snack('Sinyal turnamen terputus. Masuk ulang jika diperlukan.'),
    );
  }

  // ══════════════════════════════════════════════════════════
  // PRESENCE POLLING (INDEPENDEN)
  // ══════════════════════════════════════════════════════════
  void _startPresencePolling() {
    _refreshPresence();
    _presenceTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _refreshPresence(),
    );

    _presenceChannel = _sb
        .channel('t_pres_${widget.roomCode}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'presence',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_code',
            value: widget.roomCode,
          ),
          callback: (_) => _refreshPresence(),
        )
        .subscribe();
  }

  Future<bool> _refreshPresence() async {
    try {
      final rows = await _sb.rpc(
        'get_online_players',
        params: {'p_room_code': widget.roomCode},
      );
      if (!mounted) return false;

      final list = Rows.from(rows as List);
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
      return true;
    } catch (e) {
      debugPrint('refreshPresence: $e');
      return false;
    }
  }

  // ══════════════════════════════════════════════════════════
  // READY TOGGLE
  // ══════════════════════════════════════════════════════════
  bool _savingReady = false;
  Future<void> _toggleReady() async {
    if (spectator || !presenceConfirmed || _savingReady || _tournamentMode) {
      return;
    }
    _savingReady = true;
    final nv = !_isReady;
    try {
      await _sb
          .from('presence')
          .update({'is_ready': nv})
          .eq('room_code', widget.roomCode)
          .eq('user_id', _userId)
          .select('is_ready')
          .single();
      if (!mounted) return;
      setState(() => _isReady = nv);
      await _refreshPresence();
    } catch (_) {
      _snack('Status siap gagal disimpan. Coba lagi.');
    } finally {
      _savingReady = false;
    }
  }

  Future<void> _rematch() async {
    if (spectator || !presenceConfirmed || _tournamentMode) return;
    if (isHost) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Siapkan tanding ulang?'),
          content: const Text(
            'Semua pemain perlu menekan Siap lagi. Skor ruang tetap tersimpan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Siapkan'),
            ),
          ],
        ),
      );
      if (!mounted || yes != true || _tournamentMode) return;
    }
    final ok = isHost
        ? await GameFeatureService.startRematch(
            roomCode: roomCode,
            hostId: _userId,
          )
        : await GameFeatureService.requestRematch(
            roomCode: roomCode,
            userId: _userId,
            playerName: widget.userName,
          );
    if (!ok) {
      _snack('Tanding ulang belum tersedia. Coba lagi.');
    } else if (!isHost) {
      _snack('Permintaan dikirim ke host.');
    }
  }

  // ══════════════════════════════════════════════════════════
  // ROOM STATE
  // ══════════════════════════════════════════════════════════
  Future<void> _loadHostThenRoomState() async {
    try {
      final d = await _sb
          .from('rooms')
          .select('host_name, host_id')
          .eq('code', widget.roomCode)
          .maybeSingle();
      if (!mounted || d == null) return;
      setState(() {
        _hostName = d['host_name'] as String? ?? '';
        _hostId = d['host_id'] as String? ?? '';
      });
    } catch (e) {
      debugPrint('loadHost: $e');
    }
    await _loadRoomState();
  }

  void _subscribeRoom() {
    _roomChannel = _sb
        .channel('t_room_${widget.roomCode}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'scores',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_code',
            value: roomCode,
          ),
          callback: (_) => _syncStandings(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'rooms',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'code',
            value: widget.roomCode,
          ),
          callback: (_) => _loadRoomState(),
        )
        .subscribe();
  }

  Future<void> _loadRoomState() async {
    try {
      final d = await _sb
          .from('rooms')
          .select(
            'tournament_mode, tournament_total, tournament_current, '
            'next_tournament_category, next_tournament_difficulty',
          )
          .eq('code', widget.roomCode)
          .maybeSingle();
      if (!mounted || d == null) return;

      final dbCat = d['next_tournament_category'] as String? ?? '';
      final dbDiff = d['next_tournament_difficulty'] as String? ?? '';
      final dbTotal = d['tournament_total'] as int? ?? 5;

      if (isHost && (dbCat.isEmpty || dbDiff.isEmpty)) {
        final defaultCat = dbCat.isNotEmpty ? dbCat : '🌍 Umum';
        final defaultDiff = dbDiff.isNotEmpty ? dbDiff : 'mudah';
        final defaultTotal = dbTotal > 0 ? dbTotal : 5;
        unawaited(
          _sb
              .from('rooms')
              .update({
                'next_tournament_category': defaultCat,
                'next_tournament_difficulty': defaultDiff,
                'tournament_total': defaultTotal,
              })
              .eq('code', widget.roomCode),
        );
        if (mounted) {
          setState(() {
            _tournamentMode = d['tournament_mode'] as bool? ?? false;
            _tournamentTotal = defaultTotal;
            _tournamentCurr = d['tournament_current'] as int? ?? 0;
            _nextCat = defaultCat;
            _nextDiff = defaultDiff;
            _nextTotal = defaultTotal;
          });
        }
        return;
      }

      final isActive = d['tournament_mode'] as bool? ?? false;
      if (!isActive && !_starting) _matchStart = null;
      final resolvedCat = dbCat.isNotEmpty ? dbCat : '🌍 Umum';
      final resolvedDiff = dbDiff.isNotEmpty ? dbDiff : 'mudah';
      final resolvedTotal = dbTotal > 0 ? dbTotal : 5;

      String catKey = resolvedCat;
      String catLabel = resolvedCat;
      for (final c in kCategories) {
        if (c.$1 == resolvedCat) {
          catKey = c.$2;
          catLabel = c.$1;
          break;
        }
      }
      String diffLabel = resolvedDiff;
      String diffKey = resolvedDiff;
      for (final d2 in kDifficulties) {
        if (d2.$3 == resolvedDiff) {
          diffLabel = d2.$1;
          diffKey = d2.$3;
          break;
        }
      }

      setState(() {
        _tournamentMode = isActive;
        _tournamentTotal = resolvedTotal;
        _tournamentCurr = d['tournament_current'] as int? ?? 0;
        _nextCat = resolvedCat;
        _nextDiff = resolvedDiff;
        _nextTotal = resolvedTotal;
        selectedCategory = catKey;
        selectedCategoryLabel = catLabel;
        selectedDifficulty = diffKey;
        selectedDifficultyLabel = diffLabel;
        selectedDifficultyKey = diffKey;
      });
    } catch (e) {
      debugPrint('loadRoomState: $e');
    }
  }

  Future<void> _updateNextInfo(String cat, String diff, int total) async {
    if (!isHost || _tournamentMode) return;
    try {
      await _sb
          .from('rooms')
          .update({
            'next_tournament_category': cat,
            'next_tournament_difficulty': diff,
            'tournament_total': total,
          })
          .eq('code', widget.roomCode)
          .select('code')
          .single();
      if (mounted) {
        setState(() {
          _nextCat = cat;
          _nextDiff = diff;
          _nextTotal = total;
        });
      }
    } catch (e) {
      debugPrint('[updateNextInfo] ERROR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Pengaturan gagal disimpan. Coba lagi.'),
            backgroundColor: _kRed,
            duration: const Duration(seconds: 3),
          ),
        );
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
      final pres = await _sb
          .from('presence')
          .select('player_name, user_id')
          .eq('room_code', widget.roomCode);
      final id2n = <String, String>{};
      for (final r in (pres as List)) {
        final uid = r['user_id'] as String?;
        final nm = r['player_name'] as String?;
        if (uid != null && nm != null) id2n[uid] = nm;
      }
      if (id2n.isEmpty) return;
      final profs = await _sb
          .from('profiles')
          .select('id, avatar_color, avatar_frame')
          .inFilter('id', id2n.keys.toList());
      final map = <String, Map<String, String>>{};
      for (final p in (profs as List)) {
        final uid = p['id'] as String?;
        if (uid == null) continue;
        final nm = id2n[uid];
        if (nm == null) continue;
        map[nm] = {
          'color': p['avatar_color'] as String? ?? '#F59E0B',
          'frame': p['avatar_frame'] as String? ?? 'none',
        };
      }
      if (mounted) setState(() => _cache.addAll(map));
    } catch (e) {
      debugPrint('loadProfiles: $e');
    }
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
        'sender': widget.userName,
        'sender_id': _userId,
        'text': text,
        'is_bot': false,
        if (_userId.isNotEmpty) 'user_id': _userId,
      });
      _scrollToBottom(force: true);
    } catch (e) {
      if (!mounted) return;
      if (_msgCtrl.text.isEmpty) _msgCtrl.text = text;
      _snack('Pesan gagal dikirim. Periksa koneksi dan coba lagi.');
    }
  }

  bool _initialScroll = true;
  void _scrollToBottom({bool force = false}) {
    Future.delayed(const Duration(milliseconds: 280), () {
      if (!_scrollCtrl.hasClients) return;
      final pos = _scrollCtrl.position;
      if (_initialScroll || force || pos.maxScrollExtent - pos.pixels <= 120) {
        _initialScroll = false;
        _scrollCtrl.animateTo(
          pos.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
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
    resetForNewTournament();
    _startGuard = id;
    try {
      final p = jsonDecode(text.substring('🏆START:'.length));
      _matchStart = Map<String, dynamic>.from(p);
      _tScores = {};
      currentStreak = 0;
      setState(() {
        _tournamentMode = true;
        _tournamentTotal = p['total'] as int? ?? 5;
        selectedCategoryLabel = p['category'] as String? ?? '';
        selectedDifficultyLabel = kDifficulties
            .firstWhere(
              (item) => item.$3 == p['difficulty_key'],
              orElse: () => kDifficulties.first,
            )
            .$1;
        selectedDifficultyKey = p['difficulty_key'] as String? ?? 'mudah';
        _showStart = true;
      });
    } catch (e) {
      debugPrint('_onStart: $e');
    }
  }

  void _onRace(String text, String id) {
    if (isHost || _raceGuard == id) return;
    _raceGuard = id;
    if (!_tournamentMode) {
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted && _tournamentMode) triggerRaceOverlay();
      });
      return;
    }
    triggerRaceOverlay();
  }

  void _onPodium(String text, String id) {
    if (isHost || _podiumGuard == id) return;
    _podiumGuard = id;
    try {
      final p = jsonDecode(text.substring('🏆PODIUM:'.length));
      final scores = Rows.from(p['scores'] as List? ?? []);
      final rounds = p['total_rounds'] as int? ?? _tournamentTotal;
      _startGuard = null;
      _raceGuard = null;
      setState(() {
        _tournamentMode = false;
        _tournamentCurr = 0;
      });
      showTournamentPodium(scores, rounds);
    } catch (e) {
      debugPrint('_onPodium: $e');
    }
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
          child: Stack(
            children: [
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
                          child: _activeArena(quizOpen),
                        )
                      : KeyedSubtree(
                          key: const ValueKey('waiting'),
                          child: _waitingRoom(),
                        ),
                ),
              ),

              if (_canResume &&
                  _tournamentMode &&
                  isHost &&
                  activeQuiz == null &&
                  !_showStart &&
                  !isBotProcessing)
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 84),
                      child: FilledButton.icon(
                        onPressed: _resume,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          _tournamentCurr >= _tournamentTotal
                              ? 'Tampilkan podium'
                              : 'Lanjutkan turnamen',
                        ),
                      ),
                    ),
                  ),
                ),
              // Quiz effects
              QuizEffectsOverlay(event: quizEffectEvent),

              // Race overlay
              if (showRaceOverlay && _tournamentMode)
                Positioned.fill(
                  child: TournamentRaceOverlay(
                    previousRanking: _prevRace,
                    currentRanking: _currRace.isEmpty ? _prevRace : _currRace,
                    roundNumber: _tournamentCurr,
                    totalRounds: _tournamentTotal,
                    myName: widget.userName,
                    onDismiss: _dismissRace,
                  ),
                ),

              // Start overlay
              if (_showStart)
                Positioned.fill(
                  child: TournamentStartOverlay(
                    totalQuestions: _tournamentTotal,
                    categoryLabel: selectedCategoryLabel,
                    difficultyLabel: selectedDifficultyLabel,
                    difficultyKey: selectedDifficultyKey,
                    onDismiss: () {
                      if (!mounted) return;
                      setState(() => _showStart = false);
                      if (isHost) onStartTournamentQuestion();
                    },
                  ),
                ),

              // Bot loading banner (mode aktif saja)
              if (_tournamentMode)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: AnimatedSlide(
                    offset: (isLoadingBot || _nonHostBotLoad)
                        ? Offset.zero
                        : const Offset(0, -1),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: (isLoadingBot || _nonHostBotLoad) ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: _BotBanner(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // APP BAR
  // ══════════════════════════════════════════════════════════
  PreferredSizeWidget _appBar() => PreferredSize(
    preferredSize: const Size.fromHeight(72),
    child: Builder(
      builder: (context) {
        final wide = _isWideArena(context);
        final maxW = _arenaMaxWidth(context);
        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                AppTheme.podiumBg,
                AppTheme.podiumBgMid,
                AppTheme.podiumBgAlt,
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            border: Border(
              bottom: BorderSide(
                color: (_tournamentMode ? _kYellow : _kRed).withValues(
                  alpha: 0.28,
                ),
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: (_tournamentMode ? _kYellow : _kRed).withValues(
                  alpha: 0.12,
                ),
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
                  child: Row(
                    children: [
                      if (isHost && !_tournamentMode)
                        Tooltip(
                          message: 'Pengaturan host',
                          child: _Btn(
                            icon: Icons.settings_rounded,
                            onTap: showHostMenu,
                          ),
                        ),
                      if (!spectator && !_tournamentMode)
                        Tooltip(
                          message: isHost
                              ? 'Siapkan tanding ulang'
                              : 'Minta tanding ulang',
                          child: _Btn(
                            icon: Icons.replay_rounded,
                            onTap: _rematch,
                          ),
                        ),
                      _Btn(
                        icon: Icons.logout_rounded,
                        onTap: _leaveRoomAndGoHome,
                      ),
                      SizedBox(width: wide ? 14 : 8),
                      if (MediaQuery.sizeOf(context).width >= 450)
                        Container(
                          width: wide ? 48 : 40,
                          height: wide ? 48 : 40,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFF1A8), _kYellow, _kYellDk],
                            ),
                            borderRadius: BorderRadius.circular(wide ? 16 : 12),
                            boxShadow: [
                              BoxShadow(
                                color: _kYellow.withValues(alpha: 0.26),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                              BoxShadow(
                                color: _kYellDk.withValues(alpha: 0.65),
                                blurRadius: 0,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: EmojiArt(
                              widget.roomIcon,
                              size: wide ? 24 : 20,
                            ),
                          ),
                        ),
                      SizedBox(width: wide ? 14 : 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    widget.roomName,
                                    style: TextStyle(
                                      fontSize: wide ? 18 : 15,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.surface,
                                      letterSpacing: -0.35,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: wide ? 8 : 6,
                                    vertical: wide ? 3 : 2,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [_kYellDk, _kYellow],
                                    ),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: EmojiText(
                                    wide ? 'QUIZ TOURNAMENT' : '🏆',
                                    style: TextStyle(
                                      fontSize: wide ? 9 : 7.5,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.surface,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                _HeaderStatusDot(active: _tournamentMode),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _tournamentMode
                                        ? 'Arena aktif · ronde $_tournamentCurr dari $_tournamentTotal'
                                        : 'Lobby turnamen · $_readyCount/$_totalCount siap',
                                    style: TextStyle(
                                      fontSize: wide ? 12 : 10,
                                      color: _tournamentMode
                                          ? _kYellow.withValues(alpha: 0.88)
                                          : AppTheme.surface.withValues(
                                              alpha: 0.52,
                                            ),
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (wide) ...[
                        _HeaderMetric(
                          label: 'Pemain',
                          value: '$_totalCount',
                          icon: Icons.groups_2_rounded,
                          color: _kGreen,
                        ),
                        const SizedBox(width: 10),
                        _HeaderMetric(
                          label: 'Siap',
                          value: '$_readyCount',
                          icon: Icons.task_alt_rounded,
                          color: _kYellow,
                        ),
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
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );

  // ══════════════════════════════════════════════════════════
  // WAITING ROOM
  // ══════════════════════════════════════════════════════════
  Widget _waitingRoom() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tallEnough = constraints.maxHeight >= 560;
        final wide = constraints.maxWidth >= 980 && tallEnough;
        final desktop = constraints.maxWidth >= 1180 && tallEnough;
        final maxW = _arenaMaxWidth(context);
        final keyboardOpen = View.of(context).viewInsets.bottom > 0;
        if (constraints.maxWidth < 760 || !tallEnough || keyboardOpen) {
          return Sky(
            child: SafeArea(
              top: false,
              bottom: false,
              child: Column(
                children: [
                  if (!keyboardOpen && constraints.maxHeight >= 420)
                    _WaitingTopBar(
                      category: _nextCat,
                      difficulty: _nextDiff,
                      total: _nextTotal,
                      readyCount: _readyCount,
                      totalCount: _totalCount,
                      isHost: isHost,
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
                        players: _activePlayers,
                        myName: widget.userName,
                        myUserId: _userId,
                        readyCount: _readyCount,
                        totalCount: _totalCount,
                        avatarColor: _avatarColor,
                        initials: _initials,
                      ),
                      secondary: _WaitingChatPanel(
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
                  if (!keyboardOpen)
                    spectator
                        ? _spectatorNote
                        : _ActionBar(
                            isHost: isHost,
                            isReady: _isReady,
                            canStart: _canStart,
                            readyCount: _readyCount,
                            totalCount: _totalCount,
                            onReady: _toggleReady,
                            onStart: _canStart ? onShowTournamentSetup : null,
                          ),
                ],
              ),
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(AssetResolver.resolve(GameAssets.bg2)),
              fit: BoxFit.cover,
              opacity: 0.22,
            ),
            gradient: const LinearGradient(
              colors: [
                AppTheme.podiumBg,
                AppTheme.podiumBgMid,
                AppTheme.podiumBgAlt,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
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
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: desktop ? 230 : 170,
                child: MediaQuery.disableAnimationsOf(context)
                    ? const SizedBox.shrink()
                    : IgnorePointer(child: _FireBg()),
              ),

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
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: desktop ? 330 : 300,
                                child: ListView(
                                  children: [
                                    _WaitingTopBar(
                                      category: _nextCat,
                                      difficulty: _nextDiff,
                                      total: _nextTotal,
                                      readyCount: _readyCount,
                                      totalCount: _totalCount,
                                      isHost: isHost,
                                      onEditTap: isHost
                                          ? _showEditInfoSheet
                                          : null,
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
                                    const SizedBox(height: 14),
                                    spectator
                                        ? _spectatorNote
                                        : _ActionBar(
                                            isHost: isHost,
                                            isReady: _isReady,
                                            canStart: _canStart,
                                            readyCount: _readyCount,
                                            totalCount: _totalCount,
                                            onReady: _toggleReady,
                                            onStart: _canStart
                                                ? onShowTournamentSetup
                                                : null,
                                            vertical: true,
                                          ),
                                  ],
                                ),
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
                                  borderRadius: BorderRadius.circular(8),
                                  child: DecoratedBox(
                                    decoration: _arenaCardDecoration(
                                      accent: _kYellow,
                                    ),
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
                            ],
                          )
                        : Column(
                            children: [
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
                                child: Row(
                                  children: [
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
                                          decoration: _arenaCardDecoration(
                                            accent: _kYellow,
                                            alpha: 0.06,
                                          ),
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
                                  ],
                                ),
                              ),
                              spectator
                                  ? _spectatorNote
                                  : _ActionBar(
                                      isHost: isHost,
                                      isReady: _isReady,
                                      canStart: _canStart,
                                      readyCount: _readyCount,
                                      totalCount: _totalCount,
                                      onReady: _toggleReady,
                                      onStart: _canStart
                                          ? onShowTournamentSetup
                                          : null,
                                    ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════
  // ACTIVE ARENA
  // ══════════════════════════════════════════════════════════
  Widget _activeArena(bool quizOpen) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final maxW = _arenaMaxWidth(context);

        final canInlineQuiz =
            activeQuiz != null && _useInlineQuizPanel(Size(w, h));
        final threePane = canInlineQuiz && w >= 1260 && h >= 560;
        final twoPane = w >= 900 && h >= 480 && !threePane;

        final sideW = _clampDouble(w * 0.22, 238, w >= 1500 ? 320 : 286);
        final quizW = _clampDouble(w * 0.36, 406, 540);
        final gap = w >= 1280 ? 14.0 : 10.0;

        final chat = ClipRRect(
          borderRadius: BorderRadius.circular(w >= 900 ? 24 : 0),
          child: DecoratedBox(
            decoration: w >= 900
                ? _arenaCardDecoration(
                    accent: _kYellow,
                    alpha: 0.052,
                    radius: 24,
                  )
                : const BoxDecoration(),
            child: Column(
              children: [
                if (w >= 900)
                  _ArenaChatHeader(
                    round: _tournamentCurr,
                    total: _tournamentTotal,
                    quizOpen: quizOpen,
                  ),
                Expanded(child: _activeChat()),
                if (!quizOpen || spectator)
                  _InputBar(
                    controller: _msgCtrl,
                    quizOpen: false,
                    onSend: _sendMessage,
                  ),
              ],
            ),
          ),
        );

        Widget content;
        if (threePane) {
          content = Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: sideW,
                child: Column(
                  children: [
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
                  ],
                ),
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
            ],
          );
        } else if (twoPane && activeQuiz != null) {
          content = Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 4, child: chat),
              SizedBox(width: gap),
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    _ProgressBanner(
                      current: _tournamentCurr,
                      total: _tournamentTotal,
                      quizOpen: quizOpen,
                      desktop: true,
                    ),
                    SizedBox(height: gap),
                    Expanded(
                      child: SlideTransition(
                        position: panelSlide,
                        child: _quizPanel(docked: true),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        } else if (twoPane) {
          content = Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: _clampDouble(w * 0.26, 230, 300),
                child: Column(
                  children: [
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
                  ],
                ),
              ),
              SizedBox(width: gap),
              Expanded(child: chat),
            ],
          );
        } else {
          content = SafeArea(
            top: false,
            bottom: false,
            child: Column(
              children: [
                if (h >= 460 && MediaQuery.viewInsetsOf(context).bottom == 0)
                  _ProgressBanner(
                    current: _tournamentCurr,
                    total: _tournamentTotal,
                    quizOpen: quizOpen,
                  ),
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
                if (!quizOpen || spectator)
                  _InputBar(
                    controller: _msgCtrl,
                    quizOpen: false,
                    onSend: _sendMessage,
                  ),
              ],
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(AssetResolver.resolve(GameAssets.bg2)),
              fit: BoxFit.cover,
              opacity: 0.22,
            ),
            gradient: const LinearGradient(
              colors: [
                AppTheme.podiumBg,
                AppTheme.podiumBgMid,
                AppTheme.podiumBgAlt,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.88, -0.90),
                      radius: 1.10,
                      colors: [
                        _kYellow.withValues(alpha: 0.11),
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
                      center: const Alignment(0.95, 0.95),
                      radius: 1.0,
                      colors: [
                        _kRed.withValues(alpha: 0.10),
                        Colors.transparent,
                      ],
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
            ],
          ),
        );
      },
    );
  }

  Widget _activeChat() {
    return StreamBuilder<Rows>(
      stream: _msgStream,
      builder: (_, snap) {
        if (snap.hasError) {
          return const Center(
            child: Text('Obrolan terputus. Periksa koneksi lalu masuk lagi.'),
          );
        }
        final raw = snap.data ?? [];
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

        if (raw.isNotEmpty && !isHost) {
          final last = raw.last;
          final looksLoading =
              last['is_bot'] == true &&
              (last['text'] as String? ?? '').toLowerCase().contains(
                'menyiapkan soal',
              ) &&
              activeQuiz == null;
          if (looksLoading != _nonHostBotLoad) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _nonHostBotLoad = looksLoading);
            });
          }
        }

        final msgs = raw.map(ChatMessage.fromJson).toList();
        if (msgs.isEmpty) {
          return Center(
            child: Text(
              'Arena siap! Turnamen dimulai sebentar lagi.',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.surface.withValues(alpha: 0.40),
              ),
            ),
          );
        }

        return ListView.builder(
          controller: _scrollCtrl,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          itemCount: msgs.length,
          itemBuilder: (_, i) {
            final msg = msgs[i];
            if (msg.isBot) {
              if (msg.senderId == 'bot_commentator') {
                return CommentatorLine(msg.text);
              }
              return msg.text.startsWith('📊RESULT:')
                  ? QuizResultBubble(rawText: msg.text)
                  : const SizedBox.shrink();
            }
            final isMe = _userId.isNotEmpty
                ? msg.isMe(_userId)
                : msg.sender == widget.userName;
            final prev = i > 0 ? msgs[i - 1] : null;
            final next = i < msgs.length - 1 ? msgs[i + 1] : null;
            final sameP =
                prev != null &&
                !prev.isBot &&
                prev.sender == msg.sender &&
                msg.createdAt.difference(prev.createdAt).inMinutes < 3;
            final sameN =
                next != null &&
                !next.isBot &&
                next.sender == msg.sender &&
                next.createdAt.difference(msg.createdAt).inMinutes < 3;
            return MessageActions(
              message: msg,
              playerName: widget.userName,
              isMe: isMe,
              dark: true,
              child: _ActiveBubble(
                msg: msg,
                isMe: isMe,
                avatarColor: _avatarColor(msg.sender),
                initials: _initials(msg.sender),
                isGrouped: sameP,
                isLastInGroup: !sameN,
                onAvatarTap: () => showPlayerProfile(
                  context: context,
                  playerName: msg.sender,
                  senderId: msg.senderId,
                  fallbackColor: _avatarColor(msg.sender),
                  fallbackInitials: _initials(msg.sender),
                ),
              ),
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
    final difficulty = (quiz['difficulty'] as String? ?? selectedDifficultyKey)
        .toLowerCase();
    final label = switch (difficulty) {
      'sulit' => 'Sulit',
      'sedang' => 'Sedang',
      _ => 'Mudah',
    };
    return QuizRoundPanel(
      spectator: spectator,
      blocked: !canPlay,
      submitting: submitting,
      hiddenKeys: hiddenKeys,
      tools: inventory.isEmpty
          ? null
          : PowerupBar(
              amounts: inventory,
              active: usedItems,
              onUse: canPlay ? activateItem : null,
            ),
      roundId: quiz['id'] ?? 'quiz',
      question: quiz['question'] as String? ?? '',
      options: quizOptionTexts(quiz['options']),
      correctKey: quiz['correct_key'] as String? ?? '',
      selectedKey: myChosenKey,
      hasAnswered: hasAnswered,
      closed: quiz['status'] == 'closed',
      secondsLeft: secondsLeft,
      durationSeconds: roundSeconds,
      onAnswer: submitAnswer,
      dark: true,
      accent: _kYellow,
      heading: 'Ronde $_tournamentCurr / $_tournamentTotal',
      details: '$selectedCategoryLabel · $label',
      answers: quizAnswers,
    );
  }

  // ── Edit info sheet ───────────────────────────────────────
  void _showEditInfoSheet() {
    String sc = _nextCat.isNotEmpty ? _nextCat : '🌍 Umum';
    String sd = _nextDiff.isNotEmpty ? _nextDiff : 'mudah';
    int st = _nextTotal > 0 ? _nextTotal : 5;
    const cats = [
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
    const diffs = [
      ('mudah', '⭐', 'Mudah', _kGreen),
      ('sedang', '⚡', 'Sedang', _kYellow),
      ('sulit', '🔥', 'Sulit', _kRed),
    ];
    const totals = [3, 5, 7, 10];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setM) => Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.80,
          ),
          decoration: const BoxDecoration(
            color: AppTheme.podiumBgMid,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0x3DF3EEDF),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    EmojiText('🏆', style: TextStyle(fontSize: 20)),
                    SizedBox(width: 8),
                    Text(
                      'Info Turnamen Berikutnya',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.surface,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  children: [
                    const _Label('JUMLAH SOAL'),
                    const SizedBox(height: 8),
                    Row(
                      children: totals
                          .map(
                            (n) => Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: GestureDetector(
                                  onTap: () => setM(() => st = n),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 130),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: st == n
                                          ? _kYellow.withValues(alpha: 0.15)
                                          : const Color(0x1AF3EEDF),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: st == n
                                            ? _kYellow.withValues(alpha: 0.65)
                                            : Colors.transparent,
                                        width: 2,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          '$n',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            color: st == n
                                                ? _kYellow
                                                : const Color(0x8AF3EEDF),
                                          ),
                                        ),
                                        Text(
                                          'soal',
                                          style: TextStyle(
                                            fontSize: 9,
                                            color: st == n
                                                ? _kYellow.withValues(
                                                    alpha: 0.70,
                                                  )
                                                : const Color(0x61F3EEDF),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    const _Label('KESULITAN'),
                    const SizedBox(height: 8),
                    Row(
                      children: diffs
                          .map(
                            (d) => Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: GestureDetector(
                                  onTap: () => setM(() => sd = d.$1),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 140),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: sd == d.$1
                                          ? d.$4.withValues(alpha: 0.18)
                                          : const Color(0x1AF3EEDF),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: sd == d.$1
                                            ? d.$4
                                            : Colors.transparent,
                                        width: 2,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        DifficultyArt(d.$1, width: 48),
                                        const SizedBox(height: 4),
                                        Text(
                                          d.$3,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: sd == d.$1
                                                ? d.$4
                                                : const Color(0x8AF3EEDF),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    const _Label('KATEGORI'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: cats.map((cat) {
                        final sel = cat == sc;
                        return GestureDetector(
                          onTap: () => setM(() => sc = cat),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 130),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: sel
                                  ? _kYellow.withValues(alpha: 0.15)
                                  : const Color(0x1AF3EEDF),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: sel
                                    ? _kYellow.withValues(alpha: 0.55)
                                    : Colors.transparent,
                              ),
                            ),
                            child: EmojiText(
                              cat,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: sel
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: sel ? _kYellow : const Color(0xB3F3EEDF),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () async {
                        Navigator.pop(ctx);
                        await _updateNextInfo(sc, sd, st);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_kYellDk, _kYellow],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: _kYellDk.withValues(alpha: 0.6),
                              blurRadius: 0,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: EmojiText(
                            '✅ Simpan',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.surface,
                            ),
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
    );
  }
}

// ══════════════════════════════════════════════════════════════
// WAITING ROOM WIDGETS — Split Panel v2
// ══════════════════════════════════════════════════════════════

class _WaitingTopBar extends StatelessWidget {
  final String category, difficulty;
  final int total, readyCount, totalCount;
  final bool isHost;
  final VoidCallback? onEditTap;

  const _WaitingTopBar({
    required this.category,
    required this.difficulty,
    required this.total,
    required this.readyCount,
    required this.totalCount,
    required this.isHost,
    this.onEditTap,
  });

  @override
  Widget build(BuildContext context) {
    final allReady = totalCount >= 2 && readyCount == totalCount;
    final frac = totalCount > 0
        ? (readyCount / totalCount).clamp(0.0, 1.0)
        : 0.0;
    final (String em, Color col) = switch (difficulty) {
      'sulit' => ('🔥', _kRed),
      'sedang' => ('⚡', _kYellow),
      _ => ('⭐', _kGreen),
    };
    final catEmoji = category.isNotEmpty ? category.split(' ').first : '❓';
    final catName = category.isNotEmpty
        ? category.split(' ').skip(1).join(' ')
        : 'Belum ditentukan';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      decoration: BoxDecoration(
        color: AppTheme.surface.withValues(alpha: 0.04),
        border: Border(
          bottom: BorderSide(color: AppTheme.surface.withValues(alpha: 0.07)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFDE68A), _kYellow, _kYellDk],
                  ),
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: [
                    BoxShadow(
                      color: _kYellow.withValues(alpha: 0.35),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: EmojiText('🏆', style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(width: 9),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EmojiText(
                      '$catEmoji  $catName',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.surface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: [
                        _SmallBadge(
                          label: '$em  ${_diffLabel(difficulty)}',
                          color: col,
                        ),
                        _SmallBadge(
                          label: '$total soal',
                          color: AppTheme.surface.withValues(alpha: 0.45),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (isHost && onEditTap != null)
                GestureDetector(
                  onTap: onEditTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: AppTheme.surface.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(
                          Icons.tune_rounded,
                          size: 12,
                          color: AppTheme.surface.withValues(alpha: 0.60),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Atur',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.surface.withValues(alpha: 0.60),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Stack(
                    children: [
                      Container(
                        height: 4,
                        color: AppTheme.surface.withValues(alpha: 0.08),
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: frac),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, _) => FractionallySizedBox(
                          widthFactor: v,
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: allReady
                                    ? [_kGreenDk, _kGreen]
                                    : [_kYellDk, _kYellow],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (allReady ? _kGreen : _kYellow)
                                      .withValues(alpha: 0.55),
                                  blurRadius: 5,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: EmojiText(
                  key: ValueKey('$readyCount/$totalCount'),
                  totalCount == 0
                      ? '⏳ Menunggu...'
                      : allReady
                      ? '✅ Semua siap!'
                      : '$readyCount/$totalCount siap',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: allReady
                        ? _kGreen
                        : AppTheme.surface.withValues(alpha: 0.55),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  static String _diffLabel(String d) => switch (d) {
    'sulit' => 'Sulit',
    'sedang' => 'Sedang',
    _ => 'Mudah',
  };
}

class _SmallBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _SmallBadge({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color.withValues(alpha: 0.30)),
    ),
    child: EmojiText(
      label,
      style: TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
  );
}

class _PlayersPanel extends StatelessWidget {
  final Rows players;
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
      decoration: _arenaCardDecoration(
        accent: allReady ? _kGreen : _kYellow,
        alpha: 0.06,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: _kYellow.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _kYellow.withValues(alpha: 0.23)),
                  ),
                  child: const AppIcon(
                    Icons.groups_2_rounded,
                    size: 18,
                    color: _kYellow,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Peserta Arena',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.surface,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Tekan Saya siap untuk ikut',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0x61F3EEDF),
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: allReady
                        ? _kGreen.withValues(alpha: 0.16)
                        : AppTheme.surface.withValues(alpha: 0.075),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: allReady
                          ? _kGreen.withValues(alpha: 0.40)
                          : AppTheme.surface.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Text(
                    '$readyCount/$totalCount',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: allReady
                          ? _kGreen
                          : AppTheme.surface.withValues(alpha: 0.62),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: AppTheme.surface.withValues(alpha: 0.06)),
          Expanded(
            child: players.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FoxArt(FoxPose.thinking, size: 64),
                        SizedBox(height: 8),
                        TextBanner(
                          TextBanners.kosong,
                          width: 140,
                          label: 'Menunggu pemain...',
                        ),
                      ],
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, c) {
                      final useGrid = gridMode && c.maxWidth >= 360;
                      if (useGrid) {
                        return GridView.builder(
                          padding: const EdgeInsets.all(12),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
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
                    },
                  ),
          ),
        ],
      ),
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
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - v)),
          child: child,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: compact ? 8 : 0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 9 : 10,
          ),
          decoration: BoxDecoration(
            gradient: ready
                ? LinearGradient(
                    colors: [
                      _kGreen.withValues(alpha: 0.15),
                      _kGreenDk.withValues(alpha: 0.08),
                    ],
                  )
                : LinearGradient(
                    colors: [
                      AppTheme.surface.withValues(alpha: 0.055),
                      AppTheme.surface.withValues(alpha: 0.03),
                    ],
                  ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: ready
                  ? _kGreen.withValues(alpha: 0.32)
                  : AppTheme.surface.withValues(alpha: 0.085),
            ),
          ),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: compact ? 34 : 38,
                    height: compact ? 34 : 38,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [col, _darken(col)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: col.withValues(alpha: 0.24),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        initials(name),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.surface,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: ready
                            ? _kGreen
                            : AppTheme.surface.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.podiumBg,
                          width: 1.6,
                        ),
                      ),
                      child: AppIcon(
                        ready ? Icons.check_rounded : Icons.more_horiz_rounded,
                        size: 8,
                        color: AppTheme.surface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            style: TextStyle(
                              fontSize: compact ? 12 : 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.surface.withValues(alpha: 0.92),
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        if (isMe) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: _kYellow.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(17),
                              border: Border.all(
                                color: _kYellow.withValues(alpha: 0.26),
                              ),
                            ),
                            child: const Text(
                              'Kamu',
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w900,
                                color: _kYellow,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ready ? 'Siap bertanding' : 'Belum siap',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: ready
                            ? _kGreen.withValues(alpha: 0.90)
                            : AppTheme.surface.withValues(alpha: 0.34),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WaitingChatPanel extends StatefulWidget {
  final Stream<Rows> msgStream;
  final String userId, userName;
  final TextEditingController msgCtrl;
  final VoidCallback onSend;
  final Color Function(String) avatarColor;
  final String Function(String) initials;

  const _WaitingChatPanel({
    required this.msgStream,
    required this.userId,
    required this.userName,
    required this.msgCtrl,
    required this.onSend,
    required this.avatarColor,
    required this.initials,
  });

  @override
  State<_WaitingChatPanel> createState() => _WaitingChatPanelState();
}

class _WaitingChatPanelState extends State<_WaitingChatPanel> {
  final _scroll = ScrollController();

  bool _firstScroll = true;
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients &&
          (_firstScroll || _scroll.position.extentAfter < 120)) {
        _firstScroll = false;
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          decoration: BoxDecoration(
            color: AppTheme.surface.withValues(alpha: 0.03),
            border: Border(
              bottom: BorderSide(
                color: AppTheme.surface.withValues(alpha: 0.06),
              ),
            ),
          ),
          child: Row(
            children: [
              const EmojiText('💬', style: TextStyle(fontSize: 12)),
              const SizedBox(width: 5),
              const Text(
                'Obrolan',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.surface,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  'sambil menunggu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    color: AppTheme.surface.withValues(alpha: 0.30),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: StreamBuilder<Rows>(
            stream: widget.msgStream,
            builder: (_, snap) {
              if (snap.hasError) {
                return const Center(
                  child: Text(
                    'Obrolan terputus. Periksa koneksi lalu masuk lagi.',
                  ),
                );
              }
              final raw = (snap.data ?? <Map<String, dynamic>>[])
                  .where(
                    (m) =>
                        m['is_bot'] != true ||
                        m['sender_id'] == 'bot_commentator' ||
                        (m['text'] as String? ?? '').startsWith('📊RESULT:'),
                  )
                  .toList();

              if (raw.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextBanner(
                        TextBanners.yukJawab,
                        width: 150,
                        label: 'Yuk mulai jawab soal',
                      ),
                    ],
                  ),
                );
              }

              final msgs = raw.map(ChatMessage.fromJson).toList();
              _scrollToBottom();

              return ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                itemCount: msgs.length,
                itemBuilder: (_, i) {
                  final msg = msgs[i];
                  if (msg.isBot) {
                    return msg.senderId == 'bot_commentator'
                        ? CommentatorLine(msg.text)
                        : QuizResultBubble(rawText: msg.text);
                  }
                  final isMe = widget.userId.isNotEmpty
                      ? msg.isMe(widget.userId)
                      : msg.sender == widget.userName;
                  return MessageActions(
                    message: msg,
                    playerName: widget.userName,
                    isMe: isMe,
                    dark: true,
                    child: _WaitingBubble(
                      msg: msg,
                      isMe: isMe,
                      avatarColor: widget.avatarColor(msg.sender),
                      initials: widget.initials(msg.sender),
                    ),
                  );
                },
              );
            },
          ),
        ),

        _ChatInputBar(controller: widget.msgCtrl, onSend: widget.onSend),
      ],
    );
  }
}

class _ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  const _ChatInputBar({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        8,
        8,
        8,
        8 + MediaQuery.of(context).padding.bottom * 0.5,
      ),
      decoration: BoxDecoration(
        color: AppTheme.podiumBgMid,
        border: Border(
          top: BorderSide(color: AppTheme.surface.withValues(alpha: 0.09)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              decoration: BoxDecoration(
                color: AppTheme.surface.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _kYellow.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              child: TextField(
                controller: controller,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppTheme.surface,
                  height: 1.4,
                ),
                maxLines: 3,
                minLines: 1,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText: 'Tulis pesan…',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: AppTheme.surface.withValues(alpha: 0.38),
                  ),
                  isDense: false,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 7),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              onSend();
            },
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_kYellDk, _kYellow],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(13),
                boxShadow: [
                  BoxShadow(
                    color: _kYellDk.withValues(alpha: 0.45),
                    blurRadius: 0,
                    offset: const Offset(0, 2.5),
                  ),
                ],
              ),
              child: const AppIcon(
                Icons.send_rounded,
                size: 18,
                color: AppTheme.surface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
        ? 'Ajak satu teman lagi untuk memulai.'
        : 'Siap $readyCount dari $totalCount • Tunggu pemain lain.';

    final readyButton = _PillBtn(
      label: isReady ? 'Batalkan siap' : 'Saya siap',
      colors: isReady
          ? [AppTheme.onlineLight, AppTheme.successLight]
          : [AppTheme.quizGold, const Color(0xffffe89c)],
      textColor: AppTheme.textPrimary,
      glowColor: isReady ? _kGreen : _kYellow,
      onTap: onReady,
    );

    final startButton = _PillBtn(
      label: canStart ? 'Mulai turnamen' : 'Menunggu pemain',
      colors: canStart
          ? [_kRedDk, _kRed]
          : [AppTheme.podiumBgMid, AppTheme.podiumBgAlt],
      textColor: canStart
          ? AppTheme.surface
          : AppTheme.surface.withValues(alpha: 0.72),
      glowColor: canStart ? _kRed : null,
      onTap: canStart ? onStart : null,
    );

    return Container(
      padding: EdgeInsets.fromLTRB(
        vertical ? 0 : 14,
        vertical ? 0 : 12,
        vertical ? 0 : 14,
        vertical ? 0 : MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: vertical
          ? null
          : BoxDecoration(
              color: AppTheme.podiumBg.withValues(alpha: 0.96),
              border: Border(
                top: BorderSide(
                  color: AppTheme.surface.withValues(alpha: 0.07),
                ),
              ),
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (totalCount > 0 && MediaQuery.sizeOf(context).height >= 540)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TweenAnimationBuilder<double>(
                duration: Duration(
                  milliseconds: MediaQuery.disableAnimationsOf(context)
                      ? 0
                      : 380,
                ),
                curve: Curves.easeOutCubic,
                tween: Tween(
                  begin: 0,
                  end: (readyCount / totalCount).clamp(0.0, 1.0),
                ),
                builder: (_, progress, _) => LinearProgressIndicator(
                  value: progress,
                  semanticsLabel: 'Pemain siap',
                  semanticsValue: '$readyCount dari $totalCount',
                  backgroundColor: Colors.white12,
                  color: AppTheme.onlineLight,
                  borderRadius: BorderRadius.circular(6),
                  minHeight: 7,
                ),
              ),
            ),
          if (isHost &&
              !canStart &&
              MediaQuery.sizeOf(context).height >= 520) ...[
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: Container(
                key: ValueKey('$totalCount-$readyCount'),
                margin: EdgeInsets.only(bottom: vertical ? 12 : 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surface.withValues(alpha: 0.055),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.surface.withValues(alpha: 0.09),
                  ),
                ),
                child: Row(
                  children: [
                    AppIcon(
                      totalCount < 2
                          ? Icons.group_add_rounded
                          : Icons.hourglass_bottom_rounded,
                      size: 16,
                      color: totalCount < 2 ? _kYellow : _kGreen,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        hint,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.25,
                          color: AppTheme.surface.withValues(alpha: 0.56),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (vertical)
            Column(
              children: [
                readyButton,
                if (isHost) ...[const SizedBox(height: 10), startButton],
              ],
            )
          else
            Row(
              children: [
                Expanded(child: readyButton),
                if (isHost) ...[
                  const SizedBox(width: 10),
                  Expanded(child: startButton),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _PillBtn extends StatefulWidget {
  final String label;
  final List<Color> colors;
  final Color? textColor, glowColor;
  final VoidCallback? onTap;
  const _PillBtn({
    required this.label,
    required this.colors,
    this.textColor,
    this.glowColor,
    this.onTap,
  });
  @override
  State<_PillBtn> createState() => _PillBtnState();
}

class _PillBtnState extends State<_PillBtn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _s;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 70),
    );
    _s = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.onTap != null;
    final disabled = !en;
    return GestureDetector(
      onTapDown: en
          ? (_) {
              HapticFeedback.lightImpact();
              _c.forward();
            }
          : null,
      onTapUp: en
          ? (_) {
              _c.reverse();
              widget.onTap?.call();
            }
          : null,
      onTapCancel: () => _c.reverse(),
      child: AnimatedBuilder(
        animation: _s,
        builder: (_, child) => Transform.scale(scale: _s.value, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 54,
          decoration: BoxDecoration(
            gradient: !disabled
                ? LinearGradient(
                    colors: widget.colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: disabled ? widget.colors.first : null,
            borderRadius: BorderRadius.circular(16),
            border: disabled
                ? Border.all(color: AppTheme.surface.withValues(alpha: 0.08))
                : null,
            boxShadow: !disabled
                ? [
                    BoxShadow(
                      color: (widget.glowColor ?? widget.colors.first)
                          .withValues(alpha: 0.45),
                      blurRadius: 0,
                      offset: const Offset(0, 3.5),
                    ),
                    if (widget.glowColor != null)
                      BoxShadow(
                        color: widget.glowColor!.withValues(alpha: 0.18),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                  ]
                : null,
          ),
          child: Stack(
            children: [
              if (!disabled)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 22,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.surface.withValues(alpha: 0.18),
                          AppTheme.surface.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                    ),
                  ),
                ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: EmojiText(
                    widget.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: widget.textColor ?? AppTheme.surface,
                      letterSpacing: 0.2,
                    ),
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

class _WaitingBubble extends StatelessWidget {
  final ChatMessage msg;
  final bool isMe;
  final Color avatarColor;
  final String initials;
  const _WaitingBubble({
    required this.msg,
    required this.isMe,
    required this.avatarColor,
    required this.initials,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      left: isMe ? 52 : 0,
      right: isMe ? 0 : 52,
      bottom: 6,
    ),
    child: Row(
      mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!isMe) ...[
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [avatarColor, _darken(avatarColor)],
              ),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initials,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.surface,
                ),
              ),
            ),
          ),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: isMe
                  ? _kYellow.withValues(alpha: 0.13)
                  : AppTheme.surface.withValues(alpha: 0.07),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isMe ? 16 : 4),
                bottomRight: Radius.circular(isMe ? 4 : 16),
              ),
              border: Border.all(
                color: isMe
                    ? _kYellow.withValues(alpha: 0.20)
                    : AppTheme.surface.withValues(alpha: 0.07),
              ),
            ),
            child: Text(
              msg.text,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.surface.withValues(alpha: 0.90),
                height: 1.4,
              ),
            ),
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
      padding: EdgeInsets.fromLTRB(
        desktop ? 18 : 14,
        desktop ? 18 : 10,
        desktop ? 18 : 14,
        desktop ? 18 : 11,
      ),
      decoration: desktop
          ? _arenaCardDecoration(accent: _kYellow, alpha: 0.07)
          : BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _kYellDk.withValues(alpha: 0.14),
                  _kYellow.withValues(alpha: 0.06),
                ],
              ),
              border: Border(
                bottom: BorderSide(color: _kYellow.withValues(alpha: 0.20)),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: desktop ? 11 : 9,
                  vertical: desktop ? 6 : 4,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_kYellDk, _kYellow]),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: _kYellDk.withValues(alpha: 0.50),
                      blurRadius: 0,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: EmojiText(
                  desktop ? 'LIVE QUIZ ARENA' : '🏆 TURNAMEN',
                  style: TextStyle(
                    fontSize: desktop ? 10 : 9,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.surface,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const Spacer(),
              _StatePill(
                label: quizOpen ? 'Menjawab' : 'Transisi',
                icon: quizOpen ? Icons.bolt_rounded : Icons.sync_rounded,
                color: quizOpen ? _kYellow : _kGreen,
              ),
            ],
          ),
          SizedBox(height: desktop ? 14 : 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Ronde',
                style: TextStyle(
                  fontSize: desktop ? 12 : 11,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.surface.withValues(alpha: 0.45),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$done',
                style: TextStyle(
                  fontSize: desktop ? 36 : 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.surface,
                  height: 0.9,
                ),
              ),
              Text(
                ' / $total',
                style: TextStyle(
                  fontSize: desktop ? 18 : 13,
                  fontWeight: FontWeight.w900,
                  color: _kYellow.withValues(alpha: 0.82),
                ),
              ),
              const Spacer(),
              Text(
                '${(frac * 100).toInt()}%',
                style: TextStyle(
                  fontSize: desktop ? 15 : 12,
                  fontWeight: FontWeight.w900,
                  color: _kYellow.withValues(alpha: 0.95),
                ),
              ),
            ],
          ),
          SizedBox(height: desktop ? 12 : 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: Stack(
              children: [
                Container(
                  height: desktop ? 9 : 5,
                  color: AppTheme.surface.withValues(alpha: 0.10),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: frac),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => FractionallySizedBox(
                    widthFactor: v,
                    child: Container(
                      height: desktop ? 9 : 5,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_kYellDk, _kYellow],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _kYellow.withValues(alpha: 0.50),
                            blurRadius: 7,
                          ),
                        ],
                      ),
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

class _ActiveBubble extends StatelessWidget {
  final ChatMessage msg;
  final bool isMe, isGrouped, isLastInGroup;
  final Color avatarColor;
  final String initials;
  final VoidCallback? onAvatarTap;
  const _ActiveBubble({
    required this.msg,
    required this.isMe,
    required this.avatarColor,
    required this.initials,
    required this.isGrouped,
    required this.isLastInGroup,
    this.onAvatarTap,
  });
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: isMe ? 48 : 0,
        right: isMe ? 0 : 48,
        bottom: 4,
      ),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe && !isGrouped) ...[
            GestureDetector(
              onTap: onAvatarTap,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [avatarColor, _darken(avatarColor)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.surface,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 7),
          ] else if (!isMe)
            const SizedBox(width: 37),
          Flexible(
            child: Column(
              crossAxisAlignment: isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!isMe && !isGrouped)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3, left: 3),
                    child: Text(
                      msg.sender,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: avatarColor.withValues(alpha: 0.90),
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isMe
                        ? _kYellow.withValues(alpha: 0.17)
                        : AppTheme.surface.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(
                        isMe ? 18 : (isLastInGroup ? 5 : 18),
                      ),
                      bottomRight: Radius.circular(
                        isMe ? (isLastInGroup ? 5 : 18) : 18,
                      ),
                    ),
                    border: Border.all(
                      color: isMe
                          ? _kYellow.withValues(alpha: 0.26)
                          : AppTheme.surface.withValues(alpha: 0.09),
                    ),
                  ),
                  child: Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      color: AppTheme.surface.withValues(alpha: 0.92),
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

class _InputBar extends StatefulWidget {
  final TextEditingController controller;
  final bool quizOpen;
  final VoidCallback onSend;
  const _InputBar({
    required this.controller,
    required this.quizOpen,
    required this.onSend,
  });
  @override
  State<_InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<_InputBar> {
  late final FocusNode _f;
  bool _hasText = false, _focused = false;
  @override
  void initState() {
    super.initState();
    _f = FocusNode()..addListener(() => setState(() => _focused = _f.hasFocus));
    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() => _hasText = widget.controller.text.trim().isNotEmpty);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _f.dispose();
    super.dispose();
  }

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
        color: AppTheme.podiumBgMid,
        border: Border(
          top: BorderSide(
            color: _focused
                ? _kYellow.withValues(alpha: 0.28)
                : AppTheme.surface.withValues(alpha: 0.07),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(maxHeight: 100),
                  decoration: BoxDecoration(
                    color: AppTheme.surface.withValues(
                      alpha: _focused ? 0.09 : 0.06,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: _focused
                          ? _kYellow.withValues(alpha: 0.42)
                          : AppTheme.surface.withValues(alpha: 0.10),
                      width: _focused ? 1.8 : 1.2,
                    ),
                  ),
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _f,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 1,
                    maxLines: MediaQuery.sizeOf(context).height < 500 ? 2 : 4,
                    textInputAction: TextInputAction.send,
                    enabled: !widget.quizOpen,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppTheme.surface,
                      height: 1.4,
                    ),
                    decoration: InputDecoration(
                      hintText: widget.quizOpen
                          ? '⏳ Kuis berlangsung...'
                          : '💬 Tulis pesan...',
                      hintStyle: TextStyle(
                        color: AppTheme.surface.withValues(alpha: 0.30),
                        fontSize: 13.5,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: canSend ? _send : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: canSend
                        ? const LinearGradient(colors: [_kYellDk, _kYellow])
                        : null,
                    color: canSend
                        ? null
                        : AppTheme.surface.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: canSend
                        ? [
                            BoxShadow(
                              color: _kYellDk.withValues(alpha: 0.55),
                              blurRadius: 0,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: AppIcon(
                    canSend ? Icons.send_rounded : Icons.send_outlined,
                    color: canSend
                        ? AppTheme.surface
                        : AppTheme.surface.withValues(alpha: 0.22),
                    size: 19,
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
    final catName = category.isNotEmpty
        ? category.split(' ').skip(1).join(' ')
        : 'Umum';
    final diff = switch (difficulty) {
      'sulit' => ('Sulit', '🔥', _kRed),
      'sedang' => ('Sedang', '⚡', _kYellow),
      _ => ('Mudah', '⭐', _kGreen),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _arenaCardDecoration(
        accent: canStart ? _kGreen : _kYellow,
        alpha: 0.065,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFE7A1), _kYellow, _kYellDk],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: _kYellow.withValues(alpha: 0.24),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Center(
                  child: EmojiText('🏆', style: TextStyle(fontSize: 24)),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Arena berikutnya',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Color(0x61F3EEDF),
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    EmojiText(
                      '$catEmoji $catName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.surface,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _BriefMetric(
                  icon: diff.$2,
                  label: 'Kesulitan',
                  value: diff.$1,
                  color: diff.$3,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BriefMetric(
                  icon: '🎯',
                  label: 'Jumlah',
                  value: '$total soal',
                  color: _kYellow,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _BriefMetric(
            icon: canStart ? '🚀' : '⏳',
            label: isHost ? 'Status host' : 'Status lobby',
            value: canStart
                ? 'Siap dimulai'
                : '$readyCount/$totalCount peserta siap',
            color: canStart ? _kGreen : _kYellow,
          ),
        ],
      ),
    );
  }
}

class _BriefMetric extends StatelessWidget {
  final String icon, label, value;
  final Color color;
  const _BriefMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.105),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: color.withValues(alpha: 0.20)),
    ),
    child: Row(
      children: [
        EmojiText(icon, style: const TextStyle(fontSize: 17)),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EmojiText(
                label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.surface.withValues(alpha: 0.36),
                  letterSpacing: 0.65,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ArenaParticipantsPanel extends StatelessWidget {
  final Rows players;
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
    final sorted = [...players]
      ..sort((a, b) {
        final an = a['player_name'] as String? ?? '';
        final bn = b['player_name'] as String? ?? '';
        return (scores[bn] ?? 0).compareTo(scores[an] ?? 0);
      });

    return Container(
      decoration: _arenaCardDecoration(accent: _kGreen, alpha: 0.055),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
            child: Row(
              children: [
                const AppIcon(
                  Icons.military_tech_rounded,
                  size: 18,
                  color: _kYellow,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Live peserta',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.surface,
                    ),
                  ),
                ),
                Text(
                  '${sorted.length}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.surface.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: AppTheme.surface.withValues(alpha: 0.06)),
          Expanded(
            child: sorted.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada peserta aktif',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.surface.withValues(alpha: 0.30),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: sorted.length,
                    itemBuilder: (_, i) {
                      final p = sorted[i];
                      final name = p['player_name'] as String? ?? '?';
                      final uid = p['user_id']?.toString() ?? '';
                      final isMe = myUserId.isNotEmpty
                          ? uid == myUserId
                          : name == myName;
                      final score = scores[name] ?? 0;
                      final col = avatarColor(name);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 9),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isMe
                              ? _kYellow.withValues(alpha: 0.115)
                              : AppTheme.surface.withValues(alpha: 0.045),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isMe
                                ? _kYellow.withValues(alpha: 0.30)
                                : AppTheme.surface.withValues(alpha: 0.075),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              '#${i + 1}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: i == 0
                                    ? _kYellow
                                    : AppTheme.surface.withValues(alpha: 0.35),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [col, _darken(col)],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  initials(name),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.surface,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.surface,
                                ),
                              ),
                            ),
                            Text(
                              '$score',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: _kYellow,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ArenaChatHeader extends StatelessWidget {
  final int round, total;
  final bool quizOpen;
  const _ArenaChatHeader({
    required this.round,
    required this.total,
    required this.quizOpen,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: AppTheme.surface.withValues(alpha: 0.065)),
      ),
    ),
    child: Row(
      children: [
        const AppIcon(Icons.chat_bubble_rounded, color: _kYellow, size: 17),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Obrolan Arena',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AppTheme.surface,
            ),
          ),
        ),
        _StatePill(
          label: quizOpen ? 'Kuis aktif' : 'Bebas chat',
          icon: quizOpen ? Icons.lock_clock_rounded : Icons.forum_rounded,
          color: quizOpen ? _kRed : _kGreen,
        ),
      ],
    ),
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
      boxShadow: [
        BoxShadow(
          color: (active ? _kRed : _kGreen).withValues(alpha: 0.55),
          blurRadius: 10,
        ),
      ],
    ),
  );
}

class _HeaderMetric extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _HeaderMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.20)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            EmojiText(
              label,
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.surface.withValues(alpha: 0.35),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: color,
                height: 1.1,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _StatePill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _StatePill({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.28)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        EmojiText(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// SHARED SMALL WIDGETS
// ══════════════════════════════════════════════════════════════

class _Btn extends StatelessWidget {
  final IconData icon;
  final Color? iconColor, accent;
  final VoidCallback onTap;
  const _Btn({
    required this.icon,
    this.iconColor,
    this.accent,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final ac = accent ?? AppTheme.surface.withValues(alpha: 0.10);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: ac.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: ac.withValues(alpha: 0.25)),
        ),
        child: Center(
          child: AppIcon(
            icon,
            size: 18,
            color: iconColor ?? AppTheme.surface.withValues(alpha: 0.75),
          ),
        ),
      ),
    );
  }
}

class _BotBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          _kYellDk.withValues(alpha: 0.15),
          _kYellow.withValues(alpha: 0.06),
        ],
      ),
      border: Border(
        bottom: BorderSide(color: _kYellow.withValues(alpha: 0.20)),
      ),
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_kYellDk, _kYellow]),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(child: UiIcon(UiIcons.bintangAi, size: 24)),
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextBanner(
              TextBanners.aiBerpikir,
              width: 110,
              label: 'AI sedang menyiapkan soal...',
            ),
          ),
        ),
        const UiIcon(UiIcons.bintangAi, size: 26),
      ],
    ),
  );
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w800,
      color: Color(0x61F3EEDF),
      letterSpacing: 1,
    ),
  );
}

// ── Fire background partikel ───────────────────────────────
class _FireBg extends StatefulWidget {
  @override
  State<_FireBg> createState() => _FireBgState();
}

class _FireBgState extends State<_FireBg> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) =>
        CustomPaint(painter: _FBP(_c.value), child: const SizedBox.expand()),
  );
}

class _FBP extends CustomPainter {
  final double t;
  static final _rng = math.Random(42);
  static final _pts = List.generate(24, (i) => _FP(_rng, i));
  const _FBP(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _pts) {
      final py = (p.sy - t * p.sp + 1.0) % 1.0;
      final px = p.x + math.sin(t * p.wb * math.pi * 2 + p.ph) * 0.025;
      final alpha = py > 0.8
          ? ((1 - py) / 0.2) * p.ma
          : py < 0.15
          ? (py / 0.15) * p.ma
          : p.ma;
      canvas.drawCircle(
        Offset(px * size.width, py * size.height),
        p.r,
        Paint()
          ..color = p.c.withValues(alpha: alpha.clamp(0.0, 1.0))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
  }

  @override
  bool shouldRepaint(_FBP o) => o.t != t;
}

class _FP {
  final double x, sy, sp, wb, ph, r, ma;
  final Color c;
  _FP(math.Random rng, int i)
    : x = rng.nextDouble(),
      sy = rng.nextDouble(),
      sp = 0.06 + rng.nextDouble() * 0.10,
      wb = 0.5 + rng.nextDouble() * 2.0,
      ph = rng.nextDouble() * math.pi * 2,
      r = 2.0 + rng.nextDouble() * 5.0,
      ma = 0.03 + rng.nextDouble() * 0.07,
      c = i % 3 == 0
          ? AppTheme.quizGold
          : i % 3 == 1
          ? AppTheme.error
          : const Color(0xFFF97316);
}
