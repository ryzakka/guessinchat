import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';

class ProfileSaveException implements Exception {
  const ProfileSaveException(this.message);
  final String message;
}

/// Keep profile statistics server-owned and report failed extra-field writes.
class ProfileRepository {
  const ProfileRepository(this.client);
  final SupabaseClient client;

  Future<UserProfile> save({
    required String userId,
    required String displayName,
    required String avatarEmoji,
    required String avatarColor,
    required String tagline,
    required String avatarFrame,
    required String badgeId,
  }) async {
    await client.rpc(
      'upsert_profile',
      params: {
        'p_user_id': userId,
        'p_display_name': displayName,
        'p_avatar_emoji': avatarEmoji,
        'p_avatar_color': avatarColor,
      },
    );
    try {
      await client
          .from('profiles')
          .update({
            'tagline': tagline,
            'avatar_frame': avatarFrame,
            'badge_id': badgeId,
          })
          .eq('id', userId);
    } catch (_) {
      throw const ProfileSaveException(
        'Nama dan avatar tersimpan, tetapi tagline, bingkai, atau julukan belum '
        'tersimpan. Periksa koneksi lalu coba simpan lagi.',
      );
    }
    final row = await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .single();
    return UserProfile.fromJson(row);
  }
}
