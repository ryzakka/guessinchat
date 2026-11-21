/// Normalize timestamps before comparing them; ISO strings can have different
/// timezone offsets and fractional-second precision.
List<Map<String, dynamic>> activePresenceRows(
  Iterable<Map<String, dynamic>> rows, {
  DateTime? now,
  bool includeUndated = false,
}) {
  final cutoff = (now ?? DateTime.now()).toUtc().subtract(
    const Duration(seconds: 45),
  );
  final active = <String, Map<String, dynamic>>{};
  for (final row in rows) {
    final seen = DateTime.tryParse('${row['last_seen'] ?? ''}')?.toUtc();
    final uid = '${row['user_id'] ?? ''}';
    final name = '${row['player_name'] ?? ''}';
    if (uid.isEmpty && name.isEmpty) continue;
    final key = uid.isNotEmpty ? 'uid:$uid' : 'name:$name';
    final previous = active[key];
    final previousTime = DateTime.tryParse(
      '${previous?['last_seen'] ?? ''}',
    )?.toUtc();
    if (previous == null ||
        previousTime == null ||
        (seen != null && !seen.isBefore(previousTime))) {
      active[key] = row;
    }
  }
  return active.values.where((row) {
    if (row['status'] == 'left') return false;
    final seen = DateTime.tryParse('${row['last_seen'] ?? ''}')?.toUtc();
    return seen == null ? includeUndated : !seen.isBefore(cutoff);
  }).toList();
}
