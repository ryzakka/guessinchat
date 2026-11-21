import 'dart:io';

const _mimeTypes = {
  'html': 'text/html; charset=utf-8',
  'js': 'application/javascript; charset=utf-8',
  'json': 'application/json',
  'wasm': 'application/wasm',
  'css': 'text/css; charset=utf-8',
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'webp': 'image/webp',
  'svg': 'image/svg+xml',
  'ttf': 'font/ttf',
  'otf': 'font/otf',
  'woff': 'font/woff',
  'woff2': 'font/woff2',
};

Future<void> main() async {
  final project = File.fromUri(Platform.script).parent.parent;
  final site = Directory('${project.path}/site');
  if (!File('${site.path}/index.html').existsSync()) {
    stderr.writeln('Jalankan BUILD_WEB_LOKAL.bat dahulu.');
    exitCode = 1;
    return;
  }
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8080);
  stdout.writeln('Buka http://localhost:8080 — tekan Ctrl+C untuk berhenti.');
  await for (final request in server) {
    try {
      final segments = request.uri.pathSegments;
      if (segments.any(
        (s) =>
            s == '..' ||
            s.startsWith('.') ||
            s.contains('\\') ||
            s.contains('/'),
      )) {
        request.response.statusCode = HttpStatus.forbidden;
      } else {
        var file = File('${site.path}/${segments.join('/')}');
        if (!file.existsSync()) file = File('${site.path}/index.html');
        final ext = file.path.split('.').last.toLowerCase();
        request.response.headers.set(
          HttpHeaders.contentTypeHeader,
          _mimeTypes[ext] ?? 'application/octet-stream',
        );
        request.response.headers.set(
          HttpHeaders.cacheControlHeader,
          'no-store',
        );
        if (request.method != 'HEAD') {
          await request.response.addStream(file.openRead());
        }
      }
    } catch (_) {
      request.response.statusCode = HttpStatus.internalServerError;
    }
    await request.response.close();
  }
}
