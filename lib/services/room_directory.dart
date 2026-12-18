import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/room.dart';

/// A full rooms stream includes password hashes. The public view lacks the
/// current gameplay settings, so the directory only reads named columns.
Stream<PostgrestList> roomDirectory(
  SupabaseClient client, {
  String? hostId,
}) async* {
  while (true) {
    final query = client.from('rooms').select(Room.publicFields);
    final filtered = hostId == null ? query : query.eq('host_id', hostId);
    yield await filtered.order('created_at', ascending: false);
    await Future<void>.delayed(const Duration(seconds: 15));
  }
}
