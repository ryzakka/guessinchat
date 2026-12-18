// lib/models/room.dart
// ==========================================
// MODEL RUANGAN (ROOM MODEL)
// ==========================================
class Room {
  // rooms_public does not expose mode, capacity or spectator settings.
  static const publicFields =
      'id,code,name,created_at,host_id,host_name,has_password,'
      'description,room_icon,room_color,preferred_category,room_mode,room_mood,'
      'max_players,powerups_enabled,spectators_enabled,is_tournament_room,'
      'tournament_mode,tournament_current,tournament_total,'
      'next_tournament_category,next_tournament_difficulty';

  final String id;
  final String code;
  final String name;
  final bool hasPassword;
  final DateTime createdAt;
  final String hostName;
  final String? hostId;

  // ── Kustomisasi ruang (baru) ──────────────────────────────
  /// Emoji ikon ruang, misal '🎮', '🧠', '🔥'
  final String roomIcon;

  /// Warna aksen ruang dalam format hex, misal '#2B9AA1'
  final String roomColor;

  /// Deskripsi singkat ruang (maks 60 karakter), boleh kosong
  final String description;

  /// Kategori favorit ruang, null berarti bebas semua kategori
  final String? preferredCategory;

  /// Tipe ruang: true = ruang turnamen (permanen sejak dibuat), false = ruang biasa
  final bool isTournamentRoom;

  /// Apakah turnamen sedang aktif/berlangsung saat ini (berubah-ubah)
  final bool tournamentMode;

  /// Jumlah total soal dalam turnamen
  final int tournamentTotal;

  /// Soal turnamen yang sudah berjalan
  final int tournamentCurrent;

  /// Kategori soal untuk turnamen berikutnya (diset oleh host)
  final String nextTournamentCategory;

  /// Tingkat kesulitan untuk turnamen berikutnya ('mudah', 'sedang', 'sulit')
  final String nextTournamentDifficulty;

  /// Suasana room: casual, competitive, study, random, spooky, scifi
  final String roomMood;

  /// Mode room: regular atau duel
  final String roomMode;

  /// 0 berarti tidak dibatasi dari sisi UI; duel biasanya 2
  final int maxPlayers;

  /// Penonton boleh masuk tanpa ikut menjawab/skor
  final bool spectatorsEnabled;

  /// Power-up aktif untuk room ini
  final bool powerupsEnabled;

  // CATATAN KEAMANAN: field 'password' TIDAK diambil dari Supabase ke client.
  // Validasi password dilakukan di sisi server via Supabase RPC (check_room_password).

  Room({
    required this.id,
    required this.code,
    required this.name,
    this.hasPassword = false,
    required this.createdAt,
    this.hostName = '',
    this.hostId,
    this.roomIcon = '🎮',
    this.roomColor = '#2B9AA1',
    this.description = '',
    this.preferredCategory,
    this.isTournamentRoom = false,
    this.tournamentMode = false,
    this.tournamentTotal = 5,
    this.tournamentCurrent = 0,
    this.nextTournamentCategory = '',
    this.nextTournamentDifficulty = 'mudah',
    this.roomMood = 'casual',
    this.roomMode = 'regular',
    this.maxPlayers = 0,
    this.spectatorsEnabled = true,
    this.powerupsEnabled = true,
  });

  factory Room.fromJson(Map<String, dynamic> json) {
    return Room(
      id: json['id']?.toString() ?? '',
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? 'Tanpa Nama',
      hasPassword: json['has_password'] == true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      hostName: json['host_name'] as String? ?? '',
      hostId: json['host_id'] as String?,
      roomIcon: json['room_icon'] as String? ?? '🎮',
      roomColor: json['room_color'] as String? ?? '#2B9AA1',
      description: json['description'] as String? ?? '',
      preferredCategory: json['preferred_category'] as String?,
      isTournamentRoom: json['is_tournament_room'] == true,
      tournamentMode: json['tournament_mode'] == true,
      tournamentTotal: json['tournament_total'] as int? ?? 5,
      tournamentCurrent: json['tournament_current'] as int? ?? 0,
      nextTournamentCategory: json['next_tournament_category'] as String? ?? '',
      nextTournamentDifficulty:
          json['next_tournament_difficulty'] as String? ?? 'mudah',
      roomMood: json['room_mood'] as String? ?? 'casual',
      roomMode: json['room_mode'] as String? ?? 'regular',
      maxPlayers: json['max_players'] as int? ?? 0,
      spectatorsEnabled: json['spectators_enabled'] != false,
      powerupsEnabled: json['powerups_enabled'] != false,
    );
  }

  /// Untuk insert ke Supabase saat membuat ruang baru.
  /// Password dikirim plaintext — akan di-hash otomatis oleh
  /// trigger trg_hash_room_password di sisi server (bcrypt).
  Map<String, dynamic> toInsertJson({
    String? password,
    String? hostId,
    String? hostName,
  }) {
    return {
      'code': code,
      'name': name,
      'has_password': hasPassword,
      'room_icon': roomIcon,
      'room_color': roomColor,
      'description': description,
      'host_name': hostName ?? this.hostName,
      // Tipe ruang permanen (set saat buat, tidak berubah).
      'is_tournament_room': isTournamentRoom,
      // Status turnamen yang sedang berlangsung. Untuk room baru biasanya false.
      'tournament_mode': false,
      'room_mood': roomMood,
      'room_mode': roomMode,
      'max_players': maxPlayers,
      'spectators_enabled': spectatorsEnabled,
      'powerups_enabled': powerupsEnabled,
      if (preferredCategory != null) 'preferred_category': preferredCategory,
      if (password != null && password.isNotEmpty) 'password': password,
      'host_id': ?hostId,
    };
  }
}
