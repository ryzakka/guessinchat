import 'package:supabase_flutter/supabase_flutter.dart';

class QuizAiException implements Exception {
  const QuizAiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Only the signed-in session is sent to Supabase. Provider keys stay server-side.
class QuizAiService {
  const QuizAiService(this.client);
  final SupabaseClient client;

  Future<List<Map<String, dynamic>>> generate({
    required String roomCode,
    required String category,
    required String difficultyKey,
    required int count,
  }) async {
    try {
      final response = await client.functions
          .invoke(
            'quiz-proxy',
            body: {
              'room_code': roomCode,
              'category': category,
              'difficulty': difficultyKey,
              'count': count,
            },
          )
          .timeout(const Duration(seconds: 75));
      if (response.status != 200 || response.data is! Map) {
        throw const QuizAiException('Peladen AI belum bisa menyiapkan soal.');
      }
      final questions = (response.data as Map)['questions'];
      if (questions is! List || questions.isEmpty) {
        throw const QuizAiException('Peladen AI mengirim soal kosong.');
      }
      return questions.map((item) {
        if (item is! Map) {
          throw const QuizAiException('Format soal AI tidak valid.');
        }
        final row = Map<String, dynamic>.from(item);
        final options = row['options'];
        if (row['question'] is! String ||
            (row['question'] as String).trim().isEmpty ||
            options is! Map ||
            !['A', 'B', 'C', 'D'].every(
              (key) =>
                  options[key] is String &&
                  (options[key] as String).trim().isNotEmpty,
            ) ||
            !['A', 'B', 'C', 'D'].contains(row['correct_key'])) {
          throw const QuizAiException('Format soal AI tidak valid.');
        }
        return row;
      }).toList();
    } on FunctionException catch (error) {
      final message = switch (error.status) {
        401 => 'Sesi berakhir. Buka kembali aplikasi lalu coba lagi.',
        403 => 'Pembuatan soal hanya tersedia untuk host ruang.',
        404 => 'Fungsi quiz-proxy belum diaktifkan di Supabase.',
        429 => 'Batas permintaan AI tercapai. Tunggu sebentar lalu coba lagi.',
        503 => 'Konfigurasi peladen AI belum lengkap.',
        _ => 'Peladen AI sedang bermasalah. Coba lagi nanti.',
      };
      throw QuizAiException(message);
    }
  }
}
