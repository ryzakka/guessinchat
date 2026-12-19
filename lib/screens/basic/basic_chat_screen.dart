import '../../theme/arcade.dart';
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
import '../../widgets/chat_crew.dart';
import '../../widgets/chat_typing_pane.dart';
import 'package:guessinchat/widgets/responsive_pane_view.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/models/user_profile.dart';
import 'package:guessinchat/widgets/quiz_effects_overlay.dart';
import 'basic_chat_widgets.dart';
import 'basic_quiz_sheet.dart';
import '../shared/host_controls.dart';
import '../shared/player_profile_sheet.dart';
import '../shared/quiz_controller.dart';

import '../shared/quiz_setup_sheets.dart';
import '../shared/room_panel.dart';
import 'basic_screen_builders.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';

import 'package:guessinchat/widgets/game_art.dart';

const double _kDesktopBreakpoint = 960.0;

class BasicChatScreen extends StatefulWidget {
  final String userName;
  final String roomCode;
  final String roomName;
  final UserProfile? userProfile;
  final String roomIcon;
  final String roomColor;
  final bool spectator;
  final String? hostId;

  const BasicChatScreen({
    super.key,
    required this.userName,
    required this.roomCode,
    required this.roomName,
    this.userProfile,
    this.spectator = false,
    this.hostId,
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
  final chatJoinedAt = DateTime.now().toUtc();
  String get hostName => _hostName;
  @override
  bool get isHost => _hostId.isNotEmpty && _hostId == _currentUserId;
  @override
  bool get spectator => widget.spectator;
  @override
  Future<void> onJoinedRoom() async {
    if (!spectator) await _incrementTotalGames();
  }

  @override
  Future<void> onRemovedFromRoom() => leaveRoomAndGoHome();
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
  late final ChatCrew _chatCrew;

  @override
  void initState() {
    super.initState();
    _currentUserId = _sb.auth.currentUser?.id ?? '';
    _chatCrew = ChatCrew(_currentUserId);

    _messagesStream = _sb
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('room_code', widget.roomCode)
        .order('created_at', ascending: false)
        .limit(200)
        .map((rows) => _chatCrew.observe(rows.reversed.toList()));

    _hostId = widget.hostId ?? '';
    initQuiz();
    _loadHostName();
    _subscribeRoomHost();
    _loadPlayerProfiles();
  }

  @override
  void dispose() {
    _chatCrew.dispose();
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
    _chatCrew.stopTyping();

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
    _roomChannel = _chatCrew
        .bind(_sb.channel('basic_room_${widget.roomCode}'))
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
    if (!mounted || !isHost) return;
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
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: PaperPanel(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Permintaan dari $requester',
                    textAlign: TextAlign.center,
                    style: WD.heading(size: 24),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pemain ini ingin mulai kuis:',
                    style: WD.typed(size: 12.5, color: WD.textMuted),
                  ),
                  const SizedBox(height: 10),
                  const DottedDivider(),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: WD.paperLight,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: WD.edge, width: 1.2),
                    ),
                    child: Row(
                      children: [
                        const AppIcon(
                          Icons.folder_open_rounded,
                          size: 20,
                          color: WD.ink,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$catLabel · $diffLabel',
                            style: WD.typed(size: 13.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      BrushButton(
                        label: 'Tolak',
                        color: WD.brick,
                        onPressed: () => Navigator.pop(ctx),
                      ),
                      BrushButton(
                        label: 'Setujui & Mulai',
                        onPressed: () {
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
                    ],
                  ),
                ],
              ),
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
          .select('id, player_name, user_id')
          .eq('room_code', widget.roomCode);

      if (!mounted) return;
      _chatCrew.updatePresence(presRows);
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
        quizAvatars[uid] = p['avatar_emoji'] as String? ?? '';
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
    _chatCrew.stopTyping();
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
      if (!mounted) return;
      _chatCrew.sent(text);
      _scrollToBottom(force: true);
      if (!isBotProcessing &&
          (text.toLowerCase().contains('/kuis') ||
              text.toLowerCase().contains('@bot kuis'))) {
        _showQuizSettingsDialog();
      }
    } catch (e) {
      if (!mounted) return;
      if (_messageController.text.isEmpty) _messageController.text = text;
      _showSnack('Pesan gagal dikirim. Periksa koneksi dan coba lagi.');
    }
  }

  bool _initialScroll = true;
  void _scrollToBottom({bool force = false}) {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!_scrollController.hasClients) return;
      final pos = _scrollController.position;
      final nearBottom = pos.maxScrollExtent - pos.pixels <= 150;
      if (_initialScroll || force || nearBottom) {
        _initialScroll = false;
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
        content: EmojiText(
          msg,
          style: WD.typed(size: 13, color: WD.paperLight),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: WD.wood,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: const BorderSide(color: WD.edge, width: 1.2),
        ),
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
    if (spectator || !presenceConfirmed) return;
    if (!isHost) {
      _showNonHostRequestSheet();
      return;
    }
    _showHostQuizSheet();
  }

  // ── Non-host request sheet (memakai QuizSheet responsif) ──
  void _showNonHostRequestSheet() {
    String sc = selectedCategory, slc = selectedCategoryLabel;
    String sd = selectedDifficulty,
        sld = selectedDifficultyLabel,
        sdk = selectedDifficultyKey;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 900),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setM) => QuizSheet(
          title: 'Ajukan kuis',
          subtitle: 'Pilih tema dan kesulitan untuk diajukan ke host.',
          selectedCat: sc,
          selectedDiff: sdk,
          onCatChanged: (k, l) => setM(() {
            sc = k;
            slc = l;
          }),
          onDiffChanged: (k, l, lk) => setM(() {
            sd = k;
            sld = l;
            sdk = lk;
          }),
          btnLabel: 'Kirim ke host',
          btnColor: AppTheme.sky,
          onConfirm: () async {
            Navigator.pop(ctx);
            try {
              await _sb.from('messages').insert({
                'room_code': widget.roomCode,
                'sender': 'Bot Kuis (AI)',
                'sender_id': 'bot',
                'text':
                    '🎯REQUEST:${jsonEncode({'requester': widget.userName, 'category': sc, 'category_label': slc, 'difficulty': sd, 'difficulty_label': sld, 'difficulty_key': sdk})}',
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
  Widget build(BuildContext context) => ChatCrewScope(
    chat: _chatCrew,
    avatar: _initialsFor(userName),
    child: _roomView(context),
  );

  Widget _roomView(BuildContext context) {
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
        value: SystemUiOverlayStyle.light,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final desktop = constraints.maxWidth >= _kDesktopBreakpoint;
            final chat = Column(
              children: [
                if (spectator)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text(
                      'Mode penonton · Kamu bisa ikut mengobrol.',
                      style: TextStyle(color: Arcade.ice),
                    ),
                  )
                else if (MediaQuery.viewInsetsOf(context).bottom == 0)
                  buildQuizHintBanner(quizOpen),
                Expanded(
                  child: Stack(
                    children: [
                      ChatTypingPane(
                        avatarFor: _initialsFor,
                        scroll: _scrollController,
                        child: buildMessageList(),
                      ),
                      if (isLoadingBot || nonHostBotLoading)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: buildBotBanner(),
                        ),
                    ],
                  ),
                ),
              ],
            );
            final arena = Scaffold(
              backgroundColor: Colors.transparent,
              appBar: buildAppBar(),
              body: SafeArea(
                top: false,
                bottom: false,
                child: Column(
                  children: [
                    Expanded(
                      child: activeQuiz == null
                          ? chat
                          : ResponsivePaneView(
                              primaryId: activeQuiz!['id'] ?? 'quiz',
                              primaryLabel: 'Soal',
                              dark: true,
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
                    if (!quizOpen || spectator)
                      ChatInputBar(
                        maxContentWidth: 760,
                        controller: _messageController,
                        quizOpen: false,
                        isBotProcessing: isBotProcessing || !presenceConfirmed,
                        onSend: sendMessage,
                        onQuizTap: _showQuizSettingsDialog,
                        showQuizButton: !spectator,
                        accentColor: accent,
                      ),
                  ],
                ),
              ),
            );
            final content = Material(
              type: MaterialType.transparency,
              child: Stack(
                children: [
                  arena,
                  QuizEffectsOverlay(
                    event: quizEffectEvent,
                    avatar: spectator ? null : _initialsFor(userName),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: PlayerJoinBanner(
                      name: joinBannerName ?? '',
                      visible: joinBannerVisible,
                      isReturn: joinBannerIsReturn,
                    ),
                  ),
                ],
              ),
            );
            if (!desktop) {
              return Material(
                color: Arcade.night,
                child: Sky(
                  child: ColoredBox(
                    color: const Color(0x65120c3f),
                    child: content,
                  ),
                ),
              );
            }
            return Scaffold(
              resizeToAvoidBottomInset: false,
              backgroundColor: WD.wood,
              body: WoodBackground(
                child: SafeArea(
                  child: Center(
                    child: Container(
                      constraints: const BoxConstraints(
                        maxWidth: 1240,
                        maxHeight: 960,
                      ),
                      margin: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: constraints.maxHeight >= 600 ? 24 : 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xc3181248),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Arcade.edge, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.5),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(17),
                        child: content,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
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

  const _GradientButton({required this.label, required this.onTap});

  @override
  State<_GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<_GradientButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const c = AppTheme.primary;
    final dark = HSLColor.fromColor(c)
        .withLightness((HSLColor.fromColor(c).lightness - 0.18).clamp(0.0, 1.0))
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
              child: EmojiText(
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
