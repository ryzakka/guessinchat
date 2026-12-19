// lib/screens/chat/tournament_controller.dart
//
// ╔══════════════════════════════════════════════════════════╗
// ║  SUNNY QUIZ ARENA — Tournament Controller v3            ║
// ║  Setup Dialog · End Tournament · Podium Screen          ║
// ║  Redesign: Light Gamification · Hard Shadow · Energik   ║
// ╚══════════════════════════════════════════════════════════╝

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/arena_rules.dart' show compareStandings;
import 'quiz_setup_sheets.dart';
import '../../widgets/galaxy_crew.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/widgets/game_art.dart';

// ─────────────────────────────────────────────────────────────
// MIXIN
// ─────────────────────────────────────────────────────────────

mixin TournamentMixin<T extends StatefulWidget> on State<T> {
  String get roomCode;
  String get userName;
  String get currentUserId;
  String get roomName;

  bool get isTournamentMode;
  set isTournamentMode(bool v);
  bool get isTournamentRoom;
  int get tournamentTotal;
  int get tournamentCurrent;
  set tournamentCurrent(int v);
  Map<String, int> get tournamentScores;

  void onStartTournamentQuestion();
  Future<void> resetAllReadyStatus();

  SupabaseClient get _sb => Supabase.instance.client;

  Future<void> _emitRoomEvent(String type, Map<String, dynamic> payload) async {
    final uid = _sb.auth.currentUser?.id;
    await _sb.from('room_events').insert({
      'room_code': roomCode,
      'event_type': type,
      'payload': payload,
      if (uid != null && uid.isNotEmpty) 'sender_id': uid,
    });
  }

  // ── SETUP DIALOG (HOST ONLY) ───────────────────────────────
  void showTournamentSetupDialog({
    required String initialCategory,
    required String initialCategoryLabel,
    required String initialDifficulty,
    required String initialDifficultyLabel,
    required String initialDifficultyKey,
    required void Function({
    required int total,
    required String category,
    required String categoryLabel,
    required String difficulty,
    required String difficultyLabel,
    required String difficultyKey,
    }) onConfirm,
  }) {
    TournamentSetupSheet.show(
      context,
      initialCategory: initialCategory,
      initialCategoryLabel: initialCategoryLabel,
      initialDifficulty: initialDifficulty,
      initialDifficultyLabel: initialDifficultyLabel,
      initialDifficultyKey: initialDifficultyKey,
      onConfirm: ({
        required int total,
        required String category,
        required String categoryLabel,
        required String difficulty,
        required String difficultyLabel,
        required String difficultyKey,
      }) {
        onConfirm(
          total: total,
          category: category,
          categoryLabel: categoryLabel,
          difficulty: difficulty,
          difficultyLabel: difficultyLabel,
          difficultyKey: difficultyKey,
        );
        // Reset status siap semua pemain
        resetAllReadyStatus();
        // Kirim sinyal START ke non-host lewat room_events agar tidak
        // bercampur dengan chat biasa.
        _emitRoomEvent('tournament_start', {
          'total': total,
          'category': categoryLabel,
          'difficulty': difficultyLabel,
          'difficulty_key': difficultyKey,
        }).then((_) {
          // Beri jeda agar StreamBuilder non-host sempat emit & render overlay
          // sebelum soal pertama masuk via realtime quiz_sessions.
          Future.delayed(const Duration(milliseconds: 1200), () {
            onStartTournamentQuestion();
          });
        }).catchError((e) {
          debugPrint('Gagal kirim START signal: $e');
          // Tetap lanjutkan meski sinyal gagal
          onStartTournamentQuestion();
        });
      },
    );
  }


  // ── END TOURNAMENT ─────────────────────────────────────────
  Future<List<Map<String,dynamic>>> readStandings();
  Future<void> endTournament() async {
    if(!mounted)return;
    final podiumScores=await readStandings();
    if(!mounted)return;
    final rounds = tournamentTotal;

    final scores = podiumScores.map((row) {
      final avatar = podiumAvatarFor(row['user_id'] as String? ?? '');
      return <String, dynamic>{
        'user_id': row['user_id'],
        'player_name': row['player_name'],
        'score': row['score'],
        if (avatar != null && avatar.isNotEmpty) 'avatar_emoji': avatar,
      };
    }).toList();
    await _emitRoomEvent('tournament_podium', {
      'type': 'tournament_end',
      'total_rounds': rounds,
      'scores': scores,
    });

    if(!mounted)return;
    isTournamentMode=false;

    if (mounted) {
      showTournamentPodium(scores, rounds);
    }
  }

  String? podiumAvatarFor(String uid);
  Map<String, String> get podiumAvatars;

  void showTournamentPodium(
      List<Map<String, dynamic>> scores, int rounds) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, a, _) => TournamentPodiumScreen(
          scores: scores,
          avatars: podiumAvatars,
          myName: userName,
          myUserId: currentUserId,
          totalRounds: rounds,
          roomName: roomName,
        ),
        transitionsBuilder: (context, anim, _, child) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
                begin: const Offset(0, 0.06), end: Offset.zero)
                .animate(CurvedAnimation(
                parent: anim, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
        transitionDuration: const Duration(milliseconds: 380),
      ),
    );
  }
}

String _emojiForRank(int rank) {
  switch (rank) {
    case 1: return '🥇';
    case 2: return '🥈';
    case 3: return '🥉';
    default: return '🎖️';
  }
}



// ══════════════════════════════════════════════════════════════════
// TOURNAMENT PODIUM SCREEN — v4 "Night Arena"
//
// Konsep visual: Dark space/arena, layered depth, spotlight glow,
// podium bertingkat dengan live animasi naik, confetti burst,
// card hasil personal dengan pulse accent, leaderboard interaktif.
// ══════════════════════════════════════════════════════════════════

// ── Konstanta warna tema ────────────────────────────────────────
const _kBg        = Color(0xFF07090F);   // hitam kebiruan
const _kSurf      = Color(0xFF0F1420);   // kartu surface
const _kSurfAlt   = Color(0xFF141B2D);   // surface terang sedikit
const _kBorder    = Color(0xFF1F2A40);   // border halus
const _kGold      = AppTheme.quizGold;   // emas juara
const _kGoldDk    = Color(0xFF92400E);
const _kSilver    = Color(0xFFCBD5E1);   // perak
const _kSilverDk  = Color(0xFF475569);
const _kBronze    = Color(0xFFCD7F32);   // perunggu
const _kBronzeDk  = Color(0xFF78350F);
const _kTeal      = Color(0xFF2B9AA1);   // warna primer app
const _kTealLt    = Color(0xFF37B1B6);
const _kTealDk    = Color(0xFF1A7A80);
const _kText      = Color(0xFFE2E8F0);

Color _rankAccent(int rank) => switch (rank) {
  1 => _kGold,
  2 => _kSilver,
  3 => _kBronze,
  _ => _kTeal,
};

Color _rankDark(int rank) => switch (rank) {
  1 => _kGoldDk,
  2 => _kSilverDk,
  3 => _kBronzeDk,
  _ => _kTealDk,
};

String _rankTagline(int rank) => switch (rank) {
  1 => 'Tak terkalahkan!',
  2 => 'Hampir sempurna!',
  3 => 'Di atas podium!',
  4 => 'Tipis dari podium!',
  5 => 'Terus berlatih!',
  _ => 'Terima kasih bermain!',
};

// Warna avatar deterministic
Color _avColor(String name) {
  const cols = [
    Color(0xFF3B82F6), AppTheme.onlineLight, AppTheme.warningAmber,
    Color(0xFFEF4444), Color(0xFF8B5CF6), Color(0xFFEC4899),
    Color(0xFF14B8A6), Color(0xFFF97316), Color(0xFF6366F1),
    Color(0xFF06B6D4), Color(0xFF84CC16), Color(0xFFE11D48),
  ];
  return cols[name.codeUnits.fold(0, (a, b) => a + b) % cols.length];
}

String _initials(String name) {
  final p = name.trim().split(RegExp(r'\s+'));
  if (p.length >= 2) return '${p[0][0]}${p[1][0]}'.toUpperCase();
  return name.isNotEmpty ? name[0].toUpperCase() : '?';
}

Color _darken(Color c, [double a = 0.20]) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness - a).clamp(0.0, 1.0)).toColor();
}

// Medal palettes: [light, mid, dark, glow]
const _kMedPal = [
  [Color(0xFFFFE566), AppTheme.quizGold, Color(0xFF92400E), Color(0xFFFDE68A)], // 1st
  [Color(0xFFE2E8F0), Color(0xFFCBD5E1), Color(0xFF475569), Color(0xFFF1F5F9)], // 2nd
  [Color(0xFFE09252), Color(0xFFCD7F32), Color(0xFF78350F), Color(0xFFEDB77A)], // 3rd
];

// ═══════════════════════════════════════════════════════════════
// Older tournament events only include player_name and score.
String? _podiumAvatar(Map<String, dynamic> score, Map<String, String> avatars) {
  final emoji = score['avatar_emoji'];
  if (emoji is String && emoji.characters.length == 1) return emoji;
  return avatars[score['player_name']];
}

class TournamentPodiumScreen extends StatefulWidget {
  final List<Map<String, dynamic>> scores;
  final String myName;
  final String? myUserId;
  final Map<String, String> avatars;
  final int totalRounds;
  final String roomName;

  const TournamentPodiumScreen({
    super.key,
    required this.scores,
    this.avatars = const {},
    required this.myName,
    this.myUserId,
    required this.totalRounds,
    required this.roomName,
  });

  @override
  State<TournamentPodiumScreen> createState() => _TournamentPodiumState();
}

class _TournamentPodiumState extends State<TournamentPodiumScreen>
    with TickerProviderStateMixin {

  // Controllers
  late final AnimationController _stageCtrl;   // panggung naik
  late final AnimationController _pulseCtrl;   // glow berdenyut juara 1
  late final AnimationController _crownCtrl;   // mahkota pop
  late final AnimationController _entryCtrl;   // kartu personal masuk
  late final AnimationController _listCtrl;    // list fade-in
  late final AnimationController _confCtrl;    // confetti burst
  late final List<AnimationController> _rowCtrls; // per-row stagger

  late final List<_Confetto> _confetti;
  final _rng = math.Random();

  // Cached data
  late final List<Map<String, dynamic>> _scores;
  late final int _myRank;
  late final int _myScore;
  late final int _maxScore;

  @override
  void initState() {
    super.initState();
    _scores   = widget.scores.toList()..sort(compareStandings);
    final me = _scores.indexWhere((s) =>
        widget.myUserId != null && s['user_id'] != null
            ? s['user_id'] == widget.myUserId
            : s['player_name'] == widget.myName);
    _myRank   = me >= 0 ? me + 1 : 0;
    _myScore  = me >= 0 ? (_scores[me]['score'] as int? ?? 0) : 0;
    _maxScore = _scores.isEmpty ? 1
        : (_scores[0]['score'] as int? ?? 1).clamp(1, 999999);

    _confetti = List.generate(80, (_) => _Confetto(rng: _rng));

    _stageCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 1000));
    _pulseCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 1800));
    _crownCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 800));
    _entryCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 600));
    _listCtrl  = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 400));
    _confCtrl  = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 3500));

    final cnt = _scores.length.clamp(0, 25);
    _rowCtrls = List.generate(cnt,
            (i) => AnimationController(vsync: this,
            duration: Duration(milliseconds: 320 + i * 45)));

  }

  bool? _reduced;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced == reduced) return;
    final first = _reduced == null;
    _reduced = reduced;
    if (reduced) {
      _pulseCtrl.stop();
      for (final ctrl in [_stageCtrl, _crownCtrl, _entryCtrl, _listCtrl, _confCtrl, ..._rowCtrls]) {
        ctrl.value = 1;
      }
      return;
    }
    _pulseCtrl.repeat(reverse: true);
    if (!first) return;

    // Sequenced entrance
    _stageCtrl.forward();
    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted || _reduced == true) return;
      _crownCtrl.forward();
      _confCtrl.forward();
      HapticFeedback.heavyImpact();
    });
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted || _reduced == true) return;
      _entryCtrl.forward();
    });
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (!mounted || _reduced == true) return;
      _listCtrl.forward();
      for (var i = 0; i < _rowCtrls.length; i++) {
        Future.delayed(Duration(milliseconds: i * 45), () {
          if (mounted && _reduced != true) _rowCtrls[i].forward();
        });
      }
    });
  }

  @override
  void dispose() {
    _stageCtrl.dispose(); _pulseCtrl.dispose(); _crownCtrl.dispose();
    _entryCtrl.dispose(); _listCtrl.dispose(); _confCtrl.dispose();
    for (final c in _rowCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top3 = _scores.take(3).toList();
    final pad  = MediaQuery.of(context).padding;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _kBg,
        body: Stack(children: [

          // ── Starfield
          if (_reduced != true) const Positioned.fill(child: _Starfield()),

          // ── Radial ambient di atas (spotlight dari langit-langit)
          Positioned(top: -60, left: 0, right: 0,
            child: AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (_, _) => Container(
                height: 320,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.topCenter,
                    radius: 1.2,
                    colors: [
                      _kGold.withValues(alpha: 0.08 + _pulseCtrl.value * 0.05),
                      _kTeal.withValues(alpha: 0.04 + _pulseCtrl.value * 0.02),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.4, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // ── Confetti
          if (_reduced != true) Positioned.fill(child: AnimatedBuilder(
            animation: _confCtrl,
            builder: (_, _) => CustomPaint(
              painter: _ConfettiPainter(
                  confetti: _confetti, progress: _confCtrl.value),
            ),
          )),

          // ── Main scroll content
          Column(children: [
            // Top safe area
            SizedBox(height: pad.top),

            // App bar
            _AppBar(
              roomName: widget.roomName,
              totalRounds: widget.totalRounds,
              onBack: () => Navigator.pop(context),
            ),

            // Podium stage hero
            SizedBox(
              height: (MediaQuery.sizeOf(context).height * .41).clamp(110.0, 260.0),
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: MediaQuery.sizeOf(context).width.clamp(300.0, 570.0),
                  child: _PodiumStage(
                    avatars: widget.avatars,
                    top3: top3,
                    myRank: _myRank,
                    stageCtrl: _stageCtrl,
                    pulseCtrl: _pulseCtrl,
                    crownCtrl: _crownCtrl,
                  ),
                ),
              ),
            ),

            // Scrollable list section
            Expanded(
              child: FadeTransition(
                opacity: CurvedAnimation(
                    parent: _listCtrl, curve: Curves.easeOut),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, pad.bottom + 24),
                  physics: const BouncingScrollPhysics(),
                  children: [

                    // Personal result card
                    if (_myRank > 0) ...[
                      SlideTransition(
                        position: Tween<Offset>(
                            begin: const Offset(0, 0.20), end: Offset.zero)
                            .animate(CurvedAnimation(
                            parent: _entryCtrl, curve: Curves.easeOutBack)),
                        child: FadeTransition(
                          opacity: _entryCtrl,
                          child: _PersonalCard(
                            avatar: _podiumAvatar(_scores[_myRank - 1], widget.avatars),
                            rank: _myRank,
                            score: _myScore,
                            name: widget.myName,
                            pulseCtrl: _pulseCtrl,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Leaderboard header
                    _LeaderboardHeader(count: _scores.length),
                    const SizedBox(height: 10),

                    // Player rows
                    ...List.generate(_scores.length, (i) {
                      final s    = _scores[i];
                      final name = s['player_name'] as String? ?? '';
                      final ctrl = i < _rowCtrls.length
                          ? _rowCtrls[i] : _rowCtrls.last;
                      return FadeTransition(
                        opacity: CurvedAnimation(
                            parent: ctrl, curve: Curves.easeOut),
                        child: SlideTransition(
                          position: Tween<Offset>(
                              begin: const Offset(0.04, 0), end: Offset.zero)
                              .animate(CurvedAnimation(
                              parent: ctrl, curve: Curves.easeOutCubic)),
                          child: _PlayerRow(
                            rank: i + 1,
                            name: name,
                            avatar: _podiumAvatar(s, widget.avatars),
                            score: s['score'] as int? ?? 0,
                            isMe: i + 1 == _myRank,
                            maxScore: _maxScore,
                          ),
                        ),
                      );
                    }),

                    const SizedBox(height: 20),

                    // Stats strip
                    _StatsRow(
                      rounds: widget.totalRounds,
                      players: _scores.length,
                      topScore: _scores.isEmpty ? 0
                          : (_scores[0]['score'] as int? ?? 0),
                    ),

                    const SizedBox(height: 16),

                    // CTA button
                    _ReturnBtn(onTap: () => Navigator.pop(context)),
                  ],
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// APP BAR
// ════════════════════════════════════════════════════════════════
class _AppBar extends StatelessWidget {
  final String roomName;
  final int totalRounds;
  final VoidCallback onBack;
  const _AppBar({required this.roomName, required this.totalRounds,
    required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(children: [
        // Back button
        GestureDetector(
          onTap: onBack,
          child: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppTheme.surface.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _kBorder),
            ),
            child: const AppIcon(Icons.arrow_back_ios_new_rounded,
                size: 15, color: _kText),
          ),
        ),
        Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Red pill badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFB91C1C), Color(0xFFEF4444)]),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: const Color(0xFFEF4444).withValues(alpha: 0.40),
                    blurRadius: 0, offset: const Offset(0, 2.5)),
                BoxShadow(color: const Color(0xFFEF4444).withValues(alpha: 0.20),
                    blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              EmojiText('🏆', style: TextStyle(fontSize: 12)),
              SizedBox(width: 6),
              Text('HASIL TURNAMEN',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900,
                      color: AppTheme.surface, letterSpacing: 1.0,
                      decoration: TextDecoration.none)),
            ]),
          ),
          const SizedBox(height: 5),
          Text('$totalRounds soal · $roomName',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                  color: _kText.withValues(alpha: 0.40),
                  decoration: TextDecoration.none)),
        ]))),
        const SizedBox(width: 40),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// PODIUM STAGE HERO
// ════════════════════════════════════════════════════════════════
class _PodiumStage extends StatelessWidget {
  final List<Map<String, dynamic>> top3;
  final int myRank;
  final Map<String, String> avatars;
  final AnimationController stageCtrl, pulseCtrl, crownCtrl;

  const _PodiumStage({
    required this.top3, required this.myRank, required this.avatars,
    required this.stageCtrl, required this.pulseCtrl, required this.crownCtrl,
  });

  // Display order: [silver-left=rank2, gold-center=rank1, bronze-right=rank3]
  static const _displayOrder  = [1, 0, 2];
  static const _stageH        = [78.0, 120.0, 60.0];  // panel kolom display
  static const _avSize        = [52.0, 74.0, 46.0];
  static const _stageRankIdx  = [1, 0, 2];             // index medal palette

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([stageCtrl, pulseCtrl, crownCtrl]),
      builder: (_, _) {
        final tRise = Curves.easeOutCubic.transform(stageCtrl.value);
        final tFade = Curves.easeIn.transform(stageCtrl.value);
        final pulse  = pulseCtrl.value;
        final crown = Curves.elasticOut.transform(crownCtrl.value);

        return SizedBox(
          height: 260,
          child: Stack(alignment: Alignment.bottomCenter, children: [

            // ── Gold spotlight pulsing ───────────────────────────
            Positioned(
              bottom: _stageH[1] - 30, left: 0, right: 0,
              child: Center(child: Container(
                width: 200 + pulse * 24,
                height: 200 + pulse * 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    _kGold.withValues(alpha: 0.13 + pulse * 0.07),
                    _kGold.withValues(alpha: 0.04),
                    Colors.transparent,
                  ], stops: const [0.0, 0.5, 1.0]),
                ),
              )),
            ),

            // ── Teal floor line
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    Colors.transparent,
                    _kTeal.withValues(alpha: 0.40),
                    _kTeal.withValues(alpha: 0.70),
                    _kTeal.withValues(alpha: 0.40),
                    Colors.transparent,
                  ]),
                ),
              ),
            ),

            // ── Stage blocks (CustomPaint) ───────────────────────
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Transform.scale(
                scaleY: tRise,
                alignment: Alignment.bottomCenter,
                child: CustomPaint(
                  size: Size(double.infinity, _stageH[1] + 4),
                  painter: _StagePainter(stageHeights: _stageH),
                ),
              ),
            ),

            // ── Column contents ──────────────────────────────────
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(3, (col) {
                  final idx    = _displayOrder[col];
                  if (idx >= top3.length) {
                    return Expanded(
                        child: SizedBox(height: _stageH[col]));
                  }

                  final entry   = top3[idx];
                  final rank    = idx + 1;
                  final name    = entry['player_name'] as String? ?? '';
                  final score   = entry['score'] as int? ?? 0;
                  final isMe    = rank == myRank;
                  final isFirst = rank == 1;
                  final avatar = _podiumAvatar(entry, avatars);
                  final av      = _avColor(name);
                  final pal     = _kMedPal[_stageRankIdx[col]];
                  final accent  = pal[1];
                  final glow    = isFirst ? pulse : 0.0;

                  return Expanded(
                    child: Opacity(
                      opacity: tFade.clamp(0.0, 1.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [

                          // Crown or medal emoji
                          if (isFirst && Crew.find(avatar ?? '') != null)
                            const SizedBox(height: 28)
                          else if (isFirst)
                            Transform.scale(
                              scale: crown.clamp(0.0, 1.15),
                              child: const EmojiText('👑',
                                  style: TextStyle(fontSize: 26)),
                            )
                          else
                            EmojiText(_emojiForRank(rank),
                                style: TextStyle(
                                    fontSize: rank == 2 ? 19 : 16)),

                          const SizedBox(height: 5),

                          // Avatar
                          Container(
                            width: _avSize[col], height: _avSize[col],
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  colors: [av, _darken(av)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: isMe ? _kTealLt : accent,
                                  width: isFirst ? 3.0 : 2.0),
                              boxShadow: [
                                BoxShadow(
                                  color: (pal[2]).withValues(
                                      alpha: 0.50 + glow * 0.25),
                                  blurRadius: 14 + glow * 10,
                                  offset: const Offset(0, 4),
                                ),
                                if (isMe)
                                  BoxShadow(
                                    color: _kTeal.withValues(alpha: 0.50),
                                    blurRadius: 20, spreadRadius: 2,
                                  ),
                              ],
                            ),
                            child: avatar != null
                                ? PlayerPortrait(avatar, size: _avSize[col],
                                    mood: stageCtrl.value < .72 ? CrewMood.idle : CrewMood.podium(rank))
                                : Center(child: Text(_initials(name),
                                style: TextStyle(
                                    color: AppTheme.surface,
                                    fontSize: isFirst ? 26 : 17,
                                    fontWeight: FontWeight.w900,
                                    decoration: TextDecoration.none))),
                          ),
                          const SizedBox(height: 2),

                          // Stage info box
                          SizedBox(
                            height: _stageH[col],
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(height: 6),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4),
                                  child: Text(
                                    isMe ? '$name ✦' : name,
                                    style: TextStyle(
                                        fontSize: isFirst ? 11.5 : 10,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.surface.withValues(
                                            alpha: 0.92),
                                        decoration: TextDecoration.none,
                                        shadows: [Shadow(
                                            color: Colors.black.withValues(
                                                alpha: 0.70),
                                            blurRadius: 6)]),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: isFirst ? 10 : 7,
                                      vertical: 3),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: accent.withValues(alpha: 0.60),
                                        width: 1.0),
                                  ),
                                  child: Text('$score',
                                      style: TextStyle(
                                          color: pal[0],
                                          fontSize: isFirst ? 12 : 10,
                                          fontWeight: FontWeight.w900,
                                          decoration: TextDecoration.none)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ]),
        );
      },
    );
  }
}

// ── Stage CustomPainter ───────────────────────────────────────
class _StagePainter extends CustomPainter {
  final List<double> stageHeights;
  const _StagePainter({required this.stageHeights});

  // Palettes per display column: [perak, emas, perunggu]
  // Each: [bodyTop, bodyMid, bodyDark, borderAccent]
  static const _pals = [
    [Color(0xFF1E3050), Color(0xFF152440), Color(0xFF0A1628), Color(0xFF3A5070)], // silver
    [Color(0xFF2A2000), Color(0xFF1A1400), Color(0xFF0E0900), Color(0xFF5A4500)], // gold
    [Color(0xFF2A1800), Color(0xFF1A1000), Color(0xFF0E0800), Color(0xFF4A2E10)], // bronze
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w  = size.width;
    final h  = size.height;
    final cw = w / 3;
    const r  = 12.0;

    for (int col = 0; col < 3; col++) {
      final pal  = _pals[col];
      final stH  = stageHeights[col];
      final x0   = col * cw;
      final x1   = x0 + cw;
      final yTop = h - stH;

      // Drop shadow
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(x0 + 2, yTop + 5, x1 - 2, h + 8),
        Paint()
          ..color = (pal[2]).withValues(alpha: 0.60)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );

      // Body
      final path = Path()
        ..moveTo(x0, yTop + r)
        ..quadraticBezierTo(x0, yTop, x0 + r, yTop)
        ..lineTo(x1 - r, yTop)
        ..quadraticBezierTo(x1, yTop, x1, yTop + r)
        ..lineTo(x1, h)
        ..lineTo(x0, h)
        ..close();

      canvas.drawPath(path, Paint()
        ..shader = LinearGradient(
          colors: [pal[0], pal[1], pal[2]],
          stops: const [0.0, 0.5, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(x0, yTop, cw, stH)));

      // Accent border top edge
      canvas.drawPath(path, Paint()
        ..color = (pal[3]).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0);

      // Gloss overlay top 30%
      final glossH  = stH * 0.30;
      final gPath   = Path()
        ..moveTo(x0, yTop + r)
        ..quadraticBezierTo(x0, yTop, x0 + r, yTop)
        ..lineTo(x1 - r, yTop)
        ..quadraticBezierTo(x1, yTop, x1, yTop + r)
        ..lineTo(x1, yTop + glossH)
        ..lineTo(x0, yTop + glossH)
        ..close();
      canvas.drawPath(gPath, Paint()
        ..shader = LinearGradient(
          colors: [
            AppTheme.surface.withValues(alpha: 0.10),
            AppTheme.surface.withValues(alpha: 0.0),
          ],
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(x0, yTop, cw, glossH)));

      // Separator
      if (col < 2) {
        canvas.drawLine(
          Offset(x1, yTop), Offset(x1, h),
          Paint()
            ..color = AppTheme.surface.withValues(alpha: 0.06)
            ..strokeWidth = 1,
        );
      }
    }
  }

  @override bool shouldRepaint(_StagePainter o) => false;
}

// ════════════════════════════════════════════════════════════════
// PERSONAL RESULT CARD
// ════════════════════════════════════════════════════════════════
class _PersonalCard extends StatelessWidget {
  final int rank, score;
  final String name;
  final AnimationController pulseCtrl;

  final String? avatar;
  const _PersonalCard({this.avatar, required this.rank, required this.score,
    required this.name, required this.pulseCtrl});

  @override
  Widget build(BuildContext context) {
    final accent   = _rankAccent(rank);
    final dark     = _rankDark(rank);
    final tagline  = _rankTagline(rank);
    final isWinner = rank == 1;

    return AnimatedBuilder(
      animation: pulseCtrl,
      builder: (_, child) {
        final p = pulseCtrl.value;
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accent.withValues(alpha: 0.12),
                accent.withValues(alpha: 0.04),
                Colors.transparent,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
                color: accent.withValues(alpha: 0.30 + p * 0.18),
                width: 1.5),
            boxShadow: [
              BoxShadow(color: dark.withValues(alpha: 0.45),
                  blurRadius: 0, offset: const Offset(0, 4)),
              BoxShadow(
                  color: accent.withValues(alpha: 0.10 + p * 0.08),
                  blurRadius: 20 + p * 10,
                  offset: const Offset(0, 8)),
            ],
          ),
          child: child,
        );
      },
      child: Row(children: [
        // Medal + avatar stack
        Stack(children: [
          if (avatar != null)
            PlayerPortrait(avatar!, size: 62, mood: CrewMood.podium(rank))
          else Container(
            width: 58, height: 58,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [accent, dark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppTheme.surface.withValues(alpha: 0.20), width: 2),
              boxShadow: [BoxShadow(color: dark.withValues(alpha: 0.55),
                  blurRadius: 0, offset: const Offset(0, 3))],
            ),
            child: Center(child: EmojiText(
                isWinner ? '👑' : _emojiForRank(rank),
                style: const TextStyle(fontSize: 26))),
          ),
          if (avatar == null) Positioned(
            bottom: 0, right: -4,
            child: Container(
              width: 24, height: 24,
              decoration: BoxDecoration(
                color: _avColor(name),
                shape: BoxShape.circle,
                border: Border.all(color: _kBg, width: 2),
              ),
              child: Center(child: Text(_initials(name),
                  style: const TextStyle(fontSize: 9,
                      fontWeight: FontWeight.w900, color: AppTheme.surface,
                      decoration: TextDecoration.none))),
            ),
          ),
        ]),
        const SizedBox(width: 16),

        // Text info
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('HASIL KAMU',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    color: accent.withValues(alpha: 0.60),
                    decoration: TextDecoration.none)),
            const SizedBox(height: 3),
            Text('Peringkat #$rank',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900,
                    color: accent, letterSpacing: -0.5,
                    decoration: TextDecoration.none, height: 1.1)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.surface.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: AppTheme.surface.withValues(alpha: 0.10)),
              ),
              child: Text(tagline,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                      color: _kText.withValues(alpha: 0.85),
                      decoration: TextDecoration.none)),
            ),
          ],
        )),
        const SizedBox(width: 12),

        // Score bubble
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_kSurfAlt, _kSurf],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: accent.withValues(alpha: 0.35), width: 1.5),
            boxShadow: [
              BoxShadow(color: dark.withValues(alpha: 0.35),
                  blurRadius: 0, offset: const Offset(0, 3)),
            ],
          ),
          child: Column(children: [
            Text('$score',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900,
                    color: accent, letterSpacing: -1,
                    decoration: TextDecoration.none)),
            Text('poin',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700,
                    color: accent.withValues(alpha: 0.50),
                    letterSpacing: 0.5,
                    decoration: TextDecoration.none)),
          ]),
        ),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// LEADERBOARD HEADER
// ════════════════════════════════════════════════════════════════
class _LeaderboardHeader extends StatelessWidget {
  final int count;
  const _LeaderboardHeader({required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      // Accent bar
      Container(width: 3, height: 16,
          decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [_kGold, _kBronze],
                  begin: Alignment.topCenter, end: Alignment.bottomCenter),
              borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 10),
      const Text('KLASEMEN AKHIR',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900,
              letterSpacing: 1.6, color: _kText,
              decoration: TextDecoration.none)),
      const Spacer(),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.surface.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _kBorder),
        ),
        child: Text('$count pemain',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                color: _kText.withValues(alpha: 0.45),
                decoration: TextDecoration.none)),
      ),
    ]);
  }
}

// ════════════════════════════════════════════════════════════════
// PLAYER ROW
// ════════════════════════════════════════════════════════════════
class _PlayerRow extends StatefulWidget {
  final int rank, score, maxScore;
  final String name;
  final bool isMe;

  final String? avatar;
  const _PlayerRow({this.avatar, required this.rank, required this.name,
    required this.score, required this.isMe, required this.maxScore});

  @override State<_PlayerRow> createState() => _PlayerRowState();
}

class _PlayerRowState extends State<_PlayerRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _barCtrl;

  @override
  void initState() {
    super.initState();
    _barCtrl = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 800));
  }
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _barCtrl.value = 1;
      return;
    }
    if (_started) return;
    _started = true;
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted && !_barCtrl.isCompleted) _barCtrl.forward();
    });
  }

  @override void dispose() { _barCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final rank     = widget.rank;
    final isTop3   = rank <= 3;
    final accent   = _rankAccent(rank);
    final av       = _avColor(widget.name);
    final ratio    = (widget.score / widget.maxScore).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: widget.isMe
            ? _kTeal.withValues(alpha: 0.08)
            : isTop3
            ? accent.withValues(alpha: 0.05)
            : _kSurf,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.isMe
              ? _kTeal.withValues(alpha: 0.35)
              : isTop3
              ? accent.withValues(alpha: 0.18)
              : _kBorder,
          width: widget.isMe ? 1.5 : 1.0,
        ),
        boxShadow: [
          if (widget.isMe)
            BoxShadow(color: _kTeal.withValues(alpha: 0.12),
                blurRadius: 12, offset: const Offset(0, 4)),
          BoxShadow(color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 0, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(children: [

        // Rank indicator
        SizedBox(
          width: 34,
          child: isTop3
              ? EmojiText(_emojiForRank(rank),
              style: TextStyle(fontSize: rank == 1 ? 22 : 17),
              textAlign: TextAlign.center)
              : Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              gradient: widget.isMe
                  ? const LinearGradient(
                  colors: [_kTealLt, _kTealDk])
                  : null,
              color: widget.isMe ? null
                  : AppTheme.surface.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                  color: widget.isMe
                      ? _kTealDk.withValues(alpha: 0.40)
                      : AppTheme.surface.withValues(alpha: 0.09)),
            ),
            child: Center(child: Text('$rank',
                style: TextStyle(fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: widget.isMe
                        ? AppTheme.surface
                        : _kText.withValues(alpha: 0.55),
                    decoration: TextDecoration.none))),
          ),
        ),
        const SizedBox(width: 10),

        // Avatar
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [av, _darken(av)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            shape: BoxShape.circle,
            border: Border.all(
                color: AppTheme.surface.withValues(alpha: 0.15), width: 1.5),
            boxShadow: [BoxShadow(color: _darken(av).withValues(alpha: 0.45),
                blurRadius: 0, offset: const Offset(0, 2))],
          ),
          child: widget.avatar != null
              ? PlayerPortrait(widget.avatar!, size: 36)
              : Center(child: Text(_initials(widget.name),
              style: const TextStyle(color: AppTheme.surface, fontSize: 13,
                  fontWeight: FontWeight.w900,
                  decoration: TextDecoration.none))),
        ),
        const SizedBox(width: 10),

        // Name + bar
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Flexible(child: Text(widget.name,
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700,
                      color: widget.isMe ? _kTealLt
                          : _kText.withValues(alpha: 0.90),
                      decoration: TextDecoration.none),
                  overflow: TextOverflow.ellipsis)),
              if (widget.isMe) ...[
                const SizedBox(width: 6),
                _Chip(label: 'Kamu', color: _kTeal),
              ] else if (isTop3) ...[
                const SizedBox(width: 6),
                _Chip(label: ['🥇 Juara', '🥈 2nd', '🥉 3rd'][rank - 1],
                    color: accent),
              ],
            ]),
            const SizedBox(height: 6),

            // Animated score bar
            AnimatedBuilder(
              animation: _barCtrl,
              builder: (_, _) {
                final animRatio = CurvedAnimation(
                    parent: _barCtrl, curve: Curves.easeOutCubic).value;
                final barColor = isTop3 ? accent
                    : widget.isMe ? _kTeal : Color(0x4DF3EEDF);

                return Stack(children: [
                  Container(height: 5,
                      decoration: BoxDecoration(
                          color: AppTheme.surface.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(3))),
                  FractionallySizedBox(
                    widthFactor: (ratio * animRatio).clamp(0.0, 1.0),
                    child: Container(height: 5,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: [barColor,
                                _darken(barColor, 0.08)]),
                          borderRadius: BorderRadius.circular(3),
                          boxShadow: [BoxShadow(
                              color: barColor.withValues(alpha: 0.45),
                              blurRadius: 4)],
                        )),
                  ),
                ]);
              },
            ),
          ],
        )),
        const SizedBox(width: 12),

        // Score
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${widget.score}',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  color: isTop3 ? accent
                      : widget.isMe ? _kTealLt
                      : _kText.withValues(alpha: 0.80),
                  decoration: TextDecoration.none)),
          Text('pts',
              style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w600,
                  color: AppTheme.surface.withValues(alpha: 0.28),
                  decoration: TextDecoration.none)),
        ]),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label; final Color color;
  const _Chip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.30), width: 1.2),
      ),
      child: EmojiText(label,
          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800,
              color: color, decoration: TextDecoration.none)),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// STATS ROW
// ════════════════════════════════════════════════════════════════
class _StatsRow extends StatelessWidget {
  final int rounds, players, topScore;
  const _StatsRow({required this.rounds, required this.players,
    required this.topScore});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          _kGold.withValues(alpha: 0.08),
          _kGold.withValues(alpha: 0.03),
          Colors.transparent,
        ], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: _kGold.withValues(alpha: 0.18), width: 1.5),
        boxShadow: [BoxShadow(
            color: _kGoldDk.withValues(alpha: 0.25),
            blurRadius: 0, offset: const Offset(0, 2.5))],
      ),
      child: Row(children: [
        _StatCell(icon: '📝', label: 'Total Soal', value: '$rounds'),
        _StatDivider(),
        _StatCell(icon: '👥', label: 'Peserta', value: '$players'),
        _StatDivider(),
        _StatCell(icon: '⚡', label: 'Skor Tertinggi', value: '$topScore'),
      ]),
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
      width: 1, height: 38,
      color: AppTheme.surface.withValues(alpha: 0.08));
}

class _StatCell extends StatelessWidget {
  final String icon, label, value;
  const _StatCell({required this.icon, required this.label,
    required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(children: [
      EmojiText(icon, style: const TextStyle(fontSize: 20)),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontSize: 20,
          fontWeight: FontWeight.w900, color: _kGold,
          decoration: TextDecoration.none)),
      EmojiText(label,
          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600,
              color: _kText.withValues(alpha: 0.40),
              decoration: TextDecoration.none),
          textAlign: TextAlign.center),
    ]),
  );
}

// ════════════════════════════════════════════════════════════════
// RETURN BUTTON
// ════════════════════════════════════════════════════════════════
class _ReturnBtn extends StatefulWidget {
  final VoidCallback onTap;
  const _ReturnBtn({required this.onTap});
  @override State<_ReturnBtn> createState() => _ReturnBtnState();
}

class _ReturnBtnState extends State<_ReturnBtn> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        setState(() => _down = true);
      },
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(0, _down ? 3.5 : 0, 0),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _down
                ? [_kTealDk, _kTealDk]
                : [_kTealLt, _kTealDk],
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: AppTheme.surface.withValues(alpha: 0.14), width: 1.0),
          boxShadow: _down ? [] : [
            const BoxShadow(color: _kTealDk,
                blurRadius: 0, offset: Offset(0, 4)),
            BoxShadow(
                color: _kTeal.withValues(alpha: 0.30),
                blurRadius: 16, offset: const Offset(0, 8)),
          ],
        ),
        child: Stack(children: [
          // Inner gloss
          Positioned(top: 0, left: 0, right: 0,
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  AppTheme.surface.withValues(alpha: 0.18),
                  AppTheme.surface.withValues(alpha: 0.0),
                ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18)),
              ),
            ),
          ),
          const Center(child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmojiText('🏠', style: TextStyle(fontSize: 17)),
              SizedBox(width: 9),
              Text('Kembali ke Ruang',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900,
                      color: AppTheme.surface,
                      decoration: TextDecoration.none)),
            ],
          )),
        ]),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// STARFIELD BACKGROUND
// ════════════════════════════════════════════════════════════════
class _Starfield extends StatefulWidget {
  const _Starfield();
  @override State<_Starfield> createState() => _StarfieldState();
}

class _StarfieldState extends State<_Starfield>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  static final _rng  = math.Random(42);
  static final _data = List.generate(80, (_) => [
    _rng.nextDouble(), _rng.nextDouble(),
    _rng.nextDouble() * 1.8 + 0.4,
    _rng.nextDouble(),
  ]);

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this,
        duration: const Duration(seconds: 5))..repeat(reverse: true);
  }
  @override void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) => CustomPaint(
        painter: _StarPainter(t: _c.value, stars: _data),
        child: const SizedBox.expand()),
  );
}

class _StarPainter extends CustomPainter {
  final double t;
  final List<List<double>> stars;
  const _StarPainter({required this.t, required this.stars});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final s in stars) {
      final phase = (s[3] + t * 0.25) % 1.0;
      final a = 0.03 + (math.sin(phase * math.pi * 2 + s[0] * 8) * 0.5 + 0.5) * 0.08;
      paint.color = AppTheme.surface.withValues(alpha: a.clamp(0.0, 1.0));
      canvas.drawCircle(
          Offset(s[0] * size.width, s[1] * size.height), s[2], paint);
    }
  }

  @override bool shouldRepaint(_StarPainter o) => o.t != t;
}

// ════════════════════════════════════════════════════════════════
// CONFETTI SYSTEM
// ════════════════════════════════════════════════════════════════
class _Confetto {
  final double x, startY, size, speed, wobble, wobbleSpd, rot, rotSpd;
  final Color color;
  final bool isRect;

  _Confetto({required math.Random rng})
      : x        = rng.nextDouble(),
        startY   = -0.04 - rng.nextDouble() * 0.40,
        size     = 4.0 + rng.nextDouble() * 9.0,
        speed    = 0.14 + rng.nextDouble() * 0.24,
        wobble   = rng.nextDouble() * 0.045,
        wobbleSpd= 1.5 + rng.nextDouble() * 3.5,
        rot      = rng.nextDouble() * math.pi * 2,
        rotSpd   = (rng.nextDouble() - 0.5) * 5.0,
        isRect   = rng.nextBool(),
        color    = _kConfPal[rng.nextInt(_kConfPal.length)];
}

const _kConfPal = [
  AppTheme.quizGold, Color(0xFFF472B6), Color(0xFF34D399),
  Color(0xFF60A5FA), Color(0xFFA78BFA), Color(0xFFFB923C),
  Color(0xFF2B9AA1), Color(0xFFEF4444), Color(0xFFFFFFFF),
  Color(0xFFFDE68A), Color(0xFF6EE7B7),
];

class _ConfettiPainter extends CustomPainter {
  final List<_Confetto> confetti;
  final double progress;
  const _ConfettiPainter({required this.confetti, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final p = Paint()..style = PaintingStyle.fill;
    for (final c in confetti) {
      final y = c.startY + progress * c.speed;
      if (y < -0.05 || y > 1.12) continue;
      final cx  = c.x + math.sin(progress * c.wobbleSpd * math.pi * 2) * c.wobble;
      final alpha = progress < 0.1 ? progress / 0.1
          : progress > 0.75 ? (1.0 - (progress - 0.75) / 0.25) : 1.0;
      p.color = c.color.withValues(alpha: alpha.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(cx * size.width, y * size.height);
      canvas.rotate(c.rot + progress * c.rotSpd);
      if (c.isRect) {
        canvas.drawRect(
            Rect.fromCenter(center: Offset.zero,
                width: c.size, height: c.size * 0.45), p);
      } else {
        canvas.drawCircle(Offset.zero, c.size * 0.5, p);
      }
      canvas.restore();
    }
  }

  @override bool shouldRepaint(_ConfettiPainter o) => o.progress != progress;
}