// lib/screens/basic/basic_host_controls.dart
//
// Logika host khusus ruang BIASA (non-turnamen).
// Di-mix ke BasicChatScreenState bersama HostControlsMixin.
//
// Tanggung jawab:
//   • showTournamentMenuOption → false  (sembunyikan menu 🏆)
//   • showQuizDialog() — entry point terpadu:
//       host   → sheet pilih kategori → getQuizQuestion()
//       non-host → sheet request → insert 🎯REQUEST: ke messages

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../shared/host_controls.dart';
import '../shared/quiz_controller.dart';
import 'basic_quiz_sheet.dart';
import 'package:guessinchat/app_theme.dart';

// ─────────────────────────────────────────────────────────────
// MIXIN
// ─────────────────────────────────────────────────────────────

mixin BasicHostControlsMixin<T extends StatefulWidget>
on State<T>, HostControlsMixin<T>, QuizControllerMixin<T> {

  // ── Sembunyikan opsi turnamen di menu host ────────────────
  @override
  bool get showTournamentMenuOption => false;

  // Disediakan oleh state konkret:  bool get isHost;
  bool get isHostBasic;

  // ── Entry point terpadu ───────────────────────────────────
  void showQuizDialog() {
    if (isHostBasic) {
      _showHostSheet();
    } else {
      _showRequestSheet();
    }
  }

  // ── Host: pilih kategori & langsung generate ──────────────
  void _showHostSheet() {
    String sc = selectedCategory,        slc = selectedCategoryLabel;
    String sd = selectedDifficulty,      sld = selectedDifficultyLabel,
        sdk = selectedDifficultyKey;
    int sqCount = 1; // jumlah soal yang diminta

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setM) => QuizSheet(
          title: '🎯 Pilih Soal',
          subtitle: 'Host — langsung generate',
          selectedCat: sc,
          selectedDiff: sdk,
          onCatChanged: (k, l) => setM(() { sc = k; slc = l; }),
          onDiffChanged: (k, l, lk) => setM(() { sd = k; sld = l; sdk = lk; }),
          btnLabel: sqCount == 1 ? '🚀 Generate Soal' : '🚀 Generate $sqCount Soal',
          btnColor: AppTheme.primary,
          questionCount: sqCount,
          onCountChanged: (n) => setM(() => sqCount = n),
          onConfirm: () {
            Navigator.pop(ctx);
            setState(() {
              selectedCategory        = sc;
              selectedCategoryLabel   = slc;
              selectedDifficulty      = sd;
              selectedDifficultyLabel = sld;
              selectedDifficultyKey   = sdk;
            });
            generateAndQueueQuestions(count: sqCount);
          },
        ),
      ),
    );
  }

  // ── Non-host: pilih kategori & kirim request ke host ─────
  void _showRequestSheet() {
    String sc = selectedCategory,        slc = selectedCategoryLabel;
    String sd = selectedDifficulty,      sld = selectedDifficultyLabel,
        sdk = selectedDifficultyKey;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setM) => QuizSheet(
          title: '🙋 Request Kuis',
          subtitle: 'Host akan menyetujui permintaanmu',
          selectedCat: sc,
          selectedDiff: sdk,
          onCatChanged: (k, l) => setM(() { sc = k; slc = l; }),
          onDiffChanged: (k, l, lk) => setM(() { sd = k; sld = l; sdk = lk; }),
          btnLabel: '📨 Kirim ke Host',
          btnColor: AppTheme.sky,
          onConfirm: () async {
            Navigator.pop(ctx);
            try {
              await Supabase.instance.client.from('messages').insert({
                'room_code': roomCode,
                'sender':    'Bot Kuis (AI)',
                'sender_id': 'bot',
                'text': '🎯REQUEST:${jsonEncode({
                  'requester':        userName,
                  'category':         sc,
                  'category_label':   slc,
                  'difficulty':       sd,
                  'difficulty_label': sld,
                  'difficulty_key':   sdk,
                })}',
                'is_bot': true,
              });
              showSnack('✅ Request terkirim ke host!');
            } catch (e) {
              showSnack('❌ Gagal kirim request: $e');
            }
          },
        ),
      ),
    );
  }
}