import '../models/room.dart';

typedef ArenaRow = Map<String, dynamic>;

/// get_online_players already applies the server's 45-second cutoff.
bool isParticipant(ArenaRow row) =>
    row['status'] != 'left' &&
    (row['role'] == 'host' || row['role'] == 'player');

bool roomFull(Room room, Iterable<ArenaRow> online, String uid) {
  final limit = room.roomMode == 'duel' ? 2 : room.maxPlayers;
  if (limit <= 0) return false;
  return online.where(isParticipant).where((p) => p['user_id'] != uid).length >=
      limit;
}

bool everyoneAnswered(Iterable<ArenaRow> online, Iterable<ArenaRow> answers) {
  final ids = online
      .where(isParticipant)
      .map((p) => p['user_id'])
      .whereType<String>()
      .toSet();
  final submitted = answers
      .map((a) => a['user_id'])
      .whereType<String>()
      .toSet();
  return ids.isNotEmpty && submitted.containsAll(ids);
}

int remainingSeconds(String? createdAt, int duration, DateTime now) {
  final start = DateTime.tryParse(createdAt ?? '');
  if (start == null) return duration;
  return (duration - now.difference(start).inSeconds).clamp(0, duration);
}

int awardedPoints(int base, int streak, {bool doubled = false}) {
  if (streak <= 0) return 0;
  final factor = streak >= 4
      ? 3
      : streak == 3
      ? 2
      : streak == 2
      ? 1.5
      : 1;
  return (base * factor).ceil() * (doubled ? 2 : 1);
}

/// Room scores accumulate across matches. The start event stores each
/// participant's starting score, even if they had never earned any points.
List<ArenaRow> matchStandings(
  Iterable<ArenaRow> scores,
  Map<String, dynamic> start,
) {
  final initial = Map<String, dynamic>.from(
    start['initial_scores'] as Map? ?? {},
  );
  final players = Map<String, dynamic>.from(start['players'] as Map? ?? {});
  final totals = <String, ArenaRow>{
    for (final p in players.entries)
      p.key: {'user_id': p.key, 'player_name': p.value, 'score': 0},
  };
  for (final row in scores) {
    final id = row['user_id'] as String?;
    if (id == null || id.isEmpty) continue;
    final value = (row['score'] as int? ?? 0) - (initial[id] as int? ?? 0);
    if (!players.containsKey(id) && value <= 0) continue;
    totals[id] = {...row, 'score': value < 0 ? 0 : value};
  }
  return totals.values.toList()..sort(compareStandings);
}

int compareStandings(ArenaRow a, ArenaRow b) {
  final delta = (b['score'] as int? ?? 0).compareTo(a['score'] as int? ?? 0);
  return delta != 0
      ? delta
      : '${a['player_name']}'.compareTo('${b['player_name']}');
}
