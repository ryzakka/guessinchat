#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")"
flutter pub get
flutter build web --release --no-pub --base-href / --pwa-strategy none --no-web-resources-cdn --no-source-maps --no-wasm-dry-run
dart run tool/prepare_pages.dart
