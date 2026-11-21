// lib/screens/chat/host_controls.dart
//
// ╔══════════════════════════════════════════════════════════╗
// ║  SUNNY QUIZ ARENA — Host Controls v3                    ║
// ║  Menu Host · Kick Dialog · Confirm Dialog               ║
// ║  Redesign: Light Gamification · Hard Shadow · Energik   ║
// ╚══════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/screens/main/home_screen.dart';
import 'package:guessinchat/app_theme.dart';

// ─────────────────────────────────────────────────────────────
// MIXIN
// ─────────────────────────────────────────────────────────────

mixin HostControlsMixin<T extends StatefulWidget> on State<T> {
  String get roomCode;
  String get userName;
  String get roomName;
  String get currentUserId => _sb.auth.currentUser?.id ?? '';
  List<String> get onlinePlayers;

  void onShowTournamentSetup();
  void showSnack(String msg);
  Color avatarColorForSender(String name);
  String initialsFor(String name);

  /// Override ke false di BasicChatScreen agar menu tournament tidak muncul.
  bool get showTournamentMenuOption => false;

  SupabaseClient get _sb => Supabase.instance.client;

  // ── MENU HOST ──────────────────────────────────────────────
  void showHostMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _HostMenuSheet(
        showTournament: showTournamentMenuOption,
        onTournament: () {
          Navigator.pop(ctx);
          onShowTournamentSetup();
        },
        onReset: () async {
          Navigator.pop(ctx);
          final ok = await confirmDialog(
            'Reset Skor?',
            'Semua skor di ruangan ini akan dihapus. Lanjutkan?',
            confirmLabel: 'Reset',
            isDestructive: true,
          );
          if (!ok) return;
          try {
            await _sb.rpc('host_reset_scores', params: {
              'p_room_code': roomCode,
              'p_host_id': currentUserId,
            });
          } catch (e) {
            // Fallback untuk database lama yang belum dimigrasi.
            await _sb.rpc('host_reset_scores', params: {
              'p_room_code': roomCode,
              'p_host_name': userName,
            });
          }
        },
        onKick: () {
          Navigator.pop(ctx);
          showKickDialog();
        },
        onDelete: () async {
          Navigator.pop(ctx);
          final ok = await confirmDialog(
            'Hapus Ruangan?',
            'Ruangan "$roomName" akan dihapus permanen.',
            confirmLabel: 'Hapus',
            isDestructive: true,
          );
          if (!ok) return;

          try {
            await _sb.rpc('delete_room', params: {
              'p_room_code': roomCode,
              'p_host_id': currentUserId,
            });
          } catch (_) {
            try {
              final sessions = await _sb
                  .from('quiz_sessions')
                  .select('id')
                  .eq('room_code', roomCode);
              for (final s in (sessions as List)) {
                await _sb
                    .from('quiz_answers')
                    .delete()
                    .eq('session_id', s['id']);
              }
              await _sb.from('quiz_sessions').delete().eq('room_code', roomCode);
              await _sb.from('scores').delete().eq('room_code', roomCode);
              await _sb.from('messages').delete().eq('room_code', roomCode);
              await _sb.from('presence').delete().eq('room_code', roomCode);
              await _sb.from('rooms').delete().eq('code', roomCode);
            } catch (e) {
              debugPrint('Gagal hapus room: $e');
              if (mounted) showSnack('Gagal menghapus ruangan: $e');
              return;
            }
          }

          if (mounted) {
            Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const HomeScreen()));
          }
        },
      ),
    );
  }

  // ── KICK DIALOG ────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> _loadKickTargets() async {
    final rows = await _sb
        .from('presence')
        .select('player_name, user_id, last_seen')
        .eq('room_code', roomCode);

    final cutoff = DateTime.now().subtract(const Duration(seconds: 45));
    final seen = <String>{};
    final result = <Map<String, dynamic>>[];

    for (final raw in (rows as List)) {
      final r = Map<String, dynamic>.from(raw as Map);
      final name = r['player_name'] as String? ?? '';
      final uid = r['user_id'] as String? ?? '';
      if (name.isEmpty) continue;

      final isMe = currentUserId.isNotEmpty ? uid == currentUserId : name == userName;
      if (isMe) continue;

      final lastSeen = DateTime.tryParse(r['last_seen'] as String? ?? '');
      if (lastSeen != null && lastSeen.isBefore(cutoff)) continue;

      // Dedupe by uid kalau ada; fallback nama untuk guest lama.
      final key = uid.isNotEmpty ? 'uid:$uid' : 'name:$name';
      if (seen.add(key)) result.add(r);
    }
    return result;
  }

  Future<void> showKickDialog() async {
    final others = await _loadKickTargets();
    if (!mounted) return;
    if (others.isEmpty) {
      showSnack('Tidak ada pemain lain yang online.');
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.error.withValues(alpha: 0.18),
                    AppTheme.error.withValues(alpha: 0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: AppTheme.error.withValues(alpha: 0.30), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.error.withValues(alpha: 0.20),
                    blurRadius: 0,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Center(
                  child: Text('🚪', style: TextStyle(fontSize: 26))),
            ),
            const SizedBox(height: 14),
            const Text(
              'Keluarkan Pemain',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.4),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pilih pemain yang ingin dikeluarkan',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textHint),
            ),
            const SizedBox(height: 18),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: others.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final target = others[i];
                  final name = target['player_name'] as String? ?? 'Pemain';
                  final targetUserId = target['user_id'] as String? ?? '';
                  final color = avatarColorForSender(name);
                  final shortId = targetUserId.length > 8
                      ? targetUserId.substring(0, 8)
                      : targetUserId;
                  final ini = initialsFor(name);
                  final isEmoji = ini.runes.any((r) => r > 0xFF);
                  final colorDark = HSLColor.fromColor(color)
                      .withLightness(
                      (HSLColor.fromColor(color).lightness - 0.18)
                          .clamp(0.0, 1.0))
                      .toColor();

                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: const Color(0xFFE2E8F0), width: 1.5),
                    ),
                    child: Row(children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [color, colorDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: colorDark.withValues(alpha: 0.40),
                              blurRadius: 0,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(ini,
                              style: TextStyle(
                                  fontSize: isEmoji ? 18 : 13,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white)),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(name,
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary)),
                            if (targetUserId.isNotEmpty)
                              Text('ID: $shortId…',
                                  style: const TextStyle(
                                      fontSize: 10,
                                      color: AppTheme.textHint)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          Navigator.pop(ctx);
                          try {
                            await _sb.rpc('host_kick_player', params: {
                              'p_room_code': roomCode,
                              'p_host_id': currentUserId,
                              if (targetUserId.isNotEmpty) 'p_target_user_id': targetUserId,
                              if (targetUserId.isEmpty) 'p_target_name': name,
                            });
                            showSnack('$name telah dikeluarkan.');
                          } catch (e) {
                            debugPrint('host_kick_player gagal: $e');
                            showSnack('Gagal mengeluarkan $name: $e');
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppTheme.error, Color(0xFFB91C1C)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(11),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.error.withValues(alpha: 0.30),
                                blurRadius: 0,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Text('Kick',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white)),
                        ),
                      ),
                    ]),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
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
                child: const Text('Tutup',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── CONFIRM DIALOG ─────────────────────────────────────────
  Future<bool> confirmDialog(
      String title,
      String content, {
        String confirmLabel = 'Lanjutkan',
        bool isDestructive = false,
      }) async {
    return await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Icon
            Container(
              width: 60, height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDestructive
                      ? [
                    AppTheme.error.withValues(alpha: 0.15),
                    AppTheme.error.withValues(alpha: 0.07),
                  ]
                      : [
                    AppTheme.primary.withValues(alpha: 0.12),
                    AppTheme.primary.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDestructive
                      ? AppTheme.error.withValues(alpha: 0.28)
                      : AppTheme.primary.withValues(alpha: 0.22),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isDestructive ? AppTheme.error : AppTheme.primary)
                        .withValues(alpha: 0.20),
                    blurRadius: 0,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: Text(isDestructive ? '⚠️' : '❓',
                    style: const TextStyle(fontSize: 26)),
              ),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.4)),
            const SizedBox(height: 8),
            Text(content,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.textSecondary,
                    height: 1.5)),
            const SizedBox(height: 22),
            Row(children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFF1F5F9),
                    foregroundColor: AppTheme.textSecondary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Batal',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SolidButton(
                  label: confirmLabel,
                  color: isDestructive ? AppTheme.error : AppTheme.primary,
                  onTap: () => Navigator.pop(ctx, true),
                ),
              ),
            ]),
          ]),
        ),
      ),
    ) ??
        false;
  }
}

// ─────────────────────────────────────────────────────────────
// HOST MENU SHEET
// ─────────────────────────────────────────────────────────────

class _HostMenuSheet extends StatelessWidget {
  final bool showTournament;
  final VoidCallback onTournament;
  final VoidCallback onReset;
  final VoidCallback onKick;
  final VoidCallback onDelete;

  const _HostMenuSheet({
    required this.showTournament,
    required this.onTournament,
    required this.onReset,
    required this.onKick,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40, height: 4.5,
              margin: const EdgeInsets.only(top: 10, bottom: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.warningAmber, AppTheme.warning],
                ),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // Header
          Row(children: [
            Container(
              width: 50, height: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.warningAmber, AppTheme.warning],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.warning.withValues(alpha: 0.50),
                    blurRadius: 0,
                    offset: const Offset(0, 3),
                  ),
                  BoxShadow(
                    color: AppTheme.warning.withValues(alpha: 0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(children: [
                Positioned(
                  top: 0, left: 0, right: 0,
                  child: Container(
                    height: 18,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.30),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(16)),
                    ),
                  ),
                ),
                const Center(
                    child: Text('👑', style: TextStyle(fontSize: 24))),
              ]),
            ),
            const SizedBox(width: 14),
            const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Menu Host',
                  style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.4)),
              Text('Kelola ruangan ini',
                  style: TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textHint,
                      fontWeight: FontWeight.w500)),
            ]),
          ]),
          const SizedBox(height: 20),

          if (showTournament) ...[
            HostMenuItem(
              emoji: '🏆',
              emojiColor: AppTheme.warning,
              emojiBg: const Color(0xFFFEF3C7),
              shadowColor: AppTheme.warningBrown,
              title: 'Mode Turnamen',
              subtitle: 'Rangkaian soal otomatis + podium',
              onTap: onTournament,
            ),
            const SizedBox(height: 8),
          ],
          HostMenuItem(
            emoji: '🔄',
            emojiColor: AppTheme.primary,
            emojiBg: const Color(0xFFE0F2FE),
            shadowColor: AppTheme.primaryDark,
            title: 'Reset Semua Skor',
            subtitle: 'Hapus poin semua pemain di ruangan ini',
            onTap: onReset,
          ),
          const SizedBox(height: 8),
          HostMenuItem(
            emoji: '🚪',
            emojiColor: AppTheme.orange,
            emojiBg: const Color(0xFFFFF7ED),
            shadowColor: const Color(0xFFC2410C),
            title: 'Keluarkan Pemain',
            subtitle: 'Pilih pemain yang akan dikick',
            onTap: onKick,
          ),
          const SizedBox(height: 8),
          HostMenuItem(
            emoji: '🗑️',
            emojiColor: AppTheme.error,
            emojiBg: const Color(0xFFFEE2E2),
            shadowColor: const Color(0xFFB91C1C),
            title: 'Hapus Ruangan',
            subtitle: 'Tutup ruangan untuk semua pemain',
            titleColor: AppTheme.error,
            onTap: onDelete,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// HOST MENU ITEM WIDGET
// ─────────────────────────────────────────────────────────────

class HostMenuItem extends StatefulWidget {
  final String emoji;
  final Color emojiColor;
  final Color emojiBg;
  final Color? shadowColor;
  final String title;
  final String subtitle;
  final Color? titleColor;
  final VoidCallback onTap;

  const HostMenuItem({
    super.key,
    required this.emoji,
    required this.emojiColor,
    required this.emojiBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.titleColor,
    this.shadowColor,
  });

  @override
  State<HostMenuItem> createState() => _HostMenuItemState();
}

class _HostMenuItemState extends State<HostMenuItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final shadow = widget.shadowColor ?? widget.emojiColor;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _pressed ? 2.0 : 0, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _pressed
                ? widget.emojiColor.withValues(alpha: 0.35)
                : const Color(0xFFE2E8F0),
            width: 1.5,
          ),
          boxShadow: _pressed
              ? []
              : [
            BoxShadow(
              color: shadow.withValues(alpha: 0.22),
              blurRadius: 0,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: AppTheme.shadow.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(children: [
          // Emoji icon
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: widget.emojiBg,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                  color: widget.emojiColor.withValues(alpha: 0.22), width: 1.5),
            ),
            child: Center(
                child:
                Text(widget.emoji, style: const TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title,
                      style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: widget.titleColor ?? AppTheme.textPrimary,
                          letterSpacing: -0.2)),
                  const SizedBox(height: 2),
                  Text(widget.subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textHint)),
                ]),
          ),
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
            ),
            child: const Icon(Icons.chevron_right_rounded,
                color: AppTheme.textMuted, size: 17),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// APP BAR ACTION BUTTON
// ─────────────────────────────────────────────────────────────

class AppBarAction extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final Color? activeColor;

  const AppBarAction({
    super.key,
    required this.child,
    required this.onTap,
    this.activeColor,
  });

  @override
  State<AppBarAction> createState() => _AppBarActionState();
}

class _AppBarActionState extends State<AppBarAction> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: _pressed
              ? (widget.activeColor?.withValues(alpha: 0.10) ??
              const Color(0xFFEFF2F6))
              : const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _pressed
                ? (widget.activeColor?.withValues(alpha: 0.35) ??
                AppTheme.primary.withValues(alpha: 0.25))
                : const Color(0xFFE2E8F0),
            width: 1.5,
          ),
          boxShadow: _pressed
              ? []
              : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(child: widget.child),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// SOLID BUTTON HELPER
// ─────────────────────────────────────────────────────────────

class _SolidButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _SolidButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(color)
        .withLightness(
        (HSLColor.fromColor(color).lightness - 0.18).clamp(0.0, 1.0))
        .toColor();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, dark],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: dark.withValues(alpha: 0.50),
              blurRadius: 0,
              offset: const Offset(0, 3),
            ),
            BoxShadow(
              color: color.withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(children: [
          Positioned(
            top: 0, left: 0, right: 0,
            child: Container(
              height: 10,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(14)),
              ),
            ),
          ),
          Center(
            child: Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: Colors.white)),
          ),
        ]),
      ),
    );
  }
}