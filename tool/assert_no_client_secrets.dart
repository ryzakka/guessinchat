import 'dart:convert';
import 'dart:io';

/// A focused check for provider keys and privileged Supabase keys in web output.
/// Reports file paths only, never matching key values.
Future<void> assertNoClientSecrets(Directory directory) async {
  final googleKey = RegExp(r'AIza[0-9A-Za-z_-]{35}');
  final privateKey = RegExp(r'sb_secret_[A-Za-z0-9_-]{20,}');
  final jwt = RegExp(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+');
  final failures = <String>[];
  await for (final entry in directory.list(
    recursive: true,
    followLinks: false,
  )) {
    if (entry is! File ||
        !RegExp(r'\.(js|json|map|html|css|txt)$').hasMatch(entry.path))
      continue;
    final content = await entry.readAsString(
      encoding: const Utf8Codec(allowMalformed: true),
    );
    var secret = googleKey.hasMatch(content) || privateKey.hasMatch(content);
    if (!secret) {
      for (final token in jwt.allMatches(content)) {
        try {
          final payload = jsonDecode(
            utf8.decode(
              base64Url.decode(
                base64Url.normalize(token.group(0)!.split('.')[1]),
              ),
            ),
          );
          if (payload is Map && payload['role'] == 'service_role') {
            secret = true;
            break;
          }
        } catch (_) {
          /* Not a JWT payload; ignore this match. */
        }
      }
    }
    if (secret) failures.add(entry.path.substring(directory.path.length + 1));
  }
  if (failures.isNotEmpty) {
    throw StateError(
      'Hasil web masih memuat pola kunci rahasia: ${failures.join(', ')}. '
      'Pindahkan kunci ke backend, lalu build ulang.',
    );
  }
}

Future<void> main(List<String> args) async {
  final directory = Directory(args.isEmpty ? 'build/web' : args.single);
  try {
    await assertNoClientSecrets(directory);
    stdout.writeln(
      'Tidak ditemukan pola kunci Google atau kunci privat Supabase pada ${directory.path}.',
    );
  } catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
