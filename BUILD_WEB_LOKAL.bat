@echo off
setlocal
pushd "%~dp0"
where flutter >nul 2>&1
if errorlevel 1 goto no_flutter
if not exist "lib\config\api_config.dart" (
  echo Konfigurasi lokal belum ada. Salin api_config.example.dart sebagai api_config.dart dan isi konfigurasi Anda.
  goto failed
)
echo [1/3] Memeriksa paket Flutter...
call flutter pub get
if errorlevel 1 goto failed
echo [2/3] Build web release di laptop...
call flutter build web --release --no-pub --base-href "/" --pwa-strategy none --no-web-resources-cdn --no-source-maps --no-wasm-dry-run
if errorlevel 1 goto failed
echo [3/3] Menyiapkan folder site untuk GitHub...
call dart run tool\prepare_pages.dart
if errorlevel 1 goto failed
echo.
echo SELESAI. Push folder site ke GitHub.
echo Cloudflare Pages: Framework None, Build command exit 0, Output directory site.
echo Lihat README_CLOUDFLARE_PAGES.md untuk langkah lengkap.
popd
if /i not "%~1"=="--no-pause" pause
exit /b 0
:no_flutter
echo Flutter tidak ditemukan. Tambahkan folder flutter\bin ke PATH, lalu coba kembali.
:failed
echo.
echo BUILD GAGAL. Folder site lama dipertahankan bila tahap penyiapan gagal.
echo Perbaiki kesalahan di atas sebelum push ke GitHub.
popd
if /i not "%~1"=="--no-pause" pause
exit /b 1
