// ==========================================
// MODEL PROFIL PENGGUNA
// ==========================================
class UserProfile {
  final String userId;
  final String displayName;
  final String avatarEmoji;
  final String avatarColor;
  final String tagline;       // motto / kata andalan
  final String avatarFrame;   // id frame: 'none','fire','galaxy', dll
  final String badgeId;       // id badge/gelar: 'none','legend', dll
  final int totalCorrect;
  final int totalAnswered;
  final int totalGames;
  final int totalScore;
  final DateTime updatedAt;

  UserProfile({
    required this.userId,
    required this.displayName,
    required this.avatarEmoji,
    required this.avatarColor,
    this.tagline     = '',
    this.avatarFrame = 'none',
    this.badgeId     = 'none',
    this.totalCorrect  = 0,
    this.totalAnswered = 0,
    this.totalGames    = 0,
    this.totalScore    = 0,
    required this.updatedAt,
  });

  double? get accuracy =>
      totalAnswered > 0 ? (totalCorrect / totalAnswered * 100) : null;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId:        json['id']            as String? ?? '',
      displayName:   json['display_name']  as String? ?? 'Pemain Baru',
      avatarEmoji:   json['avatar_emoji']  as String? ?? '😎',
      avatarColor:   json['avatar_color']  as String? ?? '#6750A4',
      tagline:       json['tagline']       as String? ?? '',
      avatarFrame:   json['avatar_frame']  as String? ?? 'none',
      badgeId:       json['badge_id']      as String? ?? 'none',
      totalCorrect:  (json['total_correct']  as int?) ?? 0,
      totalAnswered: (json['total_answered'] as int?) ?? 0,
      totalGames:    (json['total_games']    as int?) ?? 0,
      totalScore:    (json['total_score']    as int?) ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }

  UserProfile withScore(int score) => UserProfile(
    userId: userId, displayName: displayName,
    avatarEmoji: avatarEmoji, avatarColor: avatarColor,
    tagline: tagline, avatarFrame: avatarFrame, badgeId: badgeId,
    totalCorrect: totalCorrect, totalAnswered: totalAnswered,
    totalGames: totalGames, totalScore: score, updatedAt: updatedAt,
  );

  /// Terapkan field ekstra yang mungkin tidak ada di DB response
  UserProfile withExtras({
    required String tagline,
    required String avatarFrame,
    required String badgeId,
  }) => UserProfile(
    userId: userId, displayName: displayName,
    avatarEmoji: avatarEmoji, avatarColor: avatarColor,
    tagline: tagline, avatarFrame: avatarFrame, badgeId: badgeId,
    totalCorrect: totalCorrect, totalAnswered: totalAnswered,
    totalGames: totalGames, totalScore: totalScore, updatedAt: updatedAt,
  );

  factory UserProfile.defaults(String userId) => UserProfile(
    userId: userId,
    displayName: 'Pemain Baru',
    avatarEmoji: '😎',
    avatarColor: '#6750A4',
    updatedAt: DateTime.now(),
  );
}