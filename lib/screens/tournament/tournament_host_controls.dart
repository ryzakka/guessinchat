// lib/screens/tournament/tournament_host_controls.dart
//
// Override host khusus ruang TURNAMEN.
// Di-mix ke _TCSState bersama HostControlsMixin (shared).
//
// Tanggung jawab:
//   • showTournamentMenuOption → true
//   • onShowTournamentSetup() — mulai turnamen dari nilai ruang tunggu
//     (_nextCat / _nextDiff / _nextTotal) TANPA dialog setup ulang
//
// _TCSState hanya perlu:
//   1. with … TournamentHostControlsMixin
//   2. override getter nextCatLabel / nextDiffKey / nextTotalCount

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../shared/host_controls.dart';
import '../shared/quiz_controller.dart';
import '../shared/tournament_controller.dart';
import '../shared/quiz_constants.dart';

mixin TournamentHostControlsMixin<T extends StatefulWidget>
on State<T>, HostControlsMixin<T>, QuizControllerMixin<T>, TournamentMixin<T> {

  // ── Tampilkan opsi turnamen di menu host ──────────────────
  @override
  bool get showTournamentMenuOption => true;

  // ── Disediakan oleh _TCSState ─────────────────────────────
  /// Kategori berikutnya dalam format label (misal: '🌍 Umum')
  String get nextCatLabel;
  /// Kesulitan berikutnya dalam format key  (misal: 'mudah')
  String get nextDiffKey;
  /// Jumlah soal berikutnya
  int    get nextTotalCount;

  // ── Mulai turnamen langsung dari state waiting room ───────
  @override
  void onShowTournamentSetup() {
    // Resolve kategori: label → key
    String catKey   = nextCatLabel.isNotEmpty ? nextCatLabel : '🌍 Umum';
    String catLabel = catKey;
    for (final c in kCategories) {
      if (c.$1 == nextCatLabel) { catKey = c.$2; catLabel = c.$1; break; }
    }

    // Resolve kesulitan: key → label & display key
    final diffRaw  = nextDiffKey.isNotEmpty ? nextDiffKey : 'mudah';
    String diffLabel = diffRaw;
    String diffKey   = diffRaw;
    for (final d in kDifficulties) {
      if (d.$3 == diffRaw) { diffLabel = d.$1; diffKey = d.$3; break; }
    }

    final total = nextTotalCount > 0 ? nextTotalCount : 5;
    final sb    = Supabase.instance.client;

    // Update state lokal via mixin setters
    setState(() {
      isTournamentMode        = true;
      tournamentCurrent       = 0;
      currentStreak           = 0;
      selectedCategory        = catKey;
      selectedCategoryLabel   = catLabel;
      selectedDifficulty      = diffKey;
      selectedDifficultyLabel = diffLabel;
      selectedDifficultyKey   = diffKey;
    });
    resetForNewTournament();
    onTournamentStarted(total, catLabel, diffLabel, diffKey);

    // Kirim sinyal START ke semua non-host lewat room_events,
    // agar event turnamen tidak bercampur dengan chat biasa.
    final payload = <String, dynamic>{
      'total': total,
      'category': catLabel,
      'difficulty': diffLabel,
      'difficulty_key': diffKey,
    };
    final uid = sb.auth.currentUser?.id;
    sb.from('room_events').insert({
      'room_code': roomCode,
      'event_type': 'tournament_start',
      'payload': payload,
      if (uid != null && uid.isNotEmpty) 'sender_id': uid,
    }).catchError((e) => debugPrint('START room_event error: $e'));

    sb.from('rooms').update({
      'tournament_mode':    true,
      'tournament_total':   total,
      'tournament_current': 0,
    }).eq('code', roomCode).catchError((_) {});

    // Beri jeda agar overlay non-host sempat render
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) resetAllReadyStatus();
    });
  }

  /// Hook — dipanggil setelah state diupdate, sebelum sinyal dikirim.
  /// Override di state konkret untuk set _tournamentTotal, _tScores, _showStart.
  void onTournamentStarted(
      int total, String catLabel, String diffLabel, String diffKey);
}