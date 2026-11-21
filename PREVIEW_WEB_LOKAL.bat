@echo off
setlocal
pushd "%~dp0"
where dart >nul 2>&1
if errorlevel 1 (
  echo Dart tidak ditemukan. Tambahkan flutter\bin ke PATH.
  popd
  pause
  exit /b 1
)
call dart run tool\serve_pages.dart
set "PREVIEW_EXIT=%errorlevel%"
popd
if not "%PREVIEW_EXIT%"=="0" pause
exit /b %PREVIEW_EXIT%
