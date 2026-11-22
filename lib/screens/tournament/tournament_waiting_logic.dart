// lib/screens/tournament/tournament_waiting_logic.dart
//
// Logika ruang tunggu turnamen — dipisah dari _TCSState
// agar file tournament_screen.dart lebih ringkas.
//
// Mixin ini mengelola:
//   • Presence polling (8 detik) + realtime subscription
//   • Ready toggle  (_toggleReady)
//   • Room state subscribe + load (_loadRoomState / _subscribeRoom)
//   • Update info turnamen berikutnya (_updateNextInfo)
//   • Sheet edit info  (_showEditInfoSheet)
//   • Computed helpers: _activePlayers, _readyCount, _canStart
//
// Di-mix ke _TCSState:
//   class _TCSState extends State<TournamentScreen>
//       with TickerProviderStateMixin,
//            QuizControllerMixin, TournamentMixin, HostControlsMixin,
//            TournamentWaitingLogicMixin { ... }

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../shared/quiz_controller.dart';
import 'package:guessinchat/widgets/game_art.dart';

// ── Warna tema ────────────────────────────────────────────────
const _kRed     = Color(0xFFDC2626);
const _kRedDk   = Color(0xFF7F1D1D);
const _kYellow  = Color(0xFFFBBF24);
const _kYellDk  = Color(0xFFD97706);
const _kGreen   = Color(0xFF10B981);
const _kGreenDk = Color(0xFF065F46);

Color _tDarken(Color c, [double a = 0.15]) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness - a).clamp(0.0, 1.0)).toColor();
}

// ─────────────────────────────────────────────────────────────
// MIXIN
// ─────────────────────────────────────────────────────────────

mixin TournamentWaitingLogicMixin<T extends StatefulWidget>
on State<T>, QuizControllerMixin<T> {

  final _wSb = Supabase.instance.client;

  // ── Channels & timers ────────────────────────────────────
  Timer?           _wPresTimer;
  RealtimeChannel? _wPresChannel;
  RealtimeChannel? _wRoomChannel;

  // ── State — harus punya backing field di _TCSState ───────
  List<Map<String, dynamic>> get presenceRows;
  set presenceRows(List<Map<String, dynamic>> v);

  String get hostName;
  set hostName(String v);

  bool get isReadyWait;
  set isReadyWait(bool v);

  bool get tournamentModeWait;
  set tournamentModeWait(bool v);

  int  get tournamentTotalWait;
  set tournamentTotalWait(int v);

  int  get tournamentCurrWait;
  set tournamentCurrWait(int v);

  String get nextCatWait;
  set nextCatWait(String v);

  String get nextDiffWait;
  set nextDiffWait(String v);

  int  get nextTotalWait;
  set nextTotalWait(int v);

  // ── Computed ─────────────────────────────────────────────
  bool get isHostWait => hostName == userName;

  List<Map<String, dynamic>> get activePlayers {
    final cutoff = DateTime.now().subtract(const Duration(seconds: 45));
    return presenceRows.where((r) {
      final ls = r['last_seen'] as String?;
      if (ls == null || ls.isEmpty) return true;
      try { return DateTime.parse(ls).isAfter(cutoff); }
      catch (_) { return true; }
    }).toList();
  }

  int  get readyCount => activePlayers.where((r) => r['is_ready'] == true).length;
  int  get totalCount => activePlayers.length;
  bool get canStart   => totalCount >= 2 && readyCount == totalCount;

  // ── Init / Dispose ────────────────────────────────────────
  void initWaitingLogic() {
    _loadHost();
    _loadRoomState();
    _subscribeRoom();
    _startPresencePolling();
  }

  void disposeWaitingLogic() {
    _wPresTimer?.cancel();
    _wPresChannel?.unsubscribe();
    _wRoomChannel?.unsubscribe();
  }

  // ── Host ─────────────────────────────────────────────────
  Future<void> _loadHost() async {
    try {
      final d = await _wSb.from('rooms')
          .select('host_name').eq('code', roomCode).maybeSingle();
      if (!mounted || d == null) return;
      setState(() => hostName = d['host_name'] as String? ?? '');
    } catch (e) { debugPrint('loadHost: $e'); }
  }

  // ── Presence polling ──────────────────────────────────────
  void _startPresencePolling() {
    _refreshPresence();
    _wPresTimer = Timer.periodic(
        const Duration(seconds: 8), (_) => _refreshPresence());

    _wPresChannel = _wSb.channel('wait_pres_$roomCode')
        .onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public', table: 'presence',
      filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'room_code', value: roomCode),
      callback: (_) => _refreshPresence(),
    ).subscribe();
  }

  Future<void> _refreshPresence() async {
    try {
      final rows = await _wSb.from('presence')
          .select('player_name, user_id, is_ready, last_seen')
          .eq('room_code', roomCode);
      if (!mounted) return;
      setState(() =>
      presenceRows = List<Map<String, dynamic>>.from(rows as List));
    } catch (e) { debugPrint('refreshPresence: $e'); }
  }

  // ── Ready toggle ──────────────────────────────────────────
  Future<void> toggleReadyWait() async {
    final nv = !isReadyWait;
    setState(() => isReadyWait = nv);
    try {
      await _wSb.from('presence')
          .update({'is_ready': nv})
          .eq('room_code', roomCode)
          .eq('player_name', userName);
      await _refreshPresence();
    } catch (e) {
      setState(() => isReadyWait = !nv);
      debugPrint('toggleReady: $e');
    }
  }

  // ── Room state ────────────────────────────────────────────
  void _subscribeRoom() {
    _wRoomChannel = _wSb.channel('wait_room_$roomCode')
        .onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public', table: 'rooms',
      callback: (payload) {
        final code = payload.newRecord['code'] as String?;
        if (code != null && code != roomCode) return;
        _loadRoomState();
      },
    ).subscribe();
  }

  Future<void> _loadRoomState() async {
    try {
      final d = await _wSb.from('rooms')
          .select('host_name, tournament_mode, tournament_total, '
          'tournament_current, next_tournament_category, '
          'next_tournament_difficulty')
          .eq('code', roomCode).maybeSingle();
      if (!mounted || d == null) return;
      setState(() {
        hostName            = d['host_name']                as String? ?? hostName;
        tournamentModeWait  = d['tournament_mode']          as bool?   ?? false;
        tournamentTotalWait = d['tournament_total']         as int?    ?? 5;
        tournamentCurrWait  = d['tournament_current']       as int?    ?? 0;
        nextCatWait         = d['next_tournament_category'] as String? ?? '';
        nextDiffWait        = d['next_tournament_difficulty'] as String? ?? 'mudah';
        if (!tournamentModeWait)
          nextTotalWait     = d['tournament_total']         as int?    ?? 5;
      });
    } catch (e) { debugPrint('loadRoomState: $e'); }
  }

  // ── Update info (host only) ───────────────────────────────
  Future<void> updateNextInfo(String cat, String diff, int total) async {
    setState(() {
      nextCatWait   = cat;
      nextDiffWait  = diff;
      nextTotalWait = total;
    });
    try {
      await _wSb.from('rooms').update({
        'next_tournament_category':   cat,
        'next_tournament_difficulty': diff,
        'tournament_total':           total,
      }).eq('code', roomCode);
    } catch (e) { debugPrint('updateNextInfo: $e'); }
  }

  // ── Edit info sheet (host only) ───────────────────────────
  void showEditInfoSheet(BuildContext ctx) {
    String sc = nextCatWait.isNotEmpty  ? nextCatWait  : '🌍 Umum';
    String sd = nextDiffWait.isNotEmpty ? nextDiffWait : 'mudah';
    int    st = nextTotalWait > 0       ? nextTotalWait : 5;

    const cats = [
      '🌍 Umum','🔬 Sains','🎬 Hiburan','⚽ Olahraga',
      '🏛️ Sejarah','🇮🇩 Indonesia','🍔 Makanan','🌿 Alam',
      '🎮 Game','💻 Teknologi','🎵 Musik','📚 Sastra',
      '🧠 Logika','🌏 Geografi','🎨 Seni','🚀 Luar Angkasa',
    ];
    const diffs = [
      ('mudah',  '⭐', 'Mudah',  _kGreen),
      ('sedang', '⚡', 'Sedang', _kYellow),
      ('sulit',  '🔥', 'Sulit',  _kRed),
    ];
    const totals = [3, 5, 7, 10];

    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (sheetCtx, setM) => Container(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.80),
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
                  EmojiText('🏆', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 8),
                  Text('Info Turnamen Berikutnya',
                      style: TextStyle(fontSize: 16,
                          fontWeight: FontWeight.w800, color: Colors.white)),
                ])),
            Flexible(child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              children: [
                // Jumlah soal
                const _TWLabel('JUMLAH SOAL'), const SizedBox(height: 8),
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
                                  : Colors.transparent, width: 2)),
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

                // Kesulitan
                const _TWLabel('KESULITAN'), const SizedBox(height: 8),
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
                        Text(d.$2, style: const TextStyle(fontSize: 22)),
                        const SizedBox(height: 4),
                        Text(d.$3, style: TextStyle(fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: sd == d.$1 ? d.$4 : Colors.white54)),
                      ]),
                    ),
                  ),
                ))).toList()),
                const SizedBox(height: 16),

                // Kategori
                const _TWLabel('KATEGORI'), const SizedBox(height: 8),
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
                              ? _kYellow.withValues(alpha: 0.15)
                              : Colors.white10,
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

                // Simpan
                GestureDetector(
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    updateNextInfo(sc, sd, st);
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
                    child: const Center(child: EmojiText('✅ Simpan',
                        style: TextStyle(fontSize: 15,
                            fontWeight: FontWeight.w800, color: Colors.white))),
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

// ── Label helper ─────────────────────────────────────────────
class _TWLabel extends StatelessWidget {
  final String text;
  const _TWLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
          color: Colors.white38, letterSpacing: 1));
}