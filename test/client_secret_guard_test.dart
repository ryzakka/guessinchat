import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import '../tool/assert_no_client_secrets.dart';

void main() {
  late Directory directory;
  setUp(
    () async =>
        directory = await Directory.systemTemp.createTemp('secret-guard-test-'),
  );
  tearDown(() async => directory.delete(recursive: true));
  test('Rejects embedded Google keys without printing their value', () async {
    final value = 'AIza${List.filled(35, 'z').join()}';
    await File(
      '${directory.path}/main.dart.js',
    ).writeAsString('const key="$value";');
    await expectLater(
      assertNoClientSecrets(directory),
      throwsA(
        isA<StateError>().having(
          (e) => '$e'.contains(value),
          'does not echo the key',
          false,
        ),
      ),
    );
  });
  test(
    'Allows a public anon JWT but rejects a privileged service role',
    () async {
      String token(String role) =>
          '${base64Url.encode(utf8.encode('{"alg":"HS256"}')).replaceAll('=', '')}.${base64Url.encode(utf8.encode(jsonEncode({'role': role}))).replaceAll('=', '')}.testsignature';
      final file = File('${directory.path}/main.dart.js');
      await file.writeAsString(token('anon'));
      await assertNoClientSecrets(directory);
      await file.writeAsString(token('service_role'));
      await expectLater(assertNoClientSecrets(directory), throwsStateError);
    },
  );
}
