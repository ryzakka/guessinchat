import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import '../tool/prepare_pages.dart';

void main() {
  late Directory root;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('guessinchat-pages-test-');
    for (final name in ['index.html', 'main.dart.js', 'flutter_bootstrap.js']) {
      final file = File('${root.path}/build/web/$name');
      await file.parent.create(recursive: true);
      await file.writeAsString('test $name');
    }
  });
  tearDown(() async => root.delete(recursive: true));

  test('Copies nested assets and Cloudflare rules', () async {
    final asset = File('${root.path}/build/web/assets/icon.png');
    await asset.parent.create(recursive: true);
    await asset.writeAsBytes([1, 2, 3]);
    final redirects = File('${root.path}/web/_redirects');
    await redirects.parent.create(recursive: true);
    await redirects.writeAsString('/* /index.html 200');
    await preparePages(root);
    expect(File('${root.path}/site/assets/icon.png').readAsBytesSync(), [
      1,
      2,
      3,
    ]);
    expect(
      File('${root.path}/site/_redirects').readAsStringSync(),
      '/* /index.html 200',
    );
  });

  test('Replaces generated output and removes stale assets', () async {
    await File('${root.path}/build/web/stale.txt').writeAsString('old');
    await preparePages(root);
    await File('${root.path}/build/web/stale.txt').delete();
    await File('${root.path}/build/web/main.dart.js').writeAsString('new');
    await preparePages(root);
    expect(File('${root.path}/site/stale.txt').existsSync(), isFalse);
    expect(File('${root.path}/site/main.dart.js').readAsStringSync(), 'new');
  });

  test(
    'Keeps the previous deployment when the new build is incomplete',
    () async {
      await preparePages(root);
      await File('${root.path}/build/web/main.dart.js').delete();
      await expectLater(preparePages(root), throwsStateError);
      expect(
        File('${root.path}/site/main.dart.js').readAsStringSync(),
        'test main.dart.js',
      );
    },
  );

  test('Refuses to overwrite an unrelated site directory', () async {
    await Directory('${root.path}/site').create();
    await File('${root.path}/site/important.txt').writeAsString('keep');
    await expectLater(preparePages(root), throwsStateError);
    expect(File('${root.path}/site/important.txt').readAsStringSync(), 'keep');
  });

  test('Refuses a secret-bearing build before replacing the previous site', () async {
    await preparePages(root);
    final previous = File('${root.path}/site/main.dart.js').readAsStringSync();
    final synthetic = 'AIza${List.filled(35, 'z').join()}';
    await File('${root.path}/build/web/main.dart.js').writeAsString(synthetic);
    await expectLater(preparePages(root), throwsStateError);
    expect(File('${root.path}/site/main.dart.js').readAsStringSync(), previous);
  });

  test('Refuses to overwrite a nested Git repository', () async {
    await preparePages(root);
    await Directory('${root.path}/site/.git').create();
    await expectLater(preparePages(root), throwsStateError);
    expect(Directory('${root.path}/site/.git').existsSync(), isTrue);
  });

  test('Rejects oversized files before replacing a deployment', () async {
    await preparePages(root);
    final file = await File(
      '${root.path}/build/web/too-large.bin',
    ).open(mode: FileMode.write);
    await file.truncate(25 * 1024 * 1024 + 1);
    await file.close();
    await expectLater(preparePages(root), throwsStateError);
    expect(File('${root.path}/site/too-large.bin').existsSync(), isFalse);
    expect(File('${root.path}/site/main.dart.js').existsSync(), isTrue);
  });
}
