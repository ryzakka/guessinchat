// lib/screens/shared/game_feature_service.dart
// -----------------------------------------------------------------------------
// GuessInChat gameplay helpers.
// Fitur yang ditangani di sini:
// - riwayat room
// - status pemain lebih kaya
// - spectator role foundation
// - rematch events
// - power-up usage
// - chat reactions
// - bot commentator
// - moment badges
// - cleanup room kosong
// -----------------------------------------------------------------------------

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class GameFeatureService {
  static SupabaseClient get _sb => Supabase.instance.client;

  static Future<void> logRoomVisit({
    required String roomCode,
    required String userId,
    required String playerName,
    String role = 'player',
  }) async {
    if (userId.isEmpty) return;
    try {
      await _sb.rpc('log_room_visit', params: {
        'p_room_code': roomCode,
        'p_user_id': userId,
        'p_player_name': playerName,
        'p_role': role,
      });
    } catch (e) {
      debugPrint('[GameFeatureService] logRoomVisit gagal: $e');
    }
  }

  static Future<void> setPresenceStatus({
    required String roomCode,
    required String playerName,
    required String status,
    String userId = '',
  }) async {
    try {
      await _sb.rpc('set_presence_status', params: {
        'p_room_code': roomCode,
        'p_user_id': userId.isNotEmpty ? userId : null,
        'p_player_name': userId.isEmpty ? playerName : null,
        'p_status': status,
      });
    } catch (e) {
      debugPrint('[GameFeatureService] setPresenceStatus gagal: $e');
    }
  }

  static Future<void> grantDefaultPowerups({
    required String roomCode,
    required String userId,
    required String playerName,
  }) async {
    if (userId.isEmpty) return;
    try {
      await _sb.rpc('grant_default_powerups', params: {
        'p_room_code': roomCode,
        'p_user_id': userId,
        'p_player_name': playerName,
      });
    } catch (e) {
      debugPrint('[GameFeatureService] grantDefaultPowerups gagal: $e');
    }
  }

  static Future<bool> usePowerup({
    required String roomCode,
    required String userId,
    required String powerupKey,
  }) async {
    if (userId.isEmpty) return false;
    try {
      final result = await _sb.rpc('use_powerup', params: {
        'p_room_code': roomCode,
        'p_user_id': userId,
        'p_powerup_key': powerupKey,
      });
      return result == true;
    } catch (e) {
      debugPrint('[GameFeatureService] usePowerup gagal: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> loadPowerups({
    required String roomCode,
    required String userId,
  }) async {
    if (userId.isEmpty) return const [];
    try {
      final rows = await _sb
          .from('player_powerups')
          .select('powerup_key, amount')
          .eq('room_code', roomCode)
          .eq('user_id', userId)
          .order('powerup_key');
      return List<Map<String, dynamic>>.from(rows as List);
    } catch (e) {
      debugPrint('[GameFeatureService] loadPowerups gagal: $e');
      return const [];
    }
  }

  static Future<void> requestRematch({
    required String roomCode,
    required String userId,
    required String playerName,
  }) async {
    if (userId.isEmpty) return;
    try {
      await _sb.rpc('request_rematch', params: {
        'p_room_code': roomCode,
        'p_user_id': userId,
        'p_player_name': playerName,
      });
    } catch (e) {
      debugPrint('[GameFeatureService] requestRematch gagal: $e');
    }
  }

  static Future<void> startRematch({
    required String roomCode,
    required String hostId,
  }) async {
    if (hostId.isEmpty) return;
    try {
      await _sb.rpc('start_rematch', params: {
        'p_room_code': roomCode,
        'p_host_id': hostId,
      });
    } catch (e) {
      debugPrint('[GameFeatureService] startRematch gagal: $e');
    }
  }

  static Future<void> toggleMessageReaction({
    required int messageId,
    required String userId,
    required String playerName,
    required String emoji,
  }) async {
    if (userId.isEmpty) return;
    try {
      await _sb.rpc('toggle_message_reaction', params: {
        'p_message_id': messageId,
        'p_user_id': userId,
        'p_player_name': playerName,
        'p_emoji': emoji,
      });
    } catch (e) {
      debugPrint('[GameFeatureService] toggleMessageReaction gagal: $e');
    }
  }

  static Future<void> awardMomentBadge({
    required String userId,
    required String playerName,
    required String roomCode,
    required String badgeKey,
    required String badgeLabel,
    Map<String, dynamic> payload = const {},
  }) async {
    if (userId.isEmpty) return;
    try {
      final awarded = await _sb.rpc('award_moment_badge', params: {
        'p_user_id': userId,
        'p_player_name': playerName,
        'p_room_code': roomCode,
        'p_badge_key': badgeKey,
        'p_badge_label': badgeLabel,
        'p_payload': payload,
      });

      if (awarded == true) {
        await postBotCommentary(
          roomCode: roomCode,
          text: '$playerName membuka badge momen: $badgeLabel!',
          kind: 'moment_badge_awarded',
        );
      }
    } catch (e) {
      debugPrint('[GameFeatureService] awardMomentBadge gagal: $e');
    }
  }

  static Future<void> postBotCommentary({
    required String roomCode,
    required String text,
    String kind = 'commentary',
  }) async {
    try {
      await _sb.rpc('post_bot_commentary', params: {
        'p_room_code': roomCode,
        'p_text': text,
        'p_kind': kind,
      });
    } catch (e) {
      debugPrint('[GameFeatureService] postBotCommentary gagal: $e');
    }
  }

  static Future<void> cleanupInactiveRooms() async {
    try {
      await _sb.rpc('cleanup_inactive_rooms');
    } catch (e) {
      debugPrint('[GameFeatureService] cleanupInactiveRooms gagal: $e');
    }
  }

  static String commentaryFromResultPayload(String rawPayload) {
    try {
      final map = Map<String, dynamic>.from(jsonDecode(rawPayload) as Map);
      final correct = List<String>.from(map['correct_players'] as List? ?? const []);
      final wrong = List<String>.from(map['wrong_players'] as List? ?? const []);
      final correctKey = map['correct_key']?.toString() ?? '?';

      if (correct.isEmpty) {
        return 'Ronde ini bengis: belum ada yang menaklukkan jawaban $correctKey.';
      }
      if (correct.length == 1) {
        return '${correct.first} jadi satu-satunya yang benar. Sunyi, tapi tajam.';
      }
      if (wrong.isEmpty) {
        return 'Perfect round! Semua pemain menjawab benar.';
      }
      return '${correct.length} pemain menjawab benar. ${correct.first} ikut membuka jalan.';
    } catch (_) {
      return 'Ronde selesai. Papan skor mulai bergerak.';
    }
  }
}
