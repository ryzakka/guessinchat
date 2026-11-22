import 'dart:convert';
import 'dart:io';
import 'assert_no_client_secrets.dart';

const _marker = '.guessinchat_pages_output';
const _maxFileBytes = 25 * 1024 * 1024;

/// Copies a completed local Flutter web build to the Git-tracked site folder.
/// The previous site stays intact if validation or copying fails.
Future<void> preparePages(Directory project) async {
  final build = Directory('${project.path}/build/web');
  final site = Directory('${project.path}/site');
  for (final name in ['index.html', 'main.dart.js', 'flutter_bootstrap.js']) {
    if (!File('${build.path}/$name').existsSync()) {
      throw StateError('build/web/$name belum ada. Jalankan build web dahulu.');
    }
  }
  if (site.existsSync() &&
      (!File('${site.path}/$_marker').existsSync() ||
          FileSystemEntity.typeSync('${site.path}/.git') !=
              FileSystemEntityType.notFound)) {
    throw StateError(
      'Folder site sudah berisi data atau repositori lain. '
      'Ubah nama folder tersebut sebelum menjalankan skrip ini.',
    );
  }
  final files = build.listSync(recursive: true, followLinks: false);
  final requiredCopies = <File>[];
  for (final entity in files) {
    if (entity is Link) {
      throw StateError('Symlink tidak didukung: ${entity.path}');
    }
    if (entity is! File) continue;
    if (entity.lengthSync() > _maxFileBytes) {
      throw StateError(
        'Berkas melebihi batas 25 MiB Cloudflare Pages: ${entity.path}',
      );
    }
    requiredCopies.add(entity);
  }
  if (requiredCopies.length > 20000) {
    throw StateError('Hasil build melebihi 20.000 berkas.');
  }
  await assertNoClientSecrets(build);
  // A unique sibling directory allows rename/rollback on the same volume.
  final stage = await project.createTemp('.pages-staging-');
  final previous = Directory('${stage.path}.previous');
  var installed = false;
  try {
    for (final file in requiredCopies) {
      final relative = file.path.substring(build.path.length + 1);
      final target = File('${stage.path}/$relative');
      await target.parent.create(recursive: true);
      await file.copy(target.path);
    }
    for (final name in ['_headers', '_redirects']) {
      final source = File('${project.path}/web/$name');
      if (source.existsSync()) await source.copy('${stage.path}/$name');
    }
    await File(
      '${stage.path}/$_marker',
    ).writeAsString('GuessInChat generated output\n');
    await File('${stage.path}/deploy-info.json').writeAsString(
      jsonEncode({
        'built_at_utc': DateTime.now().toUtc().toIso8601String(),
        'generated_locally': true,
      }),
    );
    if (site.existsSync()) await site.rename(previous.path);
    try {
      await stage.rename(site.path);
      installed = true;
    } catch (_) {
      if (previous.existsSync()) await previous.rename(site.path);
      rethrow;
    }
    if (previous.existsSync()) await previous.delete(recursive: true);
    stdout.writeln('Selesai: site/ (${requiredCopies.length} berkas build).');
    stdout.writeln(
      'Push folder site ke GitHub. Output directory Cloudflare: site',
    );
  } finally {
    if (!installed && stage.existsSync()) await stage.delete(recursive: true);
  }
}

Future<void> main() async {
  try {
    final project = File.fromUri(Platform.script).parent.parent;
    await preparePages(project);
  } catch (error) {
    stderr.writeln('Gagal menyiapkan Cloudflare Pages: $error');
    exitCode = 1;
  }
}
