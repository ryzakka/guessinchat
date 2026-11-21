// ==========================================
// MODEL PESAN (MESSAGE MODEL)
// ==========================================
class ChatMessage {
  final String id;
  final String sender;
  final String senderId; // ID unik dari Supabase Auth
  final String text;
  final bool isBot;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.sender,
    required this.senderId,
    required this.text,
    this.isBot = false,
    required this.createdAt,
  });

  /// Apakah pesan ini milik pengguna saat ini
  bool isMe(String currentUserId) => senderId == currentUserId;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      sender: json['sender'] as String? ?? 'Anonim',
      senderId: json['sender_id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      isBot: json['is_bot'] == true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }
}