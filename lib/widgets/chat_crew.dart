import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'galaxy_crew.dart';

/// Transient expressions live in the room, independently of the saved profile.
class ChatCue {
  final CrewMood mood;
  final int? messageId;
  final String? emoji;

  ChatCue(this.mood, {this.messageId, this.emoji});
}

typedef ReactionReader =
    Future<Map<String, dynamic>?> Function(int messageId, int reactionId);

class ChatCrew {
  ChatCrew(this.userId, {ReactionReader? readReaction})
    : _readReaction = readReaction ?? _fetchReaction;

  final String userId;
  final ReactionReader _readReaction;
  final local = ValueNotifier<ChatCue?>(null);
  final peer = ValueNotifier<ChatCue?>(null);
  Timer? _localTimer, _peerTimer;
  bool _disposed = false;
  int? _lastId;
  final _mine = <int>{};
  final _seen = <int>{};
  RealtimeChannel? _channel;
  static const _event = 'chat_reaction_added';

  // Keep whole words so "bahasa", "halaman", etc. never trigger laughter.
  static final _laugh = RegExp(
    r'😂|🤣|😆|😹|\b(?:(?:w+k+){2,}w*|(?:ha){2,}h*|(?:he){2,}h*|(?:hi){2,}h*|(?:hu){2,}h*|lol+|ngakak+)\b',
    caseSensitive: false,
  );

  static CrewMood messageMood(String text) =>
      _laugh.hasMatch(text) ? CrewMood.laugh : CrewMood.sent;

  void typing(String text) {
    if (_disposed) return;
    if (text.trim().isEmpty) {
      stopTyping();
    } else if (local.value?.emoji == null) {
      _localTimer?.cancel();
      if (local.value?.mood != CrewMood.typing) {
        local.value = ChatCue(CrewMood.typing);
      }
      _localTimer = Timer(const Duration(milliseconds: 1400), stopTyping);
    }
  }

  void stopTyping() {
    if (_disposed || local.value?.mood != CrewMood.typing) return;
    _localTimer?.cancel();
    local.value = null;
  }

  void _play(ChatCue cue) {
    if (_disposed) return;
    _localTimer?.cancel();
    local.value = cue;
    _localTimer = Timer(
      Duration(milliseconds: cue.emoji == null ? 1750 : 2800),
      () => local.value = null,
    );
  }

  void sent(String text) => _play(ChatCue(messageMood(text)));

  // Both rooms deliver snapshots oldest first. Never replay history on entry,
  // updates, reconnects, or when a message scrolls back into view.
  List<Map<String, dynamic>> observe(List<Map<String, dynamic>> rows) {
    if (_disposed) return rows;
    _mine.clear();
    Map<String, dynamic>? latest;
    var highest = _lastId ?? 0;
    for (final row in rows) {
      final id = row['id'];
      if (id is! int) continue;
      if (id > highest) highest = id;
      if (row['is_bot'] == true) continue;
      if (userId.isNotEmpty && row['sender_id'] == userId) {
        _mine.add(id);
      } else if (_lastId != null && id > _lastId!) {
        latest = row;
      }
    }
    _lastId = highest;
    if (latest != null) {
      _peerTimer?.cancel();
      peer.value = ChatCue(
        messageMood(latest['text'] as String? ?? ''),
        messageId: latest['id'] as int,
      );
      _peerTimer = Timer(const Duration(seconds: 2), () => peer.value = null);
    }
    return rows;
  }

  // message_reactions isn't in the Postgres Realtime publication. Use the
  // existing room channel as a hint only. Never broadcast drafts or chat text.
  RealtimeChannel bind(RealtimeChannel channel) {
    _channel = channel;
    return channel.onBroadcast(
      event: _event,
      callback: (event) {
        // The Dart websocket client sends a flat event. REST delivery can
        // wrap the same fields in a payload map.
        final data = event['payload'] ?? event;
        if (data is Map &&
            data['message_id'] is int &&
            data['reaction_id'] is int) {
          unawaited(
            receive(data['message_id'] as int, data['reaction_id'] as int),
          );
        }
      },
    );
  }

  Future<void> announce(int messageId, int reactionId) async {
    if (_disposed) return;
    try {
      await _channel?.sendBroadcastMessage(
        event: _event,
        payload: {'message_id': messageId, 'reaction_id': reactionId},
      );
    } catch (_) {
      // The reaction is already saved. Don't retry the toggle.
    }
  }

  static Future<Map<String, dynamic>?> _fetchReaction(
    int messageId,
    int reactionId,
  ) => Supabase.instance.client
      .from('message_reactions')
      .select('user_id,emoji,created_at')
      .eq('message_id', messageId)
      .eq('id', reactionId)
      .maybeSingle();

  Future<void> receive(int messageId, int reactionId) async {
    if (_disposed || !_mine.contains(messageId) || !_seen.add(reactionId)) {
      return;
    }
    if (_seen.length > 200) _seen.remove(_seen.first);
    try {
      final row = await _readReaction(messageId, reactionId);
      if (_disposed || !_mine.contains(messageId) || row == null) return;
      final sender = row['user_id'];
      final emoji = row['emoji'];
      final at = DateTime.tryParse('${row["created_at"]}');
      if (sender is! String ||
          sender.isEmpty ||
          sender == userId ||
          emoji is! String ||
          emoji.characters.length != 1 ||
          at == null ||
          DateTime.now().difference(at).abs() > const Duration(minutes: 1)) {
        return;
      }
      _play(
        ChatCue(
          _laugh.hasMatch(emoji) ? CrewMood.laugh : CrewMood.loved,
          emoji: emoji,
          messageId: messageId,
        ),
      );
    } catch (_) {
      // A dropped connection must not affect chat delivery.
      _seen.remove(reactionId);
    }
  }

  void dispose() {
    _disposed = true;
    _localTimer?.cancel();
    _peerTimer?.cancel();
    local.dispose();
    peer.dispose();
  }
}

class ChatCrewScope extends InheritedWidget {
  const ChatCrewScope({
    super.key,
    required this.chat,
    required this.avatar,
    required super.child,
  });
  final ChatCrew chat;
  final String avatar;
  static ChatCrewScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ChatCrewScope>();
  @override
  bool updateShouldNotify(ChatCrewScope oldWidget) =>
      oldWidget.chat != chat || oldWidget.avatar != avatar;
}

/// Keep the original emoji in Supabase. Material glyphs are bundled with the
/// app so the picker, receipt and input badge also work without emoji fonts.
class ChatReactionIcon extends StatelessWidget {
  const ChatReactionIcon(this.emoji, {super.key, this.size = 20});
  final String emoji;
  final double size;

  static (IconData, int, String)? symbolFor(String emoji) => switch (emoji) {
    '👍' => (Icons.thumb_up_rounded, 0xff399bf1, 'Suka'),
    '🔥' => (Icons.local_fire_department_rounded, 0xffff7024, 'Keren'),
    '😂' => (Icons.sentiment_very_satisfied_rounded, 0xffec9900, 'Tertawa'),
    '👏' => (Icons.celebration_rounded, 0xffa569ed, 'Tepuk tangan'),
    '❤️' || '❤' => (Icons.favorite_rounded, 0xfff63971, 'Hati'),
    '👀' => (Icons.visibility_rounded, 0xff159d91, 'Melihat'),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final symbol = symbolFor(emoji);
    if (symbol == null) return Text(emoji, style: TextStyle(fontSize: size));
    return Icon(
      symbol.$1,
      color: Color(symbol.$2),
      size: size,
      semanticLabel: symbol.$3,
    );
  }
}
