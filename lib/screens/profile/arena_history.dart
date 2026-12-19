import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../widgets/game_art.dart';
import '../../theme/arcade.dart';

/// Visits and awards are snapshots fetched when the player opens this sheet.
class ArenaHistory extends StatefulWidget {
  const ArenaHistory({super.key, required this.userId});
  final String userId;
  @override
  State<ArenaHistory> createState() => _ArenaHistoryState();
}

class _ArenaHistoryState extends State<ArenaHistory> {
  late Future<List<PostgrestList>> _data = _read();
  Future<List<PostgrestList>> _read() {
    final db = Supabase.instance.client;
    return Future.wait([
      db
          .from('room_visits')
          .select('room_code,role,last_visited_at,visit_count')
          .eq('user_id', widget.userId)
          .order('last_visited_at', ascending: false)
          .limit(20),
      db
          .from('player_moment_badges')
          .select('room_code,badge_label,awarded_at')
          .eq('user_id', widget.userId)
          .order('awarded_at', ascending: false)
          .limit(20),
    ]);
  }

  String _date(dynamic value) {
    final local = DateTime.tryParse('$value')?.toLocal();
    return local == null
        ? ''
        : MaterialLocalizations.of(context).formatMediumDate(local);
  }

  String _role(dynamic role) => switch (role) {
    'host' => 'Host',
    'spectator' => 'Penonton',
    _ => 'Pemain',
  };

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      iconTheme: const IconThemeData(color: Arcade.ice),
      listTileTheme: const ListTileThemeData(textColor: Arcade.ice),
      dividerColor: Arcade.edge,
    ),
    child: DefaultTextStyle(
      style: const TextStyle(color: Arcade.ice, fontSize: 15),
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Jejak permainan', style: Arcade.title(22)),
                    ),
                    IconButton(
                      tooltip: 'Muat ulang',
                      onPressed: () => setState(() => _data = _read()),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Arcade.ice,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: Arcade.ice),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<List<PostgrestList>>(
                  future: _data,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text('Riwayat gagal dimuat. Coba muat ulang.'),
                      );
                    }
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final visits = snapshot.data!.first;
                    final badges = snapshot.data!.last;
                    return ListView(
                      padding: const EdgeInsets.all(18),
                      children: [
                        Text(
                          'Lencana terbaru',
                          style: Arcade.title(19, Arcade.gold),
                        ),
                        const SizedBox(height: 8),
                        if (badges.isEmpty)
                          const Text(
                            'Jawab lima soal berturut-turut dengan benar untuk meraih Streak Master.',
                          ),
                        for (final badge in badges)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.workspace_premium_rounded,
                              color: Arcade.gold,
                            ),
                            title: EmojiText(badge['badge_label'] ?? 'Lencana'),
                            subtitle: Text(
                              "${badge['room_code'] ?? ''} · ${_date(badge['awarded_at'])}",
                            ),
                          ),
                        const Divider(height: 32),
                        Text(
                          'Ruang terakhir',
                          style: Arcade.title(19, Arcade.gold),
                        ),
                        const SizedBox(height: 8),
                        if (visits.isEmpty)
                          const Text(
                            'Ruang yang kamu masuki akan muncul di sini.',
                          ),
                        for (final visit in visits)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.history_rounded,
                              color: Arcade.mint,
                            ),
                            title: Text("Ruang ${visit['room_code']}"),
                            subtitle: Text(
                              "${_role(visit['role'])} · ${_date(visit['last_visited_at'])}",
                            ),
                            trailing: Text(
                              "${visit['visit_count']}×",
                              style: Arcade.title(16, Arcade.mint),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
