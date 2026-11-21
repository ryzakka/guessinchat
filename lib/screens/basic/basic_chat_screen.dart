// lib/screens/basic/basic_chat_screen.dart
//
// ╔══════════════════════════════════════════════════════════╗
// ║  SUNNY QUIZ ARENA — Basic Chat Screen                    ║
// ║  Ruang biasa: chat + kuis tunggal (non-turnamen)         ║
// ╚══════════════════════════════════════════════════════════╝
//
// Tidak mengandung logika turnamen sama sekali.
// Untuk ruang turnamen, gunakan tournament/tournament_screen.dart.

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:guessinchat/widgets/responsive_pane_view.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/models/user_profile.dart';
import 'package:guessinchat/widgets/quiz_effects_overlay.dart';
import 'basic_chat_widgets.dart';
import 'basic_quiz_sheet.dart';
import '../shared/host_controls.dart';
import '../shared/player_profile_sheet.dart';
import '../shared/quiz_constants.dart';
import '../shared/quiz_controller.dart';
import '../shared/game_feature_service.dart';
import '../shared/quiz_setup_sheets.dart';
import '../shared/room_panel.dart';
import 'basic_screen_builders.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/screens/main/home_screen.dart';

const double _kDesktopBreakpoint = 960.0;

class BasicChatScreen extends StatefulWidget {
  final String userName;
  final String roomCode;
  final String roomName;
  final UserProfile? userProfile;
  final String roomIcon;
  final String roomColor;

  const BasicChatScreen({
    super.key,
    required this.userName,
    required this.roomCode,
    required this.roomName,
    this.userProfile,
    this.roomIcon = '🎮',
    this.roomColor = '#2B9AA1',
  });

  @override
  State<BasicChatScreen> createState() => BasicChatScreenState();
}

class BasicChatScreenState extends State<BasicChatScreen>
    with TickerProviderStateMixin, QuizControllerMixin, HostControlsMixin {
  // ── Controllers ─────────────────────────────────────────
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final _sb = Supabase.instance.client;

  late final String _currentUserId;
  late final Stream<List<Map<String, dynamic>>> _messagesStream;
  String _hostName = '';
  String _hostId = '';

  final Map<String, Map<String, String>> _playerProfiles = {};

  RealtimeChannel? _roomChannel;
  bool _nonHostBotLoading = false;
  bool _gamesCountedThisSession = false;
  bool _isLeavingRoom = false;

  // ── Message guards (hanya untuk kuis request) ───────────
  String? _lastShownRequestMsgId;

  // ── Join banner ──────────────────────────────────────────
  String? _joinBannerName;
  bool _joinBannerVisible = false;
  bool _joinBannerIsReturn = false;
  Timer? _joinBannerTimer;
  final Set<String> _knownPlayers = {};

  // ── Getters ──────────────────────────────────────────────
  String get hostName => _hostName;
  bool get isHost => _hostId.isNotEmpty
      ? _hostId == _currentUserId
      : _hostName == widget.userName; // fallback untuk room lama tanpa host_id
  bool get nonHostBotLoading => _nonHostBotLoading;
  Stream<List<Map<String, dynamic>>> get messagesStream => _messagesStream;
  ScrollController get scrollController => _scrollController;
  @override
  String get currentUserId => _currentUserId;

  void setNonHostBotLoading(bool v) => setState(() => _nonHostBotLoading = v);
  void scrollToBottom({bool force = false}) => _scrollToBottom(force: force);
  void showScoreboard() => _showRoomPanel(initialTab: 1);
  void showPlayersPanel() => _showRoomPanel(initialTab: 0);
  void showPlayerProfileFromChat(String name, String id) =>
      _showPlayerProfile(name, id);
  void handleQuizRequestMessage(String t, String msgId) =>
      _handleQuizRequestMessage(t, msgId);

  String? get joinBannerName => _joinBannerName;
  bool get joinBannerVisible => _joinBannerVisible;
  bool get joinBannerIsReturn => _joinBannerIsReturn;

  // ── QuizControllerMixin getters ──────────────────────────
  @override
  String get roomCode => widget.roomCode;
  @override
  String get userName => widget.userName;
  @override
  String get roomName => widget.roomName;
  String get roomIcon => widget.roomIcon;
  String get roomColor => widget.roomColor;

  // Ruang biasa tidak punya mode turnamen — selalu false/0
  @override
  bool get isTournamentMode => false;
  @override
  set isTournamentMode(bool v) {} // no-op
  @override
  int get tournamentTotal => 0;
  @override
  int get tournamentCurrent => 0;
  @override
  set tournamentCurrent(int v) {} // no-op
  bool get isTournamentRoom => false;

  @override
  void onTournamentNextQuestion() {} // tidak dipakai
  @override
  Future<void> onTournamentEnd() async {} // tidak dipakai

  // ── HostControlsMixin getters ────────────────────────────
  @override
  void onShowTournamentSetup() {} // no-op

  @override
  void showSnack(String msg) => _showSnack(msg);

  @override
  Color avatarColorForSender(String name) => _avatarColorForSender(name);

  @override
  String initialsFor(String name) => _initialsFor(name);

  // ── Lifecycle ────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _currentUserId = _sb.auth.currentUser?.id ?? '';

    _messagesStream = _sb
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('room_code', widget.roomCode)
        .order('created_at', ascending: true);

    initQuiz();
    GameFeatureService.logRoomVisit(
      roomCode: widget.roomCode,
      userId: _currentUserId,
      playerName: widget.userName,
      role: 'player',
    );
    GameFeatureService.grantDefaultPowerups(
      roomCode: widget.roomCode,
      userId: _currentUserId,
      playerName: widget.userName,
    );
    _loadHostName();
    _incrementTotalGames();
    _subscribeRoomHost();
    _loadPlayerProfiles();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _roomChannel?.unsubscribe();
    _joinBannerTimer?.cancel();
    disposeQuiz();
    super.dispose();
  }

  // ── Scroll ───────────────────────────────────────────────
  @override
  void onScrollToBottom() => _scrollToBottom();

  @override
  void showSnackFromController(String msg) => _showSnack(msg);

  @override
  Future<void> loadOnlinePlayers() async {
    final prev = Set<String>.from(onlinePlayers);
    await super.loadOnlinePlayers();
    _loadPlayerProfiles();

    if (_knownPlayers.isNotEmpty) {
      for (final name in onlinePlayers) {
        if (!prev.contains(name) && name != widget.userName) {
          _showJoinBanner(name, isReturn: _knownPlayers.contains(name));
          break;
        }
      }
    }
    _knownPlayers.addAll(onlinePlayers);
  }

  void _showJoinBanner(String name, {bool isReturn = false}) {
    _joinBannerTimer?.cancel();
    setState(() {
      _joinBannerName = name;
      _joinBannerIsReturn = isReturn;
      _joinBannerVisible = true;
    });
    _joinBannerTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _joinBannerVisible = false);
    });
  }


  /// Keluar dari room dengan membersihkan presence terlebih dahulu.
  /// Dipanggil oleh tombol back custom dan PopScope.
  Future<void> leaveRoomAndGoHome() async {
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

  // ── Host ─────────────────────────────────────────────────
  Future<void> _loadHostName() async {
    try {
      final data = await _sb
          .from('rooms')
          .select('host_name, host_id')
          .eq('code', widget.roomCode)
          .maybeSingle();
      if (mounted && data != null) {
        setState(() {
          _hostName = data['host_name'] as String? ?? '';
          _hostId = data['host_id'] as String? ?? '';
        });
      }
    } catch (e) {
      debugPrint('Gagal load host: $e');
    }
  }

  void _subscribeRoomHost() {
    _roomChannel = _sb
        .channel('basic_room_${widget.roomCode}')
        .onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public',
      table: 'rooms',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'code',
        value: widget.roomCode,
      ),
      callback: (_) => _loadHostName(),
    )
        .subscribe();
  }

  // ── Quiz request message handler ─────────────────────────
  void _handleQuizRequestMessage(String text, String msgId) {
    if (!isHost) return;
    if (_lastShownRequestMsgId == msgId) return;
    _lastShownRequestMsgId = msgId;
    try {
      final jsonStr = text.substring('🎯REQUEST:'.length);
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      final requester = data['requester'] as String? ?? 'Seseorang';
      final catLabel = data['category_label'] as String? ?? '';
      final diffLabel = data['difficulty_label'] as String? ?? '';
      final category = data['category'] as String? ?? selectedCategory;
      final difficulty = data['difficulty'] as String? ?? selectedDifficulty;
      final difficultyKey =
          data['difficulty_key'] as String? ?? selectedDifficultyKey;
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.primary.withValues(alpha: 0.15),
                        AppTheme.primary.withValues(alpha: 0.06),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.25),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryDark.withValues(alpha: 0.20),
                        blurRadius: 0,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text('🎯', style: TextStyle(fontSize: 26)),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Request dari $requester',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pemain ini ingin mulai kuis:',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Text('📚 ', style: TextStyle(fontSize: 14)),
                      Expanded(
                        child: Text(
                          '$catLabel · $diffLabel',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFF1F5F9),
                          foregroundColor: AppTheme.textSecondary,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Tolak',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _GradientButton(
                        label: '✅ Setujui & Mulai',
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            selectedCategory = category;
                            selectedCategoryLabel = catLabel;
                            selectedDifficulty = difficulty;
                            selectedDifficultyLabel = diffLabel;
                            selectedDifficultyKey = difficultyKey;
                          });
                          getQuizQuestion();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      debugPrint('_handleQuizRequestMessage error: $e');
    }
  }

  // ── Player profiles ───────────────────────────────────────
  Future<void> _loadPlayerProfiles() async {
    try {
      final presRows = await _sb
          .from('presence')
          .select('player_name, user_id')
          .eq('room_code', widget.roomCode);

      final idToName = <String, String>{};
      for (final r in (presRows as List)) {
        final uid = r['user_id'] as String?;
        final name = r['player_name'] as String?;
        if (uid != null && uid.isNotEmpty && name != null && name.isNotEmpty) {
          idToName[uid] = name;
        }
      }
      final userIds = idToName.keys.toList();
      if (userIds.isEmpty) return;

      final profileRows = await _sb
          .from('profiles')
          .select('id, display_name, avatar_emoji, avatar_color, avatar_frame')
          .inFilter('id', userIds);

      if (!mounted) return;
      final newCache = <String, Map<String, String>>{};
      for (final p in (profileRows as List)) {
        final uid = p['id'] as String? ?? '';
        if (uid.isEmpty) continue;
        final presenceName = idToName[uid];
        if (presenceName == null || presenceName.isEmpty) continue;
        newCache[presenceName] = {
          'emoji': p['avatar_emoji'] as String? ?? '😎',
          'color': p['avatar_color'] as String? ?? '#2B9AA1',
          'frame': p['avatar_frame'] as String? ?? 'none',
        };
      }
      setState(() => _playerProfiles.addAll(newCache));
    } catch (e) {
      debugPrint('_loadPlayerProfiles error: $e');
    }
  }

  Future<void> _incrementTotalGames() async {
    if (_currentUserId.isEmpty) return;
    if (_gamesCountedThisSession) return;
    _gamesCountedThisSession = true;
    try {
      await _sb
          .from('profiles')
          .upsert(
        {
          'id': _currentUserId,
          'display_name':
          widget.userProfile?.displayName ?? widget.userName,
          'avatar_emoji': widget.userProfile?.avatarEmoji ?? '😎',
          'avatar_color': widget.userProfile?.avatarColor ?? '#2B9AA1',
        },
        onConflict: 'id',
        ignoreDuplicates: true,
      );

      await _sb.rpc(
        'increment_total_games',
        params: {'p_user_id': _currentUserId},
      );
    } catch (e) {
      debugPrint('_incrementTotalGames gagal: $e');
    }
  }

  // ── Chat ─────────────────────────────────────────────────
  void sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    try {
      await _sb.from('messages').insert({
        'room_code': widget.roomCode,
        'sender': widget.userName,
        'sender_id': _currentUserId,
        'text': text,
        'is_bot': false,
        if (_currentUserId.isNotEmpty) 'user_id': _currentUserId,
      });
      _scrollToBottom(force: true);
      if (!isBotProcessing &&
          (text.toLowerCase().contains('/kuis') ||
              text.toLowerCase().contains('@bot kuis'))) {
        _showQuizSettingsDialog();
      }
    } catch (e) {
      debugPrint('Gagal kirim: $e');
    }
  }

  void _scrollToBottom({bool force = false}) {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!_scrollController.hasClients) return;
      final pos = _scrollController.position;
      final nearBottom = pos.maxScrollExtent - pos.pixels <= 150;
      if (force || nearBottom) {
        _scrollController.animateTo(
          pos.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  // ── Room panel ───────────────────────────────────────────
  void _showRoomPanel({int initialTab = 0}) {
    FocusScope.of(context).unfocus();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: const BoxConstraints(
        maxWidth: 900,
      ), // Constraint untuk Desktop
      builder: (ctx) => RoomInfoPanel(
        roomCode: widget.roomCode,
        myName: widget.userName,
        myUserId: _currentUserId,
        hostName: _hostName,
        onlinePlayers: onlinePlayers,
        avatarColorForName: _avatarColorForSender,
        initialsForName: _initialsFor,
        initialTab: initialTab,
        onTapPlayer: (name, id) {
          Navigator.pop(ctx);
          _showPlayerProfile(name, id);
        },
      ),
    );
  }

  // ── Player profile ────────────────────────────────────────
  Future<void> _showPlayerProfile(String playerName, String senderId) async {
    if (playerName == widget.userName) return;
    await showPlayerProfile(
      context: context,
      playerName: playerName,
      senderId: senderId,
      fallbackColor: _avatarColorForSender(playerName),
      fallbackInitials: _initialsFor(playerName),
    );
  }

  // ── Quiz settings dialog ──────────────────────────────────
  void _showQuizSettingsDialog() {
    if (!isHost) {
      _showNonHostRequestSheet();
      return;
    }
    _showHostQuizSheet();
  }

  // ── Non-host request sheet (memakai QuizSheet responsif) ──
  void _showNonHostRequestSheet() {
    String sc = selectedCategory, slc = selectedCategoryLabel;
    String sd = selectedDifficulty, sld = selectedDifficultyLabel,
        sdk = selectedDifficultyKey;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 900),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setM) => QuizSheet(
          title: '🙋 Request Kuis',
          subtitle: 'Host akan menyetujui permintaanmu',
          selectedCat: sc,
          selectedDiff: sdk,
          onCatChanged: (k, l) => setM(() { sc = k; slc = l; }),
          onDiffChanged: (k, l, lk) =>
              setM(() { sd = k; sld = l; sdk = lk; }),
          btnLabel: '📨 Kirim ke Host',
          btnColor: AppTheme.sky,
          onConfirm: () async {
            Navigator.pop(ctx);
            try {
              await _sb.from('messages').insert({
                'room_code': widget.roomCode,
                'sender': 'Bot Kuis (AI)',
                'sender_id': 'bot',
                'text': '🎯REQUEST:${jsonEncode({
                  'requester': widget.userName,
                  'category': sc,
                  'category_label': slc,
                  'difficulty': sd,
                  'difficulty_label': sld,
                  'difficulty_key': sdk,
                })}',
                'is_bot': true,
              });
              _showSnack('✅ Request terkirim ke host!');
            } catch (e) {
              debugPrint('Gagal kirim request: $e');
              _showSnack('❌ Gagal kirim request');
            }
          },
        ),
      ),
    );
  }

  // ── Host quiz sheet ───────────────────────────────────────
  void _showHostQuizSheet() {
    QuizSetupSheet.show(
      context,
      initialCategory: selectedCategory,
      initialCategoryLabel: selectedCategoryLabel,
      initialDifficulty: selectedDifficulty,
      initialDifficultyLabel: selectedDifficultyLabel,
      initialDifficultyKey: selectedDifficultyKey,
      onConfirm:
          ({
        required String category,
        required String categoryLabel,
        required String difficulty,
        required String difficultyLabel,
        required String difficultyKey,
      }) {
        setState(() {
          selectedCategory = category;
          selectedCategoryLabel = categoryLabel;
          selectedDifficulty = difficulty;
          selectedDifficultyLabel = difficultyLabel;
          selectedDifficultyKey = difficultyKey;
        });
        getQuizQuestion();
      },
    );
  }

  // ── Avatar helpers ────────────────────────────────────────
  Color _avatarColorForSender(String name) {
    if (name == widget.userName && widget.userProfile != null) {
      try {
        return Color(
          int.parse(widget.userProfile!.avatarColor.replaceFirst('#', '0xFF')),
        );
      } catch (_) {}
    }
    final cached = _playerProfiles[name];
    if (cached != null) {
      try {
        return Color(
          int.parse((cached['color'] ?? '#2B9AA1').replaceFirst('#', '0xFF')),
        );
      } catch (_) {}
    }
    const colors = [
      AppTheme.primaryDark,
      AppTheme.sky,
      AppTheme.emerald,
      AppTheme.warningAmber,
      AppTheme.error,
      AppTheme.pink,
      AppTheme.tealGreen,
      AppTheme.orangeLight,
    ];
    return colors[name.codeUnits.fold(0, (a, b) => a + b) % colors.length];
  }

  String _initialsFor(String name) {
    if (name == widget.userName && widget.userProfile != null) {
      return widget.userProfile!.avatarEmoji;
    }
    final cached = _playerProfiles[name];
    if (cached != null && (cached['emoji'] ?? '').isNotEmpty) {
      return cached['emoji']!;
    }
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  String avatarFrameForSender(String name) {
    if (name == widget.userName && widget.userProfile != null) {
      return widget.userProfile!.avatarFrame;
    }
    return _playerProfiles[name]?['frame'] ?? 'none';
  }

  // ══════════════════════════════════════════════════════════
  // BUILD UTAMA (ADAPTIVE MOBILE & DESKTOP)
  // ══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final quizOpen = activeQuiz?['status'] == 'open';
    Color accent;
    try {
      accent = Color(int.parse(roomColor.replaceFirst('#', '0xFF')));
    } catch (_) {
      accent = AppTheme.primary;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) await leaveRoomAndGoHome();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: LayoutBuilder(builder: (context, constraints) {
          final desktop = constraints.maxWidth >= _kDesktopBreakpoint;
          final chat = Column(children: [
            if (MediaQuery.viewInsetsOf(context).bottom == 0)
              buildQuizHintBanner(quizOpen),
            Expanded(
              child: Stack(children: [
                buildMessageList(),
                if (isLoadingBot || nonHostBotLoading)
                  Positioned(top: 0, left: 0, right: 0, child: buildBotBanner()),
              ]),
            ),
          ]);
          final arena = Scaffold(
            backgroundColor: AppTheme.background,
            appBar: buildAppBar(),
            body: SafeArea(
              top: false,
              bottom: false,
              child: Column(children: [
                Expanded(
                  child: activeQuiz == null
                      ? chat
                      : ResponsivePaneView(
                    primaryId: activeQuiz!['id'] ?? 'quiz',
                    primaryLabel: 'Soal',
                    accent: accent,
                    primary: Material(
                      color: Colors.transparent,
                      child: SlideTransition(
                        position: panelSlide,
                        child: buildQuizPanel(),
                      ),
                    ),
                    secondary: chat,
                  ),
                ),
                ChatInputBar(
                  maxContentWidth: 760,
                  controller: _messageController,
                  quizOpen: quizOpen,
                  isBotProcessing: isBotProcessing,
                  onSend: sendMessage,
                  onQuizTap: _showQuizSettingsDialog,
                  showQuizButton: true,
                  accentColor: accent,
                ),
              ]),
            ),
          );
          final content = Material(
            type: MaterialType.transparency,
            child: Stack(children: [
              arena,
              QuizEffectsOverlay(event: quizEffectEvent),
              Positioned(
                top: 0, left: 0, right: 0,
                child: PlayerJoinBanner(
                  name: joinBannerName ?? '',
                  visible: joinBannerVisible,
                  isReturn: joinBannerIsReturn,
                ),
              ),
            ]),
          );
          if (!desktop) return content;
          return Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: AppTheme.quizBg,
            body: SafeArea(
              child: Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _DesktopBgPainter(accent))),
                Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 1040, maxHeight: 820),
                    margin: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: constraints.maxHeight >= 600 ? 24 : 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 32,
                        offset: const Offset(0, 16),
                      )],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: content,
                    ),
                  ),
                ),
              ]),
            ),
          );
        }),
      ),
    );
  }

}

// ─────────────────────────────────────────────────────────────
// MINI WIDGETS
// ─────────────────────────────────────────────────────────────

class _GradientButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final Color? darkColor;

  const _GradientButton({
    required this.label,
    required this.onTap,
    this.color,
    this.darkColor,
  });

  @override
  State<_GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<_GradientButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.color ?? AppTheme.primary;
    final dark =
        widget.darkColor ??
            HSLColor.fromColor(c)
                .withLightness(
              (HSLColor.fromColor(c).lightness - 0.18).clamp(0.0, 1.0),
            )
                .toColor();

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _pressed ? 2.5 : 0, 0),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [c, dark],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: _pressed
              ? []
              : [
            BoxShadow(
              color: dark.withValues(alpha: 0.50),
              blurRadius: 0,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: c.withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(14),
                  ),
                ),
              ),
            ),
            Center(
              child: Text(
                widget.label,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// DESKTOP BACKGROUND PAINTER
// ─────────────────────────────────────────────────────────────
class _DesktopBgPainter extends CustomPainter {
  final Color accent;
  _DesktopBgPainter(this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Bola-bola dekoratif glow
    final glowPaint = Paint()..color = accent.withValues(alpha: 0.04);
    canvas.drawCircle(
      Offset(size.width * 0.15, size.height * 0.2),
      300,
      glowPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.8),
      400,
      glowPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.1),
      150,
      glowPaint,
    );

    // 2. Pola titik-titik (dot-grid) halus
    final dotPaint = Paint()..color = accent.withValues(alpha: 0.08);
    const double spacing = 32.0;
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.5, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DesktopBgPainter oldDelegate) =>
      oldDelegate.accent != accent;
}