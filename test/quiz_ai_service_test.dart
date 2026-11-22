import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:guessinchat/services/quiz_ai_service.dart';

void main() {
  test(
    'Client sends quiz parameters to Supabase without a Gemini credential',
    () async {
      late http.Request request;
      final client = SupabaseClient(
        'https://example.supabase.co',
        'public-test-key',
        httpClient: MockClient((r) async {
          request = r;
          return http.Response(
            jsonEncode({
              'questions': [
                {
                  'question': 'Pertanyaan?',
                  'options': {
                    'A': 'Satu',
                    'B': 'Dua',
                    'C': 'Tiga',
                    'D': 'Empat',
                  },
                  'correct_key': 'A',
                },
              ],
            }),
            200,
            request: r,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      final result = await QuizAiService(client).generate(
        roomCode: 'RM-TEST',
        category: 'Sains',
        difficultyKey: 'mudah',
        count: 1,
      );
      expect(result.single['correct_key'], 'A');
      expect(request.url.path, '/functions/v1/quiz-proxy');
      expect(jsonDecode(request.body), {
        'room_code': 'RM-TEST',
        'category': 'Sains',
        'difficulty': 'mudah',
        'count': 1,
      });
      expect(request.headers.containsKey('x-goog-api-key'), isFalse);
    },
  );
  test('Quota errors become an actionable UI message', () async {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'public-test-key',
      httpClient: MockClient(
        (r) async => http.Response(
          '{"error":"quota"}',
          429,
          request: r,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
    addTearDown(client.dispose);
    await expectLater(
      QuizAiService(client).generate(
        roomCode: 'RM-TEST',
        category: 'Sains',
        difficultyKey: 'mudah',
        count: 1,
      ),
      throwsA(
        isA<QuizAiException>().having(
          (e) => e.message,
          'message',
          contains('Batas permintaan'),
        ),
      ),
    );
  });
}
