# GuessInChat — Antarmuka Responsif

## Memasang ZIP perubahan
1. Tutup aplikasi yang sedang dijalankan.
2. Ekstrak ZIP perubahan ke folder proyek yang berisi pubspec.yaml.
3. Gabungkan folder lib/ dan test/; izinkan menimpa berkas yang sama.
   Jangan menghapus berkas lain di dalam folder lib/.
4. Jalankan `flutter pub get`, lalu jalankan ulang aplikasi dari Android Studio
   atau dengan `flutter run`.

ZIP lengkap berisi sumber asli beserta perubahan ini, termasuk aset dan video
asli. Struktur platform mengikuti ZIP sumber yang Anda unggah; paket ini tidak
menambahkan folder Android/iOS/web yang tidak ada dalam sumber asli.

## Perubahan tampilan
- Ponsel: tab Soal/Chat menjaga soal dan percakapan tetap terbaca tanpa tumpang tindih.
- Ruang tunggu turnamen: tab Pemain/Chat pada layar sempit.
- Tablet/desktop: panel berdampingan ketika lebar dan tinggi mencukupi.
- Soal baru otomatis membuka tab Soal; saat keyboard terbuka, Chat ditampilkan.
- Formulir buat ruang dan detail ruang dapat digulir pada layar kecil dan mendatar.
- Keyboard dipertimbangkan dalam tinggi formulir; navigasi bawah disembunyikan
  selama keyboard terbuka agar ruang input tidak menyempit dua kali.
- Nama ruang dan indikator pemain pada header ponsel lebih ringkas.
- Papan skor menyesuaikan tinggi layar dan memotong kode ruang panjang dengan rapi.
- Listener kolom chat dilepas saat panel ditutup, agar pergantian tab aman.

## Perbaikan terkait soal host
- Menghapus signOut otomatis pada startup agar identitas akun dapat dipulihkan.
- Host memuat ulang sesi setelah menyimpan soal, termasuk soal dari antrean,
  sehingga tidak hanya mengandalkan notifikasi Realtime.
- Waktu closed_at dikirim sebagai UTC dengan penanda zona waktu.
- Parameter RPC pemeriksaan password disesuaikan dengan p_room_code/p_password
  pada fungsi database yang Anda kirim.

Kode yang diperiksa menutup kuis melalui UPDATE langsung. Fungsi
close_quiz_atomic yang dibahas sebelumnya tidak dipanggil pada jalur ini.
Perubahan tampilan ini tidak memerlukan perubahan tabel atau SQL baru.
Coba dengan ruang dan soal baru; data status/waktu sesi lama tidak diubah.

## Validasi
- Flutter 3.38.9, Dart 3.10.8 (sesuai batas minimum SDK proyek).
- 12 tes widget lulus: 320x568, 360x640, 390x844, 768x1024, 1024x768,
  1366x768, 844x390; perpindahan tab/soal; keyboard; formulir; listener chat.
- Analisis seluruh proyek: 0 error, 36 warning dan 102 info lint.
- APK belum dibangun karena lingkungan pemeriksaan tidak memiliki Android SDK.
  Percobaan bundle Linux juga terhenti karena clang++ tidak tersedia.
- Pengujian tidak menghubungi database produksi dan belum menguji permainan
  multipemain langsung. Buat ruang baru untuk verifikasi host dan pemain lain.

Jalankan ulang tes melalui `flutter test`.

## Berkas yang diperbarui
- lib/main.dart
- lib/screens/basic/basic_chat_screen.dart
- lib/screens/basic/basic_chat_widgets.dart
- lib/screens/basic/basic_quiz_sheet.dart
- lib/screens/basic/basic_screen_builders.dart
- lib/screens/main/main_shell.dart
- lib/screens/shared/quiz_controller.dart
- lib/screens/shared/room_panel.dart
- lib/screens/tournament/tournament_screen.dart
- lib/screens/tournament/tournament_screen_builders.dart
- lib/widgets/create_room_sheet.dart
- lib/widgets/room_detail_sheet.dart
- lib/widgets/responsive_pane_view.dart
- test/responsive_layout_test.dart
- test/create_room_responsive_test.dart
