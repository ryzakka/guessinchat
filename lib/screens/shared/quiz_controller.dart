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
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/config/api_config.dart';
import 'package:guessinchat/widgets/quiz_effects_overlay.dart';
import 'quiz_constants.dart';
import 'game_feature_service.dart';

mixin QuizControllerMixin<T extends StatefulWidget> on State<T> {
  // ── TickerProvider: dipasok oleh state yang pakai TickerProviderStateMixin
  TickerProvider get _vsync => this as TickerProvider;

  // ── Harus di-override oleh host state ────────────────────
  String get roomCode;
  String get userName;
  String get currentUserId;
  bool get isTournamentMode;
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
  bool hasAnswered = false;
  String? myChosenKey;
  int secondsLeft = 30;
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
  int? _lastClosedSessionId;
  // Guard: true saat pertama kali loadActiveQuiz() dipanggil (saat join room)
  bool _isFirstLoad = true;

  // Waktu saat user join room — digunakan untuk mengabaikan sesi lama
  late final DateTime _joinedAt;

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
    _joinedAt = DateTime.now().toUtc();
    // Panel slide dari bawah
    panelAnim = AnimationController(
        vsync: _vsync, duration: const Duration(milliseconds: 320));
    panelSlide = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(parent: panelAnim, curve: Curves.easeOutCubic));

    // Shake opsi salah
    shakeAnim = AnimationController(
        vsync: _vsync, duration: const Duration(milliseconds: 400));
    shakeOffset = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: shakeAnim, curve: Curves.elasticIn));

    // Timer shake 5 detik terakhir
    timerShakeAnim = AnimationController(
        vsync: _vsync, duration: const Duration(milliseconds: 300));
    timerShakeOffset = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: timerShakeAnim, curve: Curves.elasticIn));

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
      await _sb.rpc('leave_room_presence', params: {
        'p_room_code': roomCode,
        'p_user_id': currentUserId.isNotEmpty ? currentUserId : null,
        'p_player_name': currentUserId.isEmpty ? userName : null,
      });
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

  void _startPresence() {
    _presenceLeaving = false;
    _upsertPresence();
    _presenceTimer =
        Timer.periodic(const Duration(seconds: 15), (_) => _upsertPresence());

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
    if (_presenceLeaving) return;
    try {
      await _sb.rpc('upsert_presence', params: {
        'p_room_code': roomCode,
        'p_player_name': userName,
        'p_user_id': currentUserId.isNotEmpty ? currentUserId : null,
        'p_role': 'player',
        'p_status': 'online',
      });
    } catch (e) {
      debugPrint('Presence error: $e');
    }
  }

  Future<void> loadOnlinePlayers() async {
    try {
      final result = await _sb
          .rpc('get_online_players', params: {'p_room_code': roomCode});
      if (mounted) {
        setState(() {
          onlinePlayers = (result as List)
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

  void _subscribeQuizRealtime() {
    _quizChannel = _sb
        .channel('quiz_$roomCode')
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
      callback: (_) => loadQuizAnswers(),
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

      // ── Abaikan sesi CLOSED yang sudah lama sebelum user join ─
      // Toleransi 10 detik untuk clock-skew server vs klien.
      // Sesi OPEN tidak pernah diabaikan agar panel selalu muncul.
      final String? createdAtStr = data['created_at'] as String?;
      if (createdAtStr != null && status == 'closed') {
        final createdAt = DateTime.tryParse(createdAtStr)?.toUtc();
        if (createdAt != null &&
            createdAt.isBefore(_joinedAt.subtract(const Duration(seconds: 10)))) {
          // Sesi ini sudah ditutup sebelum kita join — abaikan
          _dismissPanel();
          return;
        }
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
        if (!mounted) return;

        // Trigger race overlay untuk SEMUA pemain
        if (isTournamentMode && _raceOverlayShownForSessionId != incomingId) {
          _raceOverlayShownForSessionId = incomingId; // set sinkron sebelum delay
          // Delay kecil agar overlay muncul setelah feedback panel terlihat
          Future.delayed(const Duration(milliseconds: 600), () {
            if (mounted) triggerRaceOverlay();
          });
        }

        if (_postCloseHandledId != incomingId) {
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
        hasAnswered = false;
        myChosenKey = null;
        quizAnswers = [];
        // JANGAN reset showRaceOverlay — overlay non-host mungkin sedang
        // dalam delayed 600ms sebelum muncul. Biarkan dismiss via _runPostClose.
      });

      if (isTournamentMode) snapshotScoresBeforeRound();

      if (!panelAnim.isDismissed) await panelAnim.reverse();
      if (!mounted) return;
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
      final diffLabel = kDifficulties.firstWhere(
            (d) => d.$3 == diffKey,
        orElse: () => kDifficulties[0],
      ).$1;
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
        'question':        question,
        'correct_key':     correctKey,
        'correct_text':    correctText,
        'category':        catLabel,
        'difficulty':      diffLabel,
        'difficulty_key':  diffKey,
        'correct_players': correctPlayers,
        'wrong_players':   wrongPlayers,
      });

      await _sb.from('messages').insert({
        'room_code': roomCode,
        'sender':    'Bot Kuis (AI)',
        'sender_id': 'bot',
        'text':      '📊RESULT:$payload',
        'is_bot':    true,
      });

      final commentary = GameFeatureService.commentaryFromResultPayload(payload);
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
      if (sessionId != null) {
        _emitRoomEvent('tournament_race', {'session_id': sessionId})
            .catchError((e) => debugPrint('RACE event error: $e'));
      }

      Future.delayed(const Duration(seconds: 5), () {
        if (!mounted) return;
        _tournamentNextScheduled = false;
        if (showRaceOverlay) dismissRaceOverlay();
        // Tutup panel dulu, baru panggil soal berikutnya
        panelAnim.reverse().then((_) {
          if (!mounted) return;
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
      if (isTournamentMode && tournamentCurrent >= tournamentTotal) {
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
    _panelCloseTimer = Timer(const Duration(seconds: 5), () async {
      if (!mounted) return;
      await panelAnim.reverse();
      if (!mounted) return;
      setState(() {
        activeQuiz   = null;
        hasAnswered  = false;
        myChosenKey  = null;
        quizAnswers  = [];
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
    _tournamentNextScheduled = false; // reset agar soal berikutnya bisa dijadwalkan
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
    try {
      final answers = await _sb
          .from('quiz_answers')
          .select()
          .eq('session_id', sessionId);
      if (!mounted) return;
      final list = List<Map<String, dynamic>>.from(answers as List);
      // Prioritaskan pencocokan user_id agar tidak salah detect pemain
      // lain yang kebetulan punya nama sama (misalnya dua guest bernama sama).
      final mine = list.firstWhere(
            (a) => currentUserId.isNotEmpty
            ? a['user_id'] == currentUserId
            : a['player_name'] == userName,
        orElse: () => <String, dynamic>{},
      );
      setState(() {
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
    if (!mounted) return;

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
    setState(() => secondsLeft = 30);
    _quizTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() => secondsLeft--);
      if (secondsLeft <= 5 && secondsLeft > 0) {
        timerShakeAnim.forward(from: 0);
      }
      if (secondsLeft <= 0) {
        t.cancel();
        _onTimerExpired();
      }
    });
  }

  Future<void> _onTimerExpired() async {
    final quiz = activeQuiz;
    if (quiz == null) return;
    final rawId = quiz['id'];
    final sessionId = rawId is int ? rawId : int.tryParse('$rawId');
    if (sessionId == null) return;
    await _closeSession(sessionId);
  }

  // ────────────────────────────────────────────────────────
  // SUBMIT JAWABAN
  // ────────────────────────────────────────────────────────

  Future<void> submitAnswer(String chosenKey) async {
    final quiz = activeQuiz;
    if (quiz == null || hasAnswered) return;

    final rawSessionId = quiz['id'];
    final sessionId = rawSessionId is int ? rawSessionId : int.tryParse('$rawSessionId');
    if (sessionId == null) return;

    GameFeatureService.setPresenceStatus(
      roomCode: roomCode,
      userId: currentUserId,
      playerName: userName,
      status: 'answering',
    );

    // Guard server-side friendly: cek apakah user ini sudah pernah menjawab.
    // Unique index di DB tetap menjadi pagar terakhir untuk race condition.
    try {
      var existingQuery = _sb
          .from('quiz_answers')
          .select('id, chosen_key')
          .eq('session_id', sessionId);
      final existing = currentUserId.isNotEmpty
          ? await existingQuery.eq('user_id', currentUserId).maybeSingle()
          : await existingQuery.eq('player_name', userName).maybeSingle();
      if (existing != null) {
        if (!mounted) return;
        setState(() {
          hasAnswered = true;
          myChosenKey = existing['chosen_key'] as String?;
        });
        return;
      }
    } catch (e) {
      debugPrint('Cek jawaban existing gagal: $e');
    }

    final correctKey = quiz['correct_key'] as String;
    final isCorrect = chosenKey == correctKey;

    setState(() {
      hasAnswered = true;
      myChosenKey = chosenKey;
    });

    // Streak
    if (isCorrect) {
      currentStreak++;
    } else {
      currentStreak = 0;
    }

    // ── Efek visual — satu event ke QuizEffectsOverlay ───────
    if (isCorrect) {
      final String diffKeyEarly =
      (quiz['difficulty'] as String? ?? 'mudah').toLowerCase();
      final int baseEarly = kDifficultyPoints[diffKeyEarly] ?? 1;
      final double multEarly = currentStreak >= 4
          ? 3.0
          : currentStreak == 3
          ? 2.0
          : currentStreak == 2
          ? 1.5
          : 1.0;
      final int pointEarly = (baseEarly * multEarly).ceil();

      final String? streakLabel = currentStreak >= 2
          ? (currentStreak >= 7
          ? '🔥 UNSTOPPABLE! ×${streakMultiplierText(currentStreak)}'
          : currentStreak >= 5
          ? '⚡ ON FIRE! ×${streakMultiplierText(currentStreak)}'
          : currentStreak == 4
          ? '💥 QUAD! ×${streakMultiplierText(currentStreak)}'
          : currentStreak == 3
          ? '💥 TRIPLE! ×${streakMultiplierText(currentStreak)}'
          : '✨ STREAK ×${streakMultiplierText(currentStreak)}')
          : null;

      // Satu setState — QuizEffectsOverlay mengelola semua timing internal
      setState(() {
        quizEffectEvent = QuizEffectEvent(
          isCorrect: true,
          points: pointEarly,
          streak: currentStreak,
          diffKey: diffKeyEarly,
          streakLabel: streakLabel,
        );
      });
    } else {
      setState(() {
        doShake = true;
        quizEffectEvent = QuizEffectEvent(
          isCorrect: false,
          points: 0,
          streak: 0,
          diffKey: (quiz['difficulty'] as String? ?? 'mudah').toLowerCase(),
        );
      });
      shakeAnim.forward(from: 0).then((_) {
        if (mounted) setState(() => doShake = false);
      });
      // Race overlay dipicu dari _closeSession / loadActiveQuiz
    }


    try {
      await _sb.from('quiz_answers').insert({
        'session_id': sessionId,
        'room_code': roomCode,
        'player_name': userName,
        'chosen_key': chosenKey,
        'is_correct': isCorrect,
        if (currentUserId.isNotEmpty) 'user_id': currentUserId,
      });

      GameFeatureService.setPresenceStatus(
        roomCode: roomCode,
        userId: currentUserId,
        playerName: userName,
        status: 'answered',
      );

      // Hitung poin (di luar blok agar bisa dipakai untuk update profil juga)
      final String diffKey =
      (activeQuiz?['difficulty'] as String? ?? 'mudah').toLowerCase();
      final int basePoint = kDifficultyPoints[diffKey] ?? 1;
      final double multiplier = currentStreak >= 4 ? 3.0
          : currentStreak == 3 ? 2.0
          : currentStreak == 2 ? 1.5
          : 1.0;
      final int point = isCorrect ? (basePoint * multiplier).ceil() : 0;

      // Upsert skor room (selalu dipanggil agar baris ada di leaderboard room)
      await _sb.rpc('upsert_score', params: {
        'p_room_code':   roomCode,
        'p_player_name': userName,
        'p_add_score':   point,
        if (currentUserId.isNotEmpty) 'p_user_id': currentUserId,
      });

      if (isCorrect) {
        // Catat skor turnamen
        if (isTournamentMode) {
          onTournamentScoreUpdate(point);
        }
      }

      // Update statistik global profil (total_correct, total_answered, total_score)
      // total_score di profil adalah akumulasi dari semua room, tidak terpengaruh reset room
      if (currentUserId.isNotEmpty) {
        _sb.rpc('update_player_stats', params: {
          'p_user_id':    currentUserId,
          'p_is_correct': isCorrect,
          'p_score':      point,
        }).catchError((e) => debugPrint('update_player_stats gagal: $e'));

        if (isCorrect && currentStreak >= 5) {
          GameFeatureService.awardMomentBadge(
            userId: currentUserId,
            playerName: userName,
            roomCode: roomCode,
            badgeKey: 'streak_master',
            badgeLabel: '🔥 Streak Master',
            payload: {'streak': currentStreak},
          );
        }
        if (!isCorrect && currentStreak == 0) {
          // Shield/power-up logic can consume this badge later; for now this is a safe moment hook.
        }
      }

      // Cek apakah semua pemain sudah menjawab → tutup kuis
      await _checkAndCloseQuiz();

    } catch (e) {
      debugPrint('Submit answer error: $e');
    }
  }

  /// Override untuk mencatat poin ke map turnamen di state induk
  void onTournamentScoreUpdate(int point) {}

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
    final quiz = activeQuiz;
    if (quiz == null || quiz['status'] != 'open') return;

    final rawId = quiz['id'];
    final sessionId = rawId is int ? rawId : int.tryParse('$rawId');
    if (sessionId == null) return;

    // Sudah ditangani — jangan proses lagi
    if (_postCloseHandledId == sessionId) return;

    try {
      // Ambil jumlah jawaban yang sudah masuk untuk sesi ini
      final answerRows = await _sb
          .from('quiz_answers')
          .select('id')
          .eq('session_id', sessionId);
      final int answered = (answerRows as List).length;

      // Gunakan onlinePlayers sebagai jumlah pemain aktif (lebih reliable).
      // Fallback ke count_active_players jika onlinePlayers belum tersedia.
      int activePlayers = onlinePlayers.isNotEmpty ? onlinePlayers.length : 0;
      if (activePlayers <= 0) {
        try {
          final countResult = await _sb
              .rpc('count_active_players', params: {'p_room_code': roomCode});
          activePlayers =
          countResult is int ? countResult : (int.tryParse('$countResult') ?? 1);
        } catch (_) {
          activePlayers = 1;
        }
      }
      if (activePlayers <= 0) return;

      // Jangan tutup sesi jika jawaban masuk lebih banyak dari pemain yang
      // terdeteksi online — bisa terjadi saat pemain baru join di tengah jalan
      // tapi presence-nya belum ter-update. Dalam kasus ini, pakai jumlah
      // jawaban yang masuk sebagai batas minimum untuk close.
      final effectivePlayers = answered > activePlayers ? answered : activePlayers;

      debugPrint('checkClose: answered=$answered / activePlayers=$activePlayers / effective=$effectivePlayers (onlinePlayers=${onlinePlayers.length})');

      if (answered >= effectivePlayers) {
        await _closeSession(sessionId);
      }
    } catch (e) {
      debugPrint('Gagal cek close: $e');
    }
  }

  /// Titik tunggal untuk menutup sesi: tandai idempoten, RPC, update lokal, post-close.
  Future<void> _closeSession(int sessionId) async {
    // Guard idempoten — set dulu sebelum await agar tidak ada double call
    if (_postCloseHandledId == sessionId) return;
    _postCloseHandledId = sessionId;
    _quizTimer?.cancel();

    // Tutup di DB (best-effort — jika gagal, local state tetap closed)
    try {
      if (_lastClosedSessionId != sessionId) {
        _lastClosedSessionId = sessionId;
        // Gunakan UPDATE langsung — tidak butuh constraint ON CONFLICT
        await _sb
            .from('quiz_sessions')
            .update({'status': 'closed', 'closed_at': DateTime.now().toUtc().toIso8601String()})
            .eq('id', sessionId)
            .eq('status', 'open'); // hanya update jika masih open
        debugPrint('quiz_session closed: $sessionId');
      }
    } catch (e) {
      debugPrint('Gagal tutup sesi di DB: $e');
    }

    if (!mounted) return;

    // Update status lokal ke closed
    if (activeQuiz != null) {
      final updated = Map<String, dynamic>.from(activeQuiz!);
      updated['status'] = 'closed';
      setState(() => activeQuiz = updated);
    }

    // Load jawaban final
    await _loadAnswersForSession(sessionId);
    if (!mounted) return;

    // ── Trigger race overlay untuk pemain yang MENUTUP sesi ini ────
    // Pemain lain akan mendapat race overlay via loadActiveQuiz() yang
    // dipanggil oleh realtime subscription saat status berubah ke 'closed'.
    if (isTournamentMode && _raceOverlayShownForSessionId != sessionId) {
      _raceOverlayShownForSessionId = sessionId; // set sinkron sebelum delay
      // Delay kecil agar animasi feedback answer selesai dulu
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) triggerRaceOverlay();
      });
    }

    // Kirim ringkasan hasil ke chat (idempoten — guard di dalam method)
    await _sendResultMessage();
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
  Future<void> getQuizQuestion({bool fromTournament = false, int count = 1}) async {
    // Jika ada antrian dan tinggal ambil dari sana (tidak perlu generate lagi)
    if (_questionQueue.isNotEmpty && !fromTournament) {
      await _insertNextFromQueue();
      return;
    }
    await generateAndQueueQuestions(count: count, fromTournament: fromTournament);
  }

  /// Generate soal sebanyak [count] dalam batch maks 5, lalu mainkan satu per satu.
  Future<void> generateAndQueueQuestions({
    required int count,
    bool fromTournament = false,
  }) async {
    if (isBotProcessing) return;
    isBotProcessing = true;
    bool retryScheduled = false;

    // Bersihkan antrian lama jika ini request baru dari user (bukan turnamen)
    if (!fromTournament) {
      _questionQueue.clear();
      _pendingCount = 0;
    }

    try {
      if (activeQuiz != null && activeQuiz!['status'] == 'open') {
        if (!fromTournament) showSnackFromController('⏳ Tunggu kuis saat ini selesai dulu!');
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
        setState(() => tournamentCurrent = tournamentCurrent + 1);
      }

      // Hitung batch pertama (maks 5) dan sisa yang akan di-generate kemudian
      final firstBatch = count.clamp(1, 5);
      final remaining  = count - firstBatch;

      if (mounted) setState(() {
        isLoadingBot = true;
        _pendingCount = remaining; // soal yang belum di-generate
      });

      final batchLabel = fromTournament
          ? '🏆 Menyiapkan ${count} soal turnamen $selectedCategoryLabel · $selectedDifficultyLabel...'
          : firstBatch > 1
          ? '🎲 Menyiapkan $firstBatch soal $selectedCategoryLabel · $selectedDifficultyLabel...'
          : '🎲 Menyiapkan soal $selectedCategoryLabel · $selectedDifficultyLabel...';

      await _sb.from('messages').insert({
        'room_code': roomCode,
        'sender':    'Bot Kuis (AI)',
        'sender_id': 'bot',
        'text':      batchLabel,
        'is_bot':    true,
      });

      // ── Generate batch pertama ────────────────────────────
      final questions = await _callGeminiBatch(firstBatch);

      if (questions.isEmpty) {
        throw Exception('Semua model & API key gagal. Cek koneksi/quota.');
      }

      // Soal pertama langsung di-insert, sisanya masuk antrian
      final first = questions.first;
      final queued = questions.skip(1).toList();

      if (mounted) setState(() {
        _questionQueue.addAll(queued);
        isLoadingBot = false;
      });

      await _sb.from('quiz_sessions').insert({
        'room_code':   roomCode,
        'question':    first['question'],
        'options':     Map<String, String>.from(first['options'] as Map),
        'correct_key': (first['correct_key'] as String).toUpperCase().trim(),
        'difficulty':  selectedDifficultyKey,
      });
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
        setState(() { isLoadingBot = false; _pendingCount = 0; });
        showSnackFromController('❌ Gagal buat soal: $e');
        if (isTournamentMode) {
          retryScheduled = true;
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              isBotProcessing = false;
              getQuizQuestion(fromTournament: fromTournament);
            }
          });
        }
      }
    } finally {
      if (!retryScheduled) isBotProcessing = false;
    }
  }

  /// Generate batch berikutnya di background (tidak blocking soal yang sedang berjalan).
  Future<void> _scheduleNextBatch(int remaining) async {
    // Tunggu sebentar agar soal pertama sudah di-subscribe oleh realtime
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;

    int left = remaining;
    while (left > 0) {
      final batchSize = left.clamp(1, 5);
      left -= batchSize;

      try {
        final questions = await _callGeminiBatch(batchSize);
        if (questions.isNotEmpty && mounted) {
          setState(() {
            _questionQueue.addAll(questions);
            _pendingCount = left; // update sisa yang belum di-generate
          });
          debugPrint('Queue: +${questions.length} soal (antrian=${_questionQueue.length}, pending=$left)');
        }
      } catch (e) {
        debugPrint('_scheduleNextBatch error: $e');
        // Lanjutkan batch berikutnya meski satu batch gagal
      }

      // Jeda antar batch agar tidak hammering API
      if (left > 0) await Future.delayed(const Duration(seconds: 2));
    }

    if (mounted) setState(() => _pendingCount = 0);
  }

  /// Panggil Gemini untuk generate [n] soal sekaligus. Return list of parsed maps.
  Future<List<Map<String, dynamic>>> _callGeminiBatch(int n) async {
    final prompt = n == 1
        ? '''
Kamu adalah pembuat soal kuis seru untuk game multiplayer.
Buat 1 soal trivia pilihan ganda dalam bahasa Indonesia.
Kategori: $selectedCategory
Tingkat kesulitan: $selectedDifficulty

PENTING: Balas HANYA dengan JSON murni (object tunggal, bukan array).
Format:
{
  "question": "Pertanyaannya?",
  "options": {"A": "...", "B": "...", "C": "...", "D": "..."},
  "correct_key": "B"
}'''
        : '''
Kamu adalah pembuat soal kuis seru untuk game multiplayer.
Buat tepat $n soal trivia pilihan ganda BERBEDA dalam bahasa Indonesia.
Kategori: $selectedCategory
Tingkat kesulitan: $selectedDifficulty

PENTING: Balas HANYA dengan JSON array murni tanpa markdown, tanpa backtick, tanpa komentar.
Format persis seperti ini (array berisi $n objek):
[
  {
    "question": "Pertanyaan 1?",
    "options": {"A": "...", "B": "...", "C": "...", "D": "..."},
    "correct_key": "A"
  },
  {
    "question": "Pertanyaan 2?",
    "options": {"A": "...", "B": "...", "C": "...", "D": "..."},
    "correct_key": "C"
  }
]''';

    const geminiModels = [
      'gemini-2.0-flash',
      'gemini-2.5-flash-lite',
      'gemini-2.5-flash',
    ];

    String rawJson = '';
    outer:
    for (final model in geminiModels) {
      for (final apiKey in ApiConfig.geminiApiKeys) {
        if (apiKey.trim().isEmpty || apiKey.startsWith('MASUKKAN_')) continue;
        try {
          final response = await http.post(
            Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              "contents": [{"parts": [{"text": prompt}]}],
              "generationConfig": {"temperature": 0.9, "responseMimeType": "application/json"},
            }),
          );
          debugPrint('Gemini batch[$n] [$model] status=${response.statusCode}');
          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            rawJson = (data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?) ?? '';
            if (rawJson.isNotEmpty) break outer;
          }
        } catch (e) {
          debugPrint('Gemini [$model] exception: $e');
        }
      }
    }

    if (rawJson.isEmpty) return [];

    rawJson = rawJson.replaceAll(RegExp(r'```json|```'), '').trim();

    try {
      if (n == 1) {
        // Response adalah object tunggal
        final obj = jsonDecode(rawJson) as Map<String, dynamic>;
        return [obj];
      } else {
        // Response bisa array atau object tunggal (fallback)
        final decoded = jsonDecode(rawJson);
        if (decoded is List) {
          return decoded.cast<Map<String, dynamic>>();
        } else if (decoded is Map<String, dynamic>) {
          // Model kadang kirim object tunggal meski diminta array — wrap jadi list
          return [decoded];
        }
      }
    } catch (e) {
      debugPrint('Parse JSON error: $e\nraw: $rawJson');
    }

    return [];
  }

  /// Ambil soal berikutnya dari antrian dan insert ke DB.
  /// [fromTournament] = true → naikkan tournamentCurrent seperti getQuizQuestion.
  Future<void> _insertNextFromQueue({bool fromTournament = false}) async {
    if (_questionQueue.isEmpty) return;
    if (isBotProcessing) return;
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
        setState(() => tournamentCurrent = tournamentCurrent + 1);
      }

      final next = _questionQueue.removeAt(0);
      if (mounted) setState(() {}); // update queuedCount di UI

      await _sb.from('quiz_sessions').insert({
        'room_code':   roomCode,
        'question':    next['question'],
        'options':     Map<String, String>.from(next['options'] as Map),
        'correct_key': (next['correct_key'] as String).toUpperCase().trim(),
        'difficulty':  selectedDifficultyKey,
      });
      // The host also fetches the inserted session when realtime is delayed.
      await loadActiveQuiz();

      debugPrint('Queue: insert dari antrian (sisa=${_questionQueue.length}, fromTournament=$fromTournament)');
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
    if (mounted) setState(() {
      _questionQueue.clear();
      _pendingCount = 0;
    });
    showSnackFromController('🗑️ Antrian soal dikosongkan.');
  }

  // ── Scroll & snack (override di state) ──────────────────
  void onScrollToBottom() {}
  void showSnackFromController(String msg) {}
}