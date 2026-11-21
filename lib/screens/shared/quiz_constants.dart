// lib/screens/chat/quiz_constants.dart
// Konstanta yang dipakai bersama oleh semua controller/widget kuis.

/// Daftar kategori soal yang tersedia (label, prompt AI)
const kCategories = [
  ('🌍 Umum',         'pengetahuan umum'),
  ('🔬 Sains',        'sains dan teknologi'),
  ('🎬 Hiburan',      'film, musik, dan budaya pop'),
  ('⚽ Olahraga',     'olahraga dan permainan'),
  ('🏛️ Sejarah',      'sejarah dunia'),
  ('🇮🇩 Indonesia',   'budaya dan sejarah Indonesia'),
  ('🍔 Makanan',      'kuliner, makanan, dan minuman dari seluruh dunia'),
  ('🌿 Alam',         'alam, hewan, tumbuhan, dan lingkungan'),
  ('🎮 Game',         'video game, board game, dan esports'),
  ('💻 Teknologi',    'teknologi, gadget, internet, dan AI'),
  ('🎵 Musik',        'musik, lagu, dan artis dari berbagai genre'),
  ('📚 Sastra',       'sastra, buku, dan tokoh-tokoh terkenal'),
  ('🧠 Logika',       'teka-teki logika, matematika dasar, dan penalaran'),
  ('🌏 Geografi',     'geografi, negara, ibukota, dan budaya dunia'),
  ('🎨 Seni',         'seni, desain, arsitektur, dan seniman dunia'),
  ('🚀 Luar Angkasa', 'astronomi, planet, dan eksplorasi luar angkasa'),
];

/// Poin berdasarkan tingkat kesulitan soal
const kDifficultyPoints = {
  'mudah':  1,
  'sedang': 2,
  'sulit':  3,
};

/// Daftar kesulitan: (label tampilan, prompt AI, key poin)
const kDifficulties = [
  ('😊 Mudah',  'mudah, cocok untuk semua orang',                   'mudah'),
  ('🤔 Sedang', 'sedang, butuh pengetahuan yang cukup mendalam',    'sedang'),
  ('🔥 Sulit',  'sangat sulit, hanya untuk yang benar-benar ahli',  'sulit'),
];