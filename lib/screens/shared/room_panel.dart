// lib/screens/shared/room_panel.dart
//
// ╔══════════════════════════════════════════════════════════╗
// ║  SUNNY QUIZ ARENA — Room Info Panel v4.2                ║
// ║  Tab Peserta · Tab Papan Skor                            ║
// ║  Redesign: BOMBASTIC · Gamifikasi · Interaktif · Cerah  ║
// ║  FIX: Sinkronisasi Skema DB + Aset Lengkap              ║
// ╚══════════════════════════════════════════════════════════╝

import 'package:flutter/material.dart';
import '../../widgets/galaxy_crew.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/widgets/game_feature_widgets.dart';
import 'package:guessinchat/widgets/game_art.dart';

// ════════════════════════════════════════════════════════════
// ROOM INFO PANEL
// ════════════════════════════════════════════════════════════

class RoomInfoPanel extends StatefulWidget {
  final String roomCode;
  final String myName;
  final String myUserId;
  final String hostName;
  final List<String> onlinePlayers;
  final Color Function(String) avatarColorForName;
  final String Function(String) initialsForName;
  final int initialTab;
  final void Function(String name, String id) onTapPlayer;

  const RoomInfoPanel({
    super.key,
    required this.roomCode,
    required this.myName,
    required this.myUserId,
    required this.hostName,
    required this.onlinePlayers,
    required this.avatarColorForName,
    required this.initialsForName,
    this.initialTab = 0,
    required this.onTapPlayer,
  });

  @override
  State<RoomInfoPanel> createState() => _RoomInfoPanelState();
}

class _RoomInfoPanelState extends State<RoomInfoPanel>
    with TickerProviderStateMixin {
  final _sb = Supabase.instance.client;
  late final TabController _tabCtrl;

  List _members = [];
  late Set<String> _online=widget.onlinePlayers.toSet();
  bool _loading = true;

  // Animasi masuk
  late final AnimationController _enterCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fetchData();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _enterCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      final Map<String, Map<String, dynamic>> playersMap = {};

      String keyFor(String name, String uid) {
        final cleanUid = uid.trim();
        if (cleanUid.isNotEmpty) return 'uid:$cleanUid';
        return 'name:${name.trim().toLowerCase()}';
      }

      void upsertPlayer({
        required String name,
        String uid = '',
        int? score,
        String? emoji,
        String? role,
        String? status,
      }) {
        final cleanName = name.trim();
        if (cleanName.isEmpty) return;

        final cleanUid = uid.trim();
        final newKey = keyFor(cleanName, cleanUid);
        final oldNameKey = keyFor(cleanName, '');

        final existing = playersMap[newKey] ??
            (cleanUid.isNotEmpty ? playersMap.remove(oldNameKey) : null) ??
            <String, dynamic>{
              'player_name': cleanName,
              'user_id': cleanUid,
              'score': 0,
              'emoji': null,
              'role': 'player',
              'status': 'online',
            };

        existing['player_name'] = cleanName;
        if (cleanUid.isNotEmpty) existing['user_id'] = cleanUid;
        if (score != null) existing['score'] = score;
        if (emoji != null) existing['emoji'] = emoji;
        if (role != null && role.isNotEmpty) existing['role'] = role;
        if (status != null && status.isNotEmpty) existing['status'] = status;

        playersMap[newKey] = existing;
      }

      // 0. Masukkan host dan pemain online sebagai basis awal.
      if (widget.hostName.isNotEmpty) {
        upsertPlayer(name: widget.hostName);
      }
      for (final name in widget.onlinePlayers) {
        final selfUid = name == widget.myName ? widget.myUserId : '';
        upsertPlayer(name: name, uid: selfUid);
      }

      try {
        final presRes=await _sb.rpc('get_online_players',params:{'p_room_code':widget.roomCode});
        _online={for(final p in presRes) if(p['status']!='left') p['player_name'] as String};
        for (final p in presRes) {
          final name = p['player_name']?.toString() ?? '';
          final uid = p['user_id']?.toString() ?? '';
          final role = p['role']?.toString() ?? 'player';
          final status = p['is_ready']==true?'ready':p['status']?.toString() ?? 'online';
          upsertPlayer(name: name, uid: uid, role: role, status: status);
        }
      } catch (e) {
        debugPrint('Presence fetch error: $e');
      }

      // 2. Ambil dari tabel scores untuk poin kuis.
      try {
        final scoreRes = await _sb
            .from('scores')
            .select('player_name, score, user_id')
            .eq('room_code', widget.roomCode);

        for (final s in scoreRes) {
          final name = s['player_name']?.toString() ?? '';
          final uid = s['user_id']?.toString() ?? '';
          final rawScore = s['score'];
          final score = rawScore is int
              ? rawScore
              : int.tryParse(rawScore?.toString() ?? '') ?? 0;
          upsertPlayer(name: name, uid: uid, score: score);
        }
      } catch (e) {
        debugPrint('Scores fetch error: $e');
      }

      // 3. Ambil data profil jika kita mendapat user_id.
      try {
        final uids = playersMap.values
            .map((e) => e['user_id']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList();

        if (uids.isNotEmpty) {
          final profRes = await _sb
              .from('profiles')
              .select('id, avatar_emoji')
              .inFilter('id', uids);

          for (final prof in profRes) {
            final id = prof['id']?.toString() ?? '';
            final emoji = prof['avatar_emoji']?.toString();
            if (id.isEmpty || emoji == null) continue;

            for (final v in playersMap.values) {
              if ((v['user_id']?.toString() ?? '') == id) {
                v['emoji'] = emoji;
              }
            }
          }
        }
      } catch (e) {
        debugPrint('Profiles fetch error: $e');
      }

      if (mounted) {
        setState(() {
          _members = playersMap.values.toList();
          _loading = false;
        });
        _enterCtrl.forward();
      }
    } catch (e) {
      debugPrint('Error fetching room info: $e');
      if (mounted) {
        setState(() => _loading = false);
        _enterCtrl.forward();
      }
    }
  }

  // Helper animasi staggered
  Animation<double> _fa(int i) {
    final s = (i * 0.05).clamp(0.0, 0.6);
    return CurvedAnimation(
      parent: _enterCtrl,
      curve: Interval(s, (s + 0.4).clamp(0.0, 1.0), curve: Curves.easeOut),
    );
  }

  Animation<Offset> _sa(int i) {
    final s = (i * 0.05).clamp(0.0, 0.6);
    return Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _enterCtrl,
        curve: Interval(
          s,
          (s + 0.4).clamp(0.0, 1.0),
          curve: Curves.easeOutCubic,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final compact = media.size.height < 500;
    return Container(
      height:
      (media.size.height - media.viewInsets.bottom - media.viewPadding.top) *
          0.9,
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
      ),
      child: Column(
        children: [
          // ── HEADER ──
          Container(
            padding: EdgeInsets.fromLTRB(16, compact ? 8 : 16, 16, 0),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(10),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.shadow.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
                SizedBox(height: compact ? 8 : 20),
                Row(
                  children: [
                    // Ikon Ruang
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primary, AppTheme.primaryDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryDark.withValues(alpha: 0.4),
                            blurRadius: 0,
                            offset: const Offset(0, 3),
                          ),
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: UiIcon(UiIcons.ruanganSaya, size: 28),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ruang Aktif',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primary,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            widget.roomCode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.textPrimary,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Tombol Tutup
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: const AppIcon(
                          Icons.close_rounded,
                          size: 20,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 8 : 16),
                // TabBar Custom
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: TabBar(
                    controller: _tabCtrl,
                    indicator: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.shadow.withValues(alpha: 0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    labelColor: AppTheme.primaryDark,
                    unselectedLabelColor: AppTheme.textSecondary,
                    labelStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    tabs: const [
                      Tab(child: EmojiText('🎮 Peserta')),
                      Tab(child: EmojiText('🏆 Papan Skor')),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 8 : 16),
              ],
            ),
          ),

          // ── TAB VIEWS ──
          Expanded(
            child: _loading
                ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FoxArt(FoxPose.thinking, size: 68),
                  SizedBox(height: 10),
                  TextBanner(
                    TextBanners.memuat,
                    width: 185,
                    label: 'Memuat data ruangan...',
                  ),
                ],
              ),
            )
                : TabBarView(
              controller: _tabCtrl,
              children: [_buildPlayersTab(), _buildScoreTab()],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // TAB PEMAIN
  // ─────────────────────────────────────────────────────────────
  Widget _buildPlayersTab() {
    if (_members.isEmpty) return _buildEmpty('Belum ada pemain bergabung.');

    final sorted = List.from(_members);
    // Prioritaskan Host, lalu Saya, lalu Online, lalu Sisanya
    sorted.sort((a, b) {
      final nameA = a['player_name'] as String;
      final nameB = b['player_name'] as String;
      if (nameA == widget.hostName) return -1;
      if (nameB == widget.hostName) return 1;
      if (nameA == widget.myName) return -1;
      if (nameB == widget.myName) return 1;
      final onA = _online.contains(nameA) ? 0 : 1;
      final onB = _online.contains(nameB) ? 0 : 1;
      final r = onA.compareTo(onB);
      if (r != 0) return r;
      return nameA.compareTo(nameB);
    });

    final onlineCount = sorted
        .where((m) => _online.contains(m['player_name']))
        .length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              const EmojiText('👥', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Text(
                '$onlineCount / ${sorted.length} Online',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            physics: const BouncingScrollPhysics(),
            itemCount: sorted.length,
            itemBuilder: (ctx, i) {
              final m = sorted[i];
              final name = m['player_name'] as String;
              final isHost = m['role']=='host' || (!_online.contains(name) && name == widget.hostName);
              final isMe = name == widget.myName;
              final isOnline = _online.contains(name);
              final userId = m['user_id'] as String? ?? '';
              final emoji =
                  m['emoji'] as String? ?? widget.initialsForName(name);
              final role = m['role'] as String? ?? 'player';
              final status =
                  m['status'] as String? ?? (isOnline ? 'online' : 'left');

              return FadeTransition(
                opacity: _fa(i),
                child: SlideTransition(
                  position: _sa(i),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _PlayerRow(
                      name: name,
                      userId: userId,
                      emoji: emoji,
                      isHost: isHost,
                      isMe: isMe,
                      isOnline: isOnline,
                      role: role,
                      status: status,
                      color: widget.avatarColorForName(name),
                      onTap: () {
                        if (userId.isNotEmpty) {
                          widget.onTapPlayer(name, userId);
                        }
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // TAB PAPAN SKOR
  // ─────────────────────────────────────────────────────────────
  Widget _buildScoreTab() {
    if (_members.isEmpty) return _buildEmpty('Belum ada poin tercatat.');

    final sorted = List.from(_members);
    sorted.sort(
          (a, b) => (b['score'] as int? ?? 0).compareTo(a['score'] as int? ?? 0),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              const EmojiText('⭐', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              const Text(
                'Skor Sesi Ini',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textSecondary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.warningAmber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Text(
                  'Top 3 disorot',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.warningBrown,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            physics: const BouncingScrollPhysics(),
            itemCount: sorted.length,
            itemBuilder: (ctx, i) {
              final m = sorted[i];
              final name = m['player_name'] as String;
              final score = m['score'] as int? ?? 0;
              final isMe = name == widget.myName;
              final userId = m['user_id'] as String? ?? '';
              final emoji =
                  m['emoji'] as String? ?? widget.initialsForName(name);

              return FadeTransition(
                opacity: _fa(i),
                child: SlideTransition(
                  position: _sa(i),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _ScoreRow(
                      rank: i + 1,
                      name: name,
                      score: score,
                      userId: userId,
                      emoji: emoji,
                      isMe: isMe,
                      color: widget.avatarColorForName(name),
                      onTap: () {
                        if (userId.isNotEmpty) {
                          widget.onTapPlayer(name, userId);
                        }
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmpty(String msg) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const FoxArt(FoxPose.thinking, size: 74),
        const SizedBox(height: 10),
        TextBanner(TextBanners.kosong, width: 180, label: msg),
        const SizedBox(height: 6),
        EmojiText(
          msg,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textHint,
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────
// WIDGET BARIS PEMAIN
// ─────────────────────────────────────────────────────────────
class _PlayerRow extends StatefulWidget {
  final String name;
  final String userId;
  final String emoji;
  final bool isHost;
  final bool isMe;
  final bool isOnline;
  final String role;
  final String status;
  final Color color;
  final VoidCallback onTap;

  const _PlayerRow({
    required this.name,
    required this.userId,
    required this.emoji,
    required this.isHost,
    required this.isMe,
    required this.isOnline,
    required this.role,
    required this.status,
    required this.color,
    required this.onTap,
  });

  @override
  State<_PlayerRow> createState() => _PlayerRowState();
}

class _PlayerRowState extends State<_PlayerRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnim = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(widget.color)
        .withLightness(
      (HSLColor.fromColor(widget.color).lightness - 0.15).clamp(0.0, 1.0),
    )
        .toColor();

    return GestureDetector(
      onTapDown: (_) => _pressCtrl.forward(),
      onTapUp: (_) async {
        await _pressCtrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _pressCtrl.reverse(),
      child: ScaleTransition(
        scale: _scaleAnim,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: widget.isMe
                ? widget.color.withValues(alpha: 0.05)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.isMe
                  ? widget.color.withValues(alpha: 0.3)
                  : AppTheme.border,
              width: widget.isMe ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.shadow.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
              if (widget.isMe)
                BoxShadow(
                  color: widget.color.withValues(alpha: 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
            ],
          ),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      widget.color.withValues(alpha: 0.2),
                      widget.color.withValues(alpha: 0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.color.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Center(child: PlayerPortrait(widget.emoji, size: 40)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: widget.isMe
                                  ? widget.color
                                  : AppTheme.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (widget.isMe) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: widget.color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              'Kamu',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: dark,
                              ),
                            ),
                          ),
                        ],
                        if (widget.role == 'spectator') ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.textMuted.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Text(
                              'SPECTATOR 👁',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                        if (widget.isHost) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppTheme.primary,
                                  AppTheme.primaryDark,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const EmojiText(
                              'HOST 👑',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _PulsingDot(isOnline: widget.isOnline),
                        const SizedBox(width: 6),
                        PlayerStatusChip(
                          status: widget.isOnline ? widget.status : 'left',
                          compact: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const AppIcon(
                Icons.chevron_right_rounded,
                color: AppTheme.border,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// WIDGET BARIS SKOR DENGAN MEDALI
// ─────────────────────────────────────────────────────────────
class _ScoreRow extends StatefulWidget {
  final int rank;
  final String name;
  final int score;
  final String userId;
  final String emoji;
  final bool isMe;
  final Color color;
  final VoidCallback onTap;

  const _ScoreRow({
    required this.rank,
    required this.name,
    required this.score,
    required this.userId,
    required this.emoji,
    required this.isMe,
    required this.color,
    required this.onTap,
  });

  @override
  State<_ScoreRow> createState() => _ScoreRowState();
}

class _ScoreRowState extends State<_ScoreRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnim = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTop3 = widget.rank <= 3;

    // Warna Medali
    Color rankBg;
    Color rankBorder;
    Color rankText;
    if (widget.rank == 1) {
      rankBg = const Color(0xFFFEF3C7); // Emas muda
      rankBorder = AppTheme.warningAmber; // Emas tua
      rankText = AppTheme.warning;
    } else if (widget.rank == 2) {
      rankBg = AppTheme.surfaceSubtle; // Perak muda
      rankBorder = AppTheme.textMuted; // Perak
      rankText = AppTheme.textSecondary;
    } else if (widget.rank == 3) {
      rankBg = const Color(0xFFFFEDD5); // Perunggu muda
      rankBorder = const Color(0xFFF97316); // Perunggu
      rankText = const Color(0xFFC2410C);
    } else {
      rankBg = AppTheme.surface;
      rankBorder = AppTheme.border;
      rankText = AppTheme.textSecondary;
    }

    return GestureDetector(
      onTapDown: (_) => _pressCtrl.forward(),
      onTapUp: (_) async {
        await _pressCtrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _pressCtrl.reverse(),
      child: ScaleTransition(
        scale: _scaleAnim,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: widget.isMe
                ? widget.color.withValues(alpha: 0.05)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isTop3
                  ? rankBorder.withValues(alpha: 0.5)
                  : (widget.isMe
                  ? widget.color.withValues(alpha: 0.3)
                  : AppTheme.border),
              width: isTop3 ? 1.5 : 1.0,
            ),
            boxShadow: [
              if (isTop3)
                BoxShadow(
                  color: rankBorder.withValues(alpha: 0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                )
              else
                BoxShadow(
                  color: AppTheme.shadow.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          child: Row(
            children: [
              // Rank Badge
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: rankBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: rankBorder.withValues(alpha: 0.5)),
                ),
                child: Center(
                  child: widget.rank == 1
                      ? const UiIcon(UiIcons.mahkota, size: 22)
                      : Text(
                    '#${widget.rank}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: rankText,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Avatar
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: widget.color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.color.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Center(child: PlayerPortrait(widget.emoji, size: 36)),
              ),
              const SizedBox(width: 12),
              // Nama
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: widget.isMe
                                  ? widget.color
                                  : AppTheme.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (widget.isMe) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: widget.color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              'Kamu',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                color: widget.color,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              // Skor
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${widget.score}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: isTop3 ? rankText : AppTheme.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const Text(
                    'pts',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textHint,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// PULSING DOT UNTUK STATUS ONLINE
// ─────────────────────────────────────────────────────────────
class _PulsingDot extends StatefulWidget {
  final bool isOnline;
  const _PulsingDot({required this.isOnline});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    if (widget.isOnline) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _PulsingDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOnline && !oldWidget.isOnline) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.isOnline && oldWidget.isOnline) {
      _ctrl.stop();
      _ctrl.value = 0.0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isOnline ? AppTheme.success : AppTheme.textHint;

    if (!widget.isOnline) {
      return Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
    }

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.6 * _ctrl.value),
              blurRadius: 6 * _ctrl.value,
              spreadRadius: 2 * _ctrl.value,
            ),
          ],
        ),
      ),
    );
  }
}