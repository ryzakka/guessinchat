// lib/screens/chat/quiz_controller.dart
//
// Mixin yang menangani seluruh logika kuis:
//   • Realtime subscription (quiz_sessions + quiz_answers)
//   • Timer & auto-close
//   • Submit jawaban + kalkulasi poin & streak
//   • Presence (siapa online)
//   • Generate soal via Gemini API
//
// Cara pakai: tambahkan `with QuizControllerMixin` pada _ChatScreenState,
// lalu panggil initQuiz() di initState dan disposeQuiz() di dispose.

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/services/quiz_ai_service.dart';
import 'package:guessinchat/widgets/quiz_effects_overlay.dart';
import '../../services/arena_rules.dart';
import '../../widgets/round_players.dart';
import 'quiz_constants.dart';
import 'game_feature_service.dart';

mixin QuizControllerMixin<T extends StatefulWidget> on State<T> {
  // ── TickerProvider: dipasok oleh state yang pakai TickerProviderStateMixin
  TickerProvider get _vsync => this as TickerProvider;

  // ── Harus di-override oleh host state ────────────────────
  String get roomCode;
  String get userName;
  String get currentUserId;
  bool get isHost;
  bool get spectator;
  String get roomRole => isHost
      ? 'host'
      : spectator
      ? 'spectator'
      : 'player';
  bool get isTournamentMode;
  bool presenceConfirmed = false;
  bool _joining = false;
  bool get separatePresenceFeed => false;
  int _queueVersion = 0;
  int? _submitting;
  bool get submitting =>
      _submitting != null && _submitting == activeQuiz?['id'];
  int? _usingItem;
  bool get usingItem => _usingItem != null && _usingItem == activeQuiz?['id'];
  final Set<String> usedItems = {};
  final Map<String, int> inventory = {};
  Set<String> hiddenKeys = {};
  bool get canPlay =>
      !spectator &&
      presenceConfirmed &&
      secondsLeft > 0 &&
      !submitting &&
      !usingItem;
  Future<void> onJoinedRoom();
  Future<void> onRemovedFromRoom();

  int get tournamentTotal;
  int get tournamentCurrent;

  // Setter agar mixin bisa memperbarui state induk
  set isTournamentMode(bool v);
  set tournamentCurrent(int v);

  /// Dipanggil ketika soal turnamen berikutnya harus dibuat
  void onTournamentNextQuestion();

  /// Dipanggil ketika semua soal turnamen selesai
  Future<void> onTournamentEnd();

  // ── Supabase ─────────────────────────────────────────────
  SupabaseClient get _sb => Supabase.instance.client;

  // ── Animasi ──────────────────────────────────────────────
  late final AnimationController panelAnim;
  late final Animation<Offset> panelSlide;
  late final AnimationController shakeAnim;
  late final Animation<double> shakeOffset;
  late final AnimationController timerShakeAnim;
  late final Animation<double> timerShakeOffset;

  // ── State kuis ───────────────────────────────────────────
  Map<String, dynamic>? activeQuiz;
  List<Map<String, dynamic>> quizAnswers = [];
  final quizAvatars = <String, String>{};
  List<ArenaRow> _onlineRoster = const [];
  List<ArenaRow> _roundRoster = const [];
  int? _finalAnswersFor;

  void updateQuizRoster(List<ArenaRow> online) {
    _onlineRoster = online;
    if (activeQuiz?['status'] == 'open' && secondsLeft > 0) {
      _roundRoster = online;
    }
  }

  Map<String, RoundPlayer> get roundPlayers {
    final quiz = activeQuiz;
    if (quiz == null) return const {};
    final id = quiz['id'] as int;
    final closedAt = DateTime.tryParse(quiz['closed_at'] as String? ?? '');
    final expired =
        closedAt != null &&
        remainingSeconds(
              quiz['created_at'] as String?,
              roundSeconds,
              closedAt,
            ) ==
            0;
    return RoundPlayer.resolve(
      sessionId: id,
      roster: _roundRoster,
      answers: quizAnswers,
      avatars: quizAvatars,
      secondsLeft: secondsLeft,
      viewerAnswered: hasAnswered && !spectator,
      closed: quiz['status'] == 'closed',
      finalAnswers: _finalAnswersFor == id,
      expired: expired,
    );
  }

  List<RoundPlayer> get otherPlayers =>
      roundPlayers.values.where((p) => p.id != currentUserId).toList();

  bool hasAnswered = false;
  String? myChosenKey;
  int get roundSeconds => 30;
  late int secondsLeft = roundSeconds;
  bool doShake = false;

  // ── Streak ───────────────────────────────────────────────
  int currentStreak = 0;

  // ── Efek visual pasca-jawab (satu event, satu overlay) ───
  /// Set ke QuizEffectEvent baru setiap kali user menjawab.
  /// QuizEffectsOverlay di chat_screen mendeteksi via didUpdateWidget.
  QuizEffectEvent? quizEffectEvent;

  // ── Tournament race overlay ────────────────────────────────
  /// Snapshot skor sebelum ronde ini (untuk hitung delta posisi)
  List<Map<String, dynamic>> previousScoreSnapshot = [];

  /// true = tampilkan race overlay setelah jawab
  bool showRaceOverlay = false;

  // ── Kategori & kesulitan ─────────────────────────────────
  String selectedCategory = kCategories[0].$2;
  String selectedCategoryLabel = kCategories[0].$1;
  String selectedDifficulty = kDifficulties[0].$2;
  String selectedDifficultyLabel = kDifficulties[0].$1;
  String selectedDifficultyKey = kDifficulties[0].$3;

  // ── Bot loading ──────────────────────────────────────────
  bool isLoadingBot = false;
  bool isBotProcessing = false;

  // ── Presence ─────────────────────────────────────────────
  List<String> onlinePlayers = [];

  // Privat timers & channels
  Timer? _quizTimer;
  Timer? _panelCloseTimer;
  Timer? _presenceTimer;
  RealtimeChannel? _quizChannel;
  RealtimeChannel? _presenceChannel;
  bool _presenceLeaving = false;
  bool _isPanelClosing = false;
  int? _closingId;
  // Guard: true saat pertama kali loadActiveQuiz() dipanggil (saat join room)
  bool _isFirstLoad = true;

  // Guard agar logika post-close hanya dieksekusi sekali per sesi
  int? _postCloseHandledId;

  // Guard agar soal berikutnya di turnamen tidak dijadwalkan lebih dari sekali
  bool _tournamentNextScheduled = false;

  // Guard agar onTournamentEnd tidak dipanggil lebih dari sekali per turnamen
  bool _tournamentEndCalled = false;

  // ── Antrian soal (batch mode) ─────────────────────────────
  /// Soal yang sudah di-generate tapi belum dimainkan.
  /// Format tiap item: {'question', 'options', 'correct_key', 'difficulty'}
  final List<Map<String, dynamic>> _questionQueue = [];

  /// Jumlah soal yang tersisa akan di-generate (untuk batch berikutnya).
  int _pendingCount = 0;

  /// Jumlah soal dalam antrian (termasuk yang sedang berjalan).
  int get queuedCount => _questionQueue.length + _pendingCount;

  /// Apakah ada antrian soal aktif (untuk tampilkan badge di UI).
  bool get hasQueue => _questionQueue.isNotEmpty || _pendingCount > 0;

  /// Dipanggil oleh ChatScreenState saat turnamen baru dimulai
  /// untuk mereset semua guard turnamen.
  void resetForNewTournament() {
    _tournamentEndCalled = false;
    _tournamentNextScheduled = false;
    _resultSentForSessionId = null;
    _raceOverlayShownForSessionId = null;
    _postCloseHandledId = null;
    _queueVersion++;
    _questionQueue.clear();
    _pendingCount = 0;
  }

  // Guard agar pesan result hanya dikirim sekali per sesi (cegah duplikat)
  int? _resultSentForSessionId;

  // ── Race overlay guard ────────────────────────────────────
  /// ID sesi terakhir yang sudah trigger race overlay (cegah duplikat)
  int? _raceOverlayShownForSessionId;

  // ────────────────────────────────────────────────────────
  // INIT & DISPOSE
  // ────────────────────────────────────────────────────────

  void initQuiz() {
    // Panel slide dari bawah
    panelAnim = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 320),
    );
    panelSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: panelAnim, curve: Curves.easeOutCubic));

    // Shake opsi salah
    shakeAnim = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 400),
    );
    shakeOffset = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: shakeAnim, curve: Curves.elasticIn));

    // Timer shake 5 detik terakhir
    timerShakeAnim = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 300),
    );
    timerShakeOffset = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: timerShakeAnim, curve: Curves.elasticIn));

    _subscribeQuizRealtime();
    loadActiveQuiz();
    _startPresence();
  }

  void disposeQuiz() {
    panelAnim.dispose();
    shakeAnim.dispose();
    timerShakeAnim.dispose();
    _quizTimer?.cancel();
    _panelCloseTimer?.cancel();
    _quizChannel?.unsubscribe();

    // Fallback terakhir. Jalur utama keluar room sekarang dipanggil eksplisit
    // dari tombol back/PopScope agar Home/RoomList langsung menerima event DELETE.
    leaveRoomPresence();
  }

  /// Keluar dari room secara eksplisit.
  ///
  /// Penting: jangan hanya mengandalkan dispose(), karena dispose tidak bisa
  /// menunggu operasi async. Dengan method ini, tombol back bisa `await` delete
  /// presence dulu, sehingga indikator pemain lain langsung realtime berubah.
  Future<void> leaveRoomPresence() async {
    if (_presenceLeaving) return;
    _presenceLeaving = true;

    _presenceTimer?.cancel();
    try {
      await _presenceChannel?.unsubscribe();
    } catch (_) {
      // Tidak fatal; yang penting presence row dihapus.
    }

    try {
      await _sb.rpc(
        'leave_room_presence',
        params: {
          'p_room_code': roomCode,
          'p_user_id': currentUserId.isNotEmpty ? currentUserId : null,
          'p_player_name': currentUserId.isEmpty ? userName : null,
        },
      );
    } catch (e) {
      debugPrint('leave_room_presence RPC gagal, fallback delete langsung: $e');
      try {
        if (currentUserId.isNotEmpty) {
          await _sb
              .from('presence')
              .delete()
              .eq('room_code', roomCode)
              .eq('user_id', currentUserId);
        } else {
          await _sb
              .from('presence')
              .delete()
              .eq('room_code', roomCode)
              .eq('player_name', userName);
        }
      } catch (e2) {
        debugPrint('Fallback hapus presence juga gagal: $e2');
      }
    }

    if (mounted) {
      setState(() {
        onlinePlayers = onlinePlayers.where((p) => p != userName).toList();
      });
    }
  }

  // ────────────────────────────────────────────────────────
  // PRESENCE
  // ────────────────────────────────────────────────────────

  Future<void> _loadInventory() async {
    if (spectator || !mounted) return;
    final settings = await _sb
        .from('rooms')
        .select('powerups_enabled')
        .eq('code', roomCode)
        .maybeSingle();
    if (!mounted || settings?['powerups_enabled'] != true) return;
    await GameFeatureService.grantDefaultPowerups(
      roomCode: roomCode,
      userId: currentUserId,
      playerName: userName,
    );
    final rows = await GameFeatureService.loadPowerups(
      roomCode: roomCode,
      userId: currentUserId,
    );
    if (mounted) {
      setState(() {
        for (final row in rows) {
          inventory[row['powerup_key'] as String] = row['amount'] as int;
        }
      });
    }
  }

  Future<void> activateItem(String key) async {
    final quiz = activeQuiz;
    if (quiz == null ||
        quiz['status'] != 'open' ||
        !canPlay ||
        hasAnswered ||
        usedItems.contains(key) ||
        !const ['fifty_fifty', 'shield', 'double_point'].contains(key) ||
        (inventory[key] ?? 0) < 1) {
      return;
    }
    final id = quiz['id'] as int;
    if (remainingSeconds(quiz['created_at'], roundSeconds, DateTime.now()) <=
        0) {
      return;
    }
    final wrong = ['A', 'B', 'C', 'D']..remove(quiz['correct_key']);
    if (key == 'fifty_fifty' && wrong.length != 3) return;
    setState(() => _usingItem = id);
    final ok = await GameFeatureService.usePowerup(
      roomCode: roomCode,
      userId: currentUserId,
      powerupKey: key,
    );
    if (!mounted) return;
    setState(() {
      if (_usingItem == id) _usingItem = null;
      if (!ok) return;
      inventory[key] = inventory[key]! - 1;
      if (activeQuiz?['id'] != id || activeQuiz?['status'] != 'open') return;
      usedItems.add(key);
      if (key == 'fifty_fifty') hiddenKeys = (wrong..shuffle()).take(2).toSet();
    });
    if (!ok) showSnackFromController('Power-up tidak tersedia. Coba lagi.');
  }

  void _startPresence() {
    _presenceLeaving = false;
    _upsertPresence();
    _presenceTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _upsertPresence(),
    );

    if (separatePresenceFeed) return;
    _presenceChannel = _sb
        .channel('presence_$roomCode')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'presence',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_code',
            value: roomCode,
          ),
          callback: (_) => loadOnlinePlayers(),
        )
        .subscribe();

    loadOnlinePlayers();
  }

  Future<void> _upsertPresence() async {
    if (_presenceLeaving || _joining || currentUserId.isEmpty) return;
    _joining = true;
    try {
      if (presenceConfirmed && !await _verifyMembership()) return;
      if (!mounted || _presenceLeaving) return;
      await _sb.rpc(
        'upsert_presence',
        params: {
          'p_room_code': roomCode,
          'p_player_name': userName,
          'p_user_id': currentUserId.isNotEmpty ? currentUserId : null,
          'p_role': roomRole,
          'p_status': 'online',
        },
      );
      if (!mounted || _presenceLeaving) return;
      if (presenceConfirmed) {
        if (activeQuiz == null || activeQuiz?['status'] == 'open') {
          unawaited(loadActiveQuiz());
        }
        return;
      }
      setState(() => presenceConfirmed = true);
      unawaited(
        GameFeatureService.logRoomVisit(
          roomCode: roomCode,
          userId: currentUserId,
          playerName: userName,
          role: roomRole,
        ),
      );
      unawaited(onJoinedRoom());
      if (!separatePresenceFeed) unawaited(loadOnlinePlayers());
      if (!spectator) {
        unawaited(
          _loadInventory().catchError((_) {
            if (mounted) {
              showSnackFromController('Inventaris belum bisa dimuat.');
            }
          }),
        );
      }
    } catch (e) {
      if (!mounted || _presenceLeaving) return;
      if (e is PostgrestException && e.code == '23505') {
        showSnackFromController(
          'Nama pemain sudah dipakai di ruang ini. Ubah nama di profil.',
        );
        await onRemovedFromRoom();
      } else if (!presenceConfirmed) {
        showSnackFromController('Belum tersambung ke ruang. Mencoba lagi…');
      }
    } finally {
      _joining = false;
    }
  }

  Future<void> loadOnlinePlayers() async {
    try {
      final result = await _sb.rpc(
        'get_online_players',
        params: {'p_room_code': roomCode},
      );
      if (mounted) {
        setState(() {
          updateQuizRoster(List<ArenaRow>.from(result as List));
          onlinePlayers = result
              .map((r) => r['player_name'] as String)
              .toList();
        });
      }
    } catch (e) {
      debugPrint('Gagal load presence: $e');
    }
  }

  // ────────────────────────────────────────────────────────
  // REALTIME SUBSCRIPTION
  // ────────────────────────────────────────────────────────

  Future<bool> _verifyMembership() async {
    try {
      final row = await _sb
          .from('presence')
          .select('id')
          .eq('room_code', roomCode)
          .eq('user_id', currentUserId)
          .maybeSingle();
      if (row == null && mounted && !_presenceLeaving) {
        showSnackFromController('Keanggotaan ruang berakhir.');
        await onRemovedFromRoom();
      }
      return row != null;
    } catch (_) {
      return false;
    }
  }

  void _subscribeQuizRealtime() {
    _quizChannel = _sb
        .channel('quiz_$roomCode')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'room_events',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_code',
            value: roomCode,
          ),
          callback: (event) {
            final row = event.newRecord;
            if (!mounted || _presenceLeaving) return;
            final payload = row['payload'];
            if (row['event_type'] == 'player_kicked' &&
                payload is Map &&
                payload['target_user_id'] == currentUserId) {
              showSnackFromController('Host mengeluarkanmu dari ruang.');
              onRemovedFromRoom();
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'quiz_sessions',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_code',
            value: roomCode,
          ),
          callback: (_) => loadActiveQuiz(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'quiz_answers',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_code',
            value: roomCode,
          ),
          callback: (event) {
            final id =
                event.newRecord['session_id'] ?? event.oldRecord['session_id'];
            if (mounted &&
                activeQuiz != null &&
                (id == null || id == activeQuiz!['id'])) {
              unawaited(loadQuizAnswers());
            }
          },
        )
        .subscribe();
  }

  // ────────────────────────────────────────────────────────
  // LOAD ACTIVE QUIZ
  // ────────────────────────────────────────────────────────

  Future<void> loadActiveQuiz() async {
    // Set _isFirstLoad = false SEKARANG, sebelum await apapun,
    // agar concurrent call berikutnya tidak masuk jalur first-load lagi.
    final bool wasFirstLoad = _isFirstLoad;
    _isFirstLoad = false;

    try {
      final data = await _sb
          .from('quiz_sessions')
          .select()
          .eq('room_code', roomCode)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (!mounted) return;

      // ── Tidak ada sesi sama sekali ─────────────────────────
      if (data == null) {
        _quizTimer?.cancel();
        _dismissPanel();
        return;
      }

      final String status = data['status'] as String? ?? 'open';
      final int incomingId = int.tryParse('${data['id']}') ?? -1;

      final currentId = activeQuiz?['id'] as int?;
      if (currentId != null && currentId > incomingId) return;
      if (status == 'closed') {
        if (currentId != incomingId) return;
        _quizTimer?.cancel();
        secondsLeft = 0;
        if (_closingId == incomingId) return;
      }

      // ── Sesi yang sudah kita handle post-close-nya ─────────
      if (status == 'closed' && _postCloseHandledId == incomingId) {
        // ── Trigger race overlay untuk SEMUA pemain (termasuk yang benar) ──
        // Dipicu di sini agar host maupun non-host melihat overlay bersamaan
        // saat realtime notif quiz_sessions UPDATE ke 'closed' tiba.
        if (isTournamentMode && _raceOverlayShownForSessionId != incomingId) {
          _raceOverlayShownForSessionId = incomingId;
          triggerRaceOverlay();
        }
        return;
      }

      // ── Sesi CLOSED yang belum kita handle ─────────────────
      if (status == 'closed') {
        if (!mounted) return;

        // Update local state ke closed
        final updated = Map<String, dynamic>.from(data);
        setState(() => activeQuiz = updated);

        // Load jawaban final untuk tampilan hasil
        await _loadAnswersForSession(incomingId);
        if (!mounted || activeQuiz?['id'] != incomingId) return;

        // Trigger race overlay untuk SEMUA pemain
        if (isTournamentMode && _raceOverlayShownForSessionId != incomingId) {
          _raceOverlayShownForSessionId =
              incomingId; // set sinkron sebelum delay
          // Delay kecil agar overlay muncul setelah feedback panel terlihat
          Future.delayed(const Duration(milliseconds: 600), () {
            if (mounted && activeQuiz?['id'] == incomingId) {
              triggerRaceOverlay();
            }
          });
        }

        if (activeQuiz?['id'] != incomingId) return;
        if (_postCloseHandledId != incomingId) {
          _status('online');
          _postCloseHandledId = incomingId;
          _runPostClose();
        }
        return;
      }

      // ── Sesi OPEN ──────────────────────────────────────────
      if (activeQuiz != null) {
        final currentId = int.tryParse('${activeQuiz!['id']}') ?? -1;

        if (currentId == incomingId) {
          // Sesi sama, tidak perlu reset
          if (!wasFirstLoad) return;
          await _loadAnswersForSession(incomingId);
          return;
        }
      }

      // Sesi OPEN baru
      _resetPanelClosingState();
      _postCloseHandledId = null;
      _raceOverlayShownForSessionId = null;

      setState(() {
        activeQuiz = data;
        _roundRoster = _onlineRoster;
        _finalAnswersFor = null;
        quizEffectEvent = null;
        usedItems.clear();
        hiddenKeys = {};
        secondsLeft = remainingSeconds(
          data['created_at'],
          roundSeconds,
          DateTime.now(),
        );
        hasAnswered = false;
        myChosenKey = null;
        quizAnswers = [];
        // Never paint the new answers onto the previous standings.
        showRaceOverlay = false;
      });

      if (isTournamentMode && presenceConfirmed) snapshotScoresBeforeRound();
      if (!spectator && presenceConfirmed) unawaited(_status('answering'));

      if (!panelAnim.isDismissed) await panelAnim.reverse();
      if (!mounted ||
          activeQuiz?['id'] != incomingId ||
          activeQuiz?['status'] != 'open') {
        return;
      }
      panelAnim.forward();
      _startTimer();
      await _loadAnswersForSession(incomingId);
    } catch (e) {
      debugPrint('loadActiveQuiz error: $e');
    }
  }

  Future<void> _emitRoomEvent(String type, Map<String, dynamic> payload) async {
    await _sb.from('room_events').insert({
      'room_code': roomCode,
      'event_type': type,
      'payload': payload,
      if (currentUserId.isNotEmpty) 'sender_id': currentUserId,
    });
  }

  // ────────────────────────────────────────────────────────
  // SEND RESULT MESSAGE
  // ────────────────────────────────────────────────────────

  Future<void> _sendResultMessage() async {
    final quiz = activeQuiz;
    if (quiz == null) return;

    final rawId = quiz['id'];
    final sessionId = rawId is int ? rawId : int.tryParse('$rawId');
    if (sessionId == null) return;

    // Guard: hanya kirim sekali per sesi
    if (_resultSentForSessionId == sessionId) return;
    _resultSentForSessionId = sessionId;

    try {
      final question = quiz['question'] as String? ?? '';
      final correctKey = quiz['correct_key'] as String? ?? '';
      final optionsRaw = quiz['options'];
      Map<String, dynamic> optionsMap = {};
      if (optionsRaw is String) {
        optionsMap = Map<String, dynamic>.from(jsonDecode(optionsRaw) as Map);
      } else if (optionsRaw is Map) {
        optionsMap = Map<String, dynamic>.from(optionsRaw);
      }
      final correctText = optionsMap[correctKey]?.toString() ?? '';

      // Parse difficulty & category dari soal terakhir
      final diffKey = (quiz['difficulty'] as String? ?? 'mudah').toLowerCase();
      final diffLabel = kDifficulties
          .firstWhere((d) => d.$3 == diffKey, orElse: () => kDifficulties[0])
          .$1;
      final catLabel = selectedCategoryLabel;

      final correctPlayers = quizAnswers
          .where((a) => a['is_correct'] == true)
          .map((a) => a['player_name'] as String? ?? '')
          .where((n) => n.isNotEmpty)
          .toList();

      final wrongPlayers = quizAnswers
          .where((a) => a['is_correct'] != true)
          .map((a) => a['player_name'] as String? ?? '')
          .where((n) => n.isNotEmpty)
          .toList();

      final payload = jsonEncode({
        'question': question,
        'correct_key': correctKey,
        'correct_text': correctText,
        'category': catLabel,
        'difficulty': diffLabel,
        'difficulty_key': diffKey,
        'correct_players': correctPlayers,
        'wrong_players': wrongPlayers,
      });

      await _sb.from('messages').insert({
        'room_code': roomCode,
        'sender': 'Bot Kuis (AI)',
        'sender_id': 'bot',
        'text': '📊RESULT:$payload',
        'is_bot': true,
      });

      final commentary = GameFeatureService.commentaryFromResultPayload(
        payload,
      );
      await GameFeatureService.postBotCommentary(
        roomCode: roomCode,
        text: commentary,
        kind: 'round_commentary',
      );
    } catch (e) {
      debugPrint('_sendResultMessage error: $e');
    }
  }

  /// Logika setelah sesi ditutup: jadwalkan tutup panel atau lanjut turnamen.
  void _runPostClose() {
    if (!mounted) return;
    if (isTournamentMode && tournamentCurrent < tournamentTotal) {
      if (_tournamentNextScheduled) return;
      _tournamentNextScheduled = true;

      if (panelAnim.isDismissed) panelAnim.forward();

      // Kirim sinyal race ke room_events agar event turnamen tidak bercampur
      // dengan chat manusia/bot biasa.
      final sessionId = activeQuiz?['id'];
      if (isHost && sessionId != null) {
        _emitRoomEvent('tournament_race', {
          'session_id': sessionId,
        }).catchError((e) => debugPrint('RACE event error: $e'));
      }

      Future.delayed(const Duration(seconds: 5), () {
        if (!mounted || activeQuiz?['id'] != sessionId) return;
        _tournamentNextScheduled = false;
        if (showRaceOverlay) dismissRaceOverlay();
        // Tutup panel dulu, baru panggil soal berikutnya
        panelAnim.reverse().then((_) {
          if (!mounted || activeQuiz?['id'] != sessionId) return;
          setState(() {
            activeQuiz = null;
            hasAnswered = false;
            myChosenKey = null;
            quizAnswers = [];
          });
          onTournamentNextQuestion();
        });
      });
    } else {
      _schedulePanelClose();
      if (isHost && isTournamentMode && tournamentCurrent >= tournamentTotal) {
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted && !_tournamentEndCalled) {
            _tournamentEndCalled = true;
            onTournamentEnd();
          }
        });
      }
    }
  }

  // ────────────────────────────────────────────────────────
  // PANEL OPEN / CLOSE
  // ────────────────────────────────────────────────────────

  void _schedulePanelClose() {
    if (_isPanelClosing) return;
    _isPanelClosing = true;
    if (panelAnim.isDismissed) panelAnim.forward();

    _panelCloseTimer?.cancel();
    final closingId = activeQuiz?['id'];
    _panelCloseTimer = Timer(const Duration(seconds: 5), () async {
      if (!mounted) return;
      await panelAnim.reverse();
      if (!mounted || activeQuiz?['id'] != closingId) return;
      setState(() {
        activeQuiz = null;
        hasAnswered = false;
        myChosenKey = null;
        quizAnswers = [];
        _isPanelClosing = false;
      });

      // ── Otomatis lanjut ke soal berikutnya dari antrian ──
      if (_questionQueue.isNotEmpty) {
        await Future.delayed(const Duration(milliseconds: 400));
        if (mounted) await _insertNextFromQueue();
      }
    });
  }

  /// Reset flag penutupan panel. Dipanggil saat sesi baru dimulai.
  void _resetPanelClosingState() {
    _panelCloseTimer?.cancel();
    _isPanelClosing = false;
    _tournamentNextScheduled =
        false; // reset agar soal berikutnya bisa dijadwalkan
  }

  void _dismissPanel() {
    _panelCloseTimer?.cancel();
    _isPanelClosing = false;
    if (panelAnim.isDismissed) {
      setState(() {
        activeQuiz = null;
        hasAnswered = false;
        myChosenKey = null;
        quizAnswers = [];
      });
      return;
    }
    panelAnim.reverse().then((_) {
      if (!mounted) return;
      setState(() {
        activeQuiz = null;
        hasAnswered = false;
        myChosenKey = null;
        quizAnswers = [];
      });
    });
  }

  // ────────────────────────────────────────────────────────
  // LOAD QUIZ ANSWERS
  // ────────────────────────────────────────────────────────

  /// Load jawaban untuk session tertentu (digunakan saat init sesi baru / post-close).
  Future<void> _loadAnswersForSession(int sessionId) async {
    final afterClose = activeQuiz?['status'] == 'closed';
    try {
      final answers = await _sb
          .from('quiz_answers')
          .select()
          .eq('session_id', sessionId);
      if (!mounted) return;
      if (activeQuiz?['id'] != sessionId) return;
      final list = List<Map<String, dynamic>>.from(answers as List);
      if (list.length < quizAnswers.length) return;
      if (!afterClose && activeQuiz?['status'] == 'closed') return;
      // Prioritaskan pencocokan user_id agar tidak salah detect pemain
      // lain yang kebetulan punya nama sama (misalnya dua guest bernama sama).
      final mine = list.firstWhere(
        (a) => currentUserId.isNotEmpty
            ? a['user_id'] == currentUserId
            : a['player_name'] == userName,
        orElse: () => <String, dynamic>{},
      );
      setState(() {
        if (afterClose) _finalAnswersFor = sessionId;
        quizAnswers = list;
        if ((mine as Map).isNotEmpty) {
          hasAnswered = true;
          myChosenKey = mine['chosen_key'];
        }
      });
    } catch (e) {
      debugPrint('Gagal load answers: $e');
    }
  }

  /// Dipanggil oleh realtime subscription saat ada jawaban baru masuk.
  Future<void> loadQuizAnswers() async {
    final quiz = activeQuiz;
    if (quiz == null) return;

    final rawId = quiz['id'];
    final sessionId = rawId is int ? rawId : int.tryParse('$rawId');
    if (sessionId == null) return;

    await _loadAnswersForSession(sessionId);
    if (!mounted || activeQuiz?['id'] != sessionId) return;

    // Setelah update jawaban, cek apakah semua pemain sudah jawab
    if (quiz['status'] == 'open') {
      await _checkAndCloseQuiz();
    }
  }

  // ────────────────────────────────────────────────────────
  // TIMER
  // ────────────────────────────────────────────────────────

  void _startTimer() {
    _quizTimer?.cancel();
    final quiz = activeQuiz!;
    final created =
        quiz['created_at'] as String? ??
        DateTime.now().toUtc().toIso8601String();
    _quizTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted ||
          activeQuiz?['id'] != quiz['id'] ||
          activeQuiz?['status'] != 'open') {
        timer.cancel();
        return;
      }
      final left = remainingSeconds(created, roundSeconds, DateTime.now());
      if (left != secondsLeft) setState(() => secondsLeft = left);
      if (left > 0 && left <= 5) timerShakeAnim.forward(from: 0);
      if (left == 0 && (isHost || timer.tick % 4 == 0)) {
        if (isHost) {
          _closeSession(quiz['id'] as int);
        } else {
          loadActiveQuiz();
        }
      }
    });
  }

  Future<void> _status(String status) => GameFeatureService.setPresenceStatus(
    roomCode: roomCode,
    userId: currentUserId,
    playerName: userName,
    status: status,
  );

  Future<void> submitAnswer(String chosenKey) async {
    final quiz = activeQuiz;
    if (quiz == null ||
        quiz['status'] != 'open' ||
        hasAnswered ||
        !canPlay ||
        hiddenKeys.contains(chosenKey)) {
      return;
    }
    final sessionId = quiz['id'] as int;
    if (remainingSeconds(quiz['created_at'], roundSeconds, DateTime.now()) <=
        0) {
      setState(() => secondsLeft = 0);
      return;
    }
    final correct = chosenKey == quiz['correct_key'];
    final difficulty = quiz['difficulty'] as String? ?? 'mudah';
    final streak = correct
        ? currentStreak + 1
        : usedItems.contains('shield')
        ? currentStreak
        : 0;
    final points = correct
        ? awardedPoints(
            kDifficultyPoints[difficulty] ?? 1,
            streak,
            doubled: usedItems.contains('double_point'),
          )
        : 0;
    final uid = currentUserId;
    final name = userName;
    final code = roomCode;

    setState(() => _submitting = sessionId);
    try {
      // The unique session/user constraint is the final arbiter across tabs.
      await _sb.from('quiz_answers').insert({
        'session_id': sessionId,
        'room_code': code,
        'player_name': name,
        'user_id': uid,
        'chosen_key': chosenKey,
        'is_correct': correct,
      });
    } catch (e) {
      if (!mounted || activeQuiz?['id'] != sessionId) return;
      if (e is PostgrestException && e.code == '23505') {
        await _loadAnswersForSession(sessionId);
      } else {
        await loadActiveQuiz();
      }
      if (!mounted || activeQuiz?['id'] != sessionId) return;
      setState(() => _submitting = null);
      showSnackFromController(
        hasAnswered
            ? 'Jawaban sudah tercatat.'
            : activeQuiz?['status'] == 'open'
            ? 'Jawaban belum terkonfirmasi. Coba lagi.'
            : 'Ronde telah selesai.',
      );
      return;
    }
    if (mounted && activeQuiz?['id'] == sessionId) {
      setState(() {
        _submitting = null;
        hasAnswered = true;
        myChosenKey = chosenKey;
        currentStreak = streak;
      });
      if (activeQuiz?['status'] == 'open') unawaited(_status('answered'));
    }
    // Both RPCs increment counters. Never retry them on an ambiguous response.
    bool scored = true;
    try {
      await _sb.rpc(
        'upsert_score',
        params: {
          'p_room_code': code,
          'p_player_name': name,
          'p_user_id': uid,
          'p_add_score': points,
        },
      );
    } catch (_) {
      scored = false;
      if (mounted) {
        showSnackFromController(
          'Jawaban tercatat, skor ruang belum terkonfirmasi.',
        );
      }
    }
    if (mounted && activeQuiz?['id'] == sessionId && scored) {
      setState(
        () => quizEffectEvent = QuizEffectEvent(
          isCorrect: correct,
          points: points,
          streak: streak,
          diffKey: difficulty,
          streakLabel: correct && streak >= 2
              ? 'Beruntun ×${streakMultiplierText(streak)}'
              : null,
        ),
      );
      if (!correct) shakeAnim.forward(from: 0);
    }
    try {
      await _sb.rpc(
        'update_player_stats',
        params: {'p_user_id': uid, 'p_is_correct': correct, 'p_score': points},
      );
      if (correct && streak == 5) {
        unawaited(
          GameFeatureService.awardMomentBadge(
            userId: uid,
            playerName: name,
            roomCode: code,
            badgeKey: 'streak_master',
            badgeLabel: '🔥 Streak Master',
            payload: {'streak': streak},
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        showSnackFromController('Statistik profil belum terkonfirmasi.');
      }
    }
    if (mounted && activeQuiz?['id'] == sessionId) await _checkAndCloseQuiz();
  }

  /// Helper turnamen: cek antrian dulu, jika ada langsung insert.
  /// Jika kosong, generate soal baru via Gemini seperti biasa.
  /// Dipanggil oleh onTournamentNextQuestion() di TournamentScreen.
  Future<void> nextTournamentQuestion() async {
    if (_questionQueue.isNotEmpty) {
      await _insertNextFromQueue(fromTournament: true);
    } else {
      await getQuizQuestion(fromTournament: true);
    }
  }

  // ────────────────────────────────────────────────────────
  // TOURNAMENT RACE OVERLAY
  // ────────────────────────────────────────────────────────

  /// Dipanggil SEBELUM soal baru dimulai untuk snapshot skor saat ini.
  /// Override di ChatScreenState untuk fetch dari Supabase.
  Future<void> snapshotScoresBeforeRound() async {}

  /// Trigger race overlay — dipanggil dari _closeSession agar semua pemain
  /// mendapat overlay secara bersamaan. Override di ChatScreenState untuk
  /// fetch skor terbaru dari Supabase sebelum menampilkan overlay.
  void triggerRaceOverlay() {
    if (!isTournamentMode) return;
    // Guard: jangan trigger ulang jika sudah tampil (cegah berkedip)
    if (showRaceOverlay) return;
    setState(() => showRaceOverlay = true);
  }

  void dismissRaceOverlay() {
    if (!showRaceOverlay) return;
    setState(() => showRaceOverlay = false);
  }

  // ────────────────────────────────────────────────────────
  // STREAK MULTIPLIER TEXT
  // ────────────────────────────────────────────────────────

  String streakMultiplierText(int streak) {
    if (streak >= 4) return '3';
    if (streak == 3) return '2';
    return '1.5';
  }

  // ────────────────────────────────────────────────────────
  // CHECK & FORCE CLOSE QUIZ
  // ────────────────────────────────────────────────────────

  /// Cek apakah semua pemain aktif sudah jawab. Jika ya, tutup sesi.
  Future<void> _checkAndCloseQuiz() async {
    final id = activeQuiz?['id'];
    if (!mounted ||
        _presenceLeaving ||
        !isHost ||
        id is! int ||
        activeQuiz?['status'] != 'open' ||
        submitting) {
      return;
    }
    try {
      final online = await _sb.rpc(
        'get_online_players',
        params: {'p_room_code': roomCode},
      );
      if (mounted &&
          activeQuiz?['id'] == id &&
          everyoneAnswered(List<ArenaRow>.from(online), quizAnswers)) {
        await _closeSession(id);
      }
    } catch (_) {
      /* The timer still closes the round. */
    }
  }

  Future<void> _closeSession(int sessionId) async {
    if (!mounted ||
        _presenceLeaving ||
        !isHost ||
        _closingId == sessionId ||
        _postCloseHandledId == sessionId ||
        activeQuiz?['id'] != sessionId) {
      return;
    }
    _closingId = sessionId;
    final closedAt = DateTime.now().toUtc().toIso8601String();
    try {
      final changed = await _sb
          .from('quiz_sessions')
          .update({'status': 'closed', 'closed_at': closedAt})
          .eq('id', sessionId)
          .eq('status', 'open')
          .select('id')
          .maybeSingle();
      if (!mounted || activeQuiz?['id'] != sessionId) return;
      if (changed == null) {
        _closingId = null;
        await loadActiveQuiz();
        return;
      }
      _postCloseHandledId = sessionId;
      _quizTimer?.cancel();
    } catch (_) {
      if (mounted && activeQuiz?['id'] == sessionId) {
        _closingId = null;
        await loadActiveQuiz();
        if (mounted &&
            activeQuiz?['id'] == sessionId &&
            activeQuiz?['status'] == 'open') {
          _quizTimer?.cancel();
          _quizTimer = Timer(const Duration(seconds: 3), () {
            if (mounted) _closeSession(sessionId);
          });
        }
      }
      return;
    } finally {
      if (_closingId == sessionId) _closingId = null;
    }

    // Update status lokal ke closed
    if (activeQuiz != null) {
      final updated = Map<String, dynamic>.from(activeQuiz!);
      updated['status'] = 'closed';
      updated['closed_at'] = closedAt;
      setState(() => activeQuiz = updated);
    }

    // Load jawaban final
    await _loadAnswersForSession(sessionId);
    if (!mounted || activeQuiz?['id'] != sessionId) return;

    // ── Trigger race overlay untuk pemain yang MENUTUP sesi ini ────
    // Pemain lain akan mendapat race overlay via loadActiveQuiz() yang
    // dipanggil oleh realtime subscription saat status berubah ke 'closed'.
    if (isTournamentMode && _raceOverlayShownForSessionId != sessionId) {
      _raceOverlayShownForSessionId = sessionId; // set sinkron sebelum delay
      // Delay kecil agar animasi feedback answer selesai dulu
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted && activeQuiz?['id'] == sessionId) triggerRaceOverlay();
      });
    }

    // Kirim ringkasan hasil ke chat (idempoten — guard di dalam method)
    unawaited(_sendResultMessage());
    GameFeatureService.setPresenceStatus(
      roomCode: roomCode,
      userId: currentUserId,
      playerName: userName,
      status: 'online',
    );
    if (!mounted) return;

    _runPostClose();
  }

  // ────────────────────────────────────────────────────────
  // GENERATE SOAL (Gemini API) — Batch Mode
  // ────────────────────────────────────────────────────────

  /// Entry point utama. [count] = jumlah soal yang diminta (default 1).
  /// Soal di-generate dalam batch maks 5, sisanya antri.
  /// Saat sesi tutup, soal berikutnya dari antrian langsung di-insert.
  Future<void> getQuizQuestion({
    bool fromTournament = false,
    int count = 1,
  }) async {
    // Jika ada antrian dan tinggal ambil dari sana (tidak perlu generate lagi)
    if (_questionQueue.isNotEmpty && !fromTournament) {
      await _insertNextFromQueue();
      return;
    }
    await generateAndQueueQuestions(
      count: count,
      fromTournament: fromTournament,
    );
  }

  /// Generate soal sebanyak [count] dalam batch maks 5, lalu mainkan satu per satu.
  Future<void> generateAndQueueQuestions({
    required int count,
    bool fromTournament = false,
  }) async {
    if (!isHost || !presenceConfirmed || _presenceLeaving || isBotProcessing) {
      return;
    }
    isBotProcessing = true;

    // Bersihkan antrian lama jika ini request baru dari user (bukan turnamen)
    if (!fromTournament) {
      _queueVersion++;
      _questionQueue.clear();
      _pendingCount = 0;
    }

    try {
      if (activeQuiz != null && activeQuiz!['status'] == 'open') {
        if (!fromTournament) {
          showSnackFromController('⏳ Tunggu kuis saat ini selesai dulu!');
        }
        return;
      }

      if (isTournamentMode && fromTournament) {
        if (tournamentCurrent >= tournamentTotal) {
          if (!_tournamentEndCalled) {
            _tournamentEndCalled = true;
            onTournamentEnd();
          }
          return;
        }
      }

      // Hitung batch pertama (maks 5) dan sisa yang akan di-generate kemudian
      final firstBatch = count.clamp(1, 5);
      final remaining = count - firstBatch;

      if (mounted) {
        setState(() {
          isLoadingBot = true;
          _pendingCount = remaining; // soal yang belum di-generate
        });
      }

      final batchLabel = fromTournament
          ? '🏆 Menyiapkan $count soal turnamen $selectedCategoryLabel · $selectedDifficultyLabel...'
          : firstBatch > 1
          ? '🎲 Menyiapkan $firstBatch soal $selectedCategoryLabel · $selectedDifficultyLabel...'
          : '🎲 Menyiapkan soal $selectedCategoryLabel · $selectedDifficultyLabel...';

      await _sb.from('messages').insert({
        'room_code': roomCode,
        'sender': 'Bot Kuis (AI)',
        'sender_id': 'bot',
        'text': batchLabel,
        'is_bot': true,
      });

      // ── Generate batch pertama ────────────────────────────
      final questions = await _callGeminiBatch(firstBatch);

      if (!mounted ||
          _presenceLeaving ||
          (fromTournament && !isTournamentMode)) {
        return;
      }
      if (questions.isEmpty) {
        throw Exception('Semua model & API key gagal. Cek koneksi/quota.');
      }

      // Soal pertama langsung di-insert, sisanya masuk antrian
      final first = questions.first;
      final queued = questions.skip(1).toList();

      if (mounted) {
        setState(() {
          _questionQueue.addAll(queued);
          isLoadingBot = false;
        });
      }

      await _sb.from('quiz_sessions').insert({
        'room_code': roomCode,
        'question': first['question'],
        'options': Map<String, String>.from(first['options'] as Map),
        'correct_key': (first['correct_key'] as String).toUpperCase().trim(),
        'difficulty': selectedDifficultyKey,
      });
      if (mounted && fromTournament && isTournamentMode) {
        tournamentCurrent = tournamentCurrent + 1;
      }
      // The host also fetches the inserted session when realtime is delayed.
      await loadActiveQuiz();

      // Jika masih ada sisa yang belum di-generate, jadwalkan generate berikutnya
      // SETELAH soal pertama mulai (async, tidak blocking)
      if (remaining > 0) {
        _scheduleNextBatch(remaining);
      }
    } catch (e) {
      debugPrint('generateAndQueueQuestions error: $e');
      if (mounted) {
        setState(() {
          isLoadingBot = false;
          _pendingCount = 0;
        });
        _queueVersion++;
        _questionQueue.clear();
        showSnackFromController(
          'Soal gagal dibuat. Periksa koneksi atau kuota AI.',
        );
        if (isTournamentMode) isTournamentMode = false;
      }
    } finally {
      isBotProcessing = false;
    }
  }

  /// Generate batch berikutnya di background (tidak blocking soal yang sedang berjalan).
  Future<void> _scheduleNextBatch(int remaining) async {
    final version = _queueVersion;
    // Tunggu sebentar agar soal pertama sudah di-subscribe oleh realtime
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;

    int left = remaining;
    while (left > 0) {
      if (!mounted || _presenceLeaving || version != _queueVersion) return;
      final batchSize = left.clamp(1, 5);
      left -= batchSize;

      try {
        final questions = await _callGeminiBatch(batchSize);
        if (!mounted || _presenceLeaving || version != _queueVersion) return;
        if (questions.isNotEmpty) {
          setState(() {
            _questionQueue.addAll(questions);
            _pendingCount = left; // update sisa yang belum di-generate
          });
          debugPrint(
            'Queue: +${questions.length} soal (antrian=${_questionQueue.length}, pending=$left)',
          );
        }
      } catch (e) {
        debugPrint('_scheduleNextBatch error: $e');
        // Lanjutkan batch berikutnya meski satu batch gagal
      }

      // Jeda antar batch agar tidak hammering API
      if (left > 0) await Future.delayed(const Duration(seconds: 2));
    }

    if (mounted && version == _queueVersion) setState(() => _pendingCount = 0);
  }

  /// Panggil Gemini untuk generate [n] soal sekaligus. Return list of parsed maps.
  Future<List<Map<String, dynamic>>> _callGeminiBatch(int n) =>
      QuizAiService(_sb).generate(
        roomCode: roomCode,
        category: selectedCategory,
        difficultyKey: selectedDifficultyKey,
        count: n,
      );

  /// Ambil soal berikutnya dari antrian dan insert ke DB.
  /// [fromTournament] = true → naikkan tournamentCurrent seperti getQuizQuestion.
  Future<void> _insertNextFromQueue({bool fromTournament = false}) async {
    if (_questionQueue.isEmpty) return;
    if (!isHost || !presenceConfirmed || _presenceLeaving || isBotProcessing) {
      return;
    }
    isBotProcessing = true;

    try {
      if (activeQuiz != null && activeQuiz!['status'] == 'open') return;

      // Naikkan counter turnamen (sama seperti di generateAndQueueQuestions)
      if (fromTournament && isTournamentMode) {
        if (tournamentCurrent >= tournamentTotal) {
          if (!_tournamentEndCalled) {
            _tournamentEndCalled = true;
            onTournamentEnd();
          }
          return;
        }
      }

      final next = _questionQueue.removeAt(0);
      if (mounted) setState(() {}); // update queuedCount di UI

      await _sb.from('quiz_sessions').insert({
        'room_code': roomCode,
        'question': next['question'],
        'options': Map<String, String>.from(next['options'] as Map),
        'correct_key': (next['correct_key'] as String).toUpperCase().trim(),
        'difficulty': selectedDifficultyKey,
      });
      if (mounted && fromTournament && isTournamentMode) {
        tournamentCurrent = tournamentCurrent + 1;
      }
      // The host also fetches the inserted session when realtime is delayed.
      await loadActiveQuiz();

      debugPrint(
        'Queue: insert dari antrian (sisa=${_questionQueue.length}, fromTournament=$fromTournament)',
      );
    } catch (e) {
      debugPrint('_insertNextFromQueue error: $e');
      showSnackFromController('❌ Gagal muat soal berikutnya: $e');
      // Fallback: jika insert gagal dan ini mode turnamen, retry via generate
      if (fromTournament && isTournamentMode && mounted) {
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            isBotProcessing = false;
            getQuizQuestion(fromTournament: true);
          }
        });
        return;
      }
    } finally {
      isBotProcessing = false;
    }
  }

  /// Hapus seluruh antrian soal (dipanggil jika host ingin berhenti).
  void clearQueue() {
    if (mounted) {
      setState(() {
        _queueVersion++;
        _questionQueue.clear();
        _pendingCount = 0;
      });
    }
    showSnackFromController('🗑️ Antrian soal dikosongkan.');
  }

  // ── Scroll & snack (override di state) ──────────────────
  void onScrollToBottom() {}
  void showSnackFromController(String msg) {}
}
