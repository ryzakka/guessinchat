# GuessInChat: build lokal → GitHub → Cloudflare Pages

Flutter dibangun di laptop. Cloudflare hanya menyajikan hasil yang sudah
di-commit ke folder `site/`; tidak ada GitHub Actions atau build Flutter di cloud.

## 1. Pasang paket ini

Ekstrak ke folder proyek yang berisi `pubspec.yaml`, lalu gabungkan foldernya.
Pasang Flutter yang mendukung Dart 3.10.8 atau lebih baru (paket diuji dengan
Flutter 3.38.9). `flutter` dan `dart` harus tersedia di PATH.

Jika `lib/config/api_config.dart` belum ada, salin
`lib/config/api_config.example.dart` menjadi `api_config.dart` dan atur kunci
lokal Anda. Konfigurasi lokal yang sudah ada tidak ditimpa oleh paket kecil ini.

## 2. Build di Windows

Klik dua kali **BUILD_WEB_LOKAL.bat**. Skrip menjalankan:

```sh
flutter pub get
flutter build web --release --no-pub --base-href / --pwa-strategy none --no-web-resources-cdn --no-source-maps --no-wasm-dry-run
dart run tool/prepare_pages.dart
```

Tunggu sampai muncul **SELESAI**. Hasil Flutter ada di `build/web/`, lalu salinan
siap GitHub disiapkan di `site/`. `build/` tetap diabaikan Git; **site/ harus
ikut di-commit**. Tidak perlu menyalin berkas secara manual.

Pada macOS/Linux, jalankan `sh build_web_lokal.sh`.

Untuk memeriksa hasil build di laptop, jalankan **PREVIEW_WEB_LOKAL.bat**, lalu
buka <http://localhost:8080>. Jangan membuka `index.html` melalui `file://`.

## 3. Push ke GitHub

Anda boleh memakai GitHub Desktop. Pastikan perubahan di dalam `site/` ikut
di-commit dan di-push. ZIP proyek saja tidak cukup: Cloudflare harus menerima
`site/index.html`, `site/main.dart.js`, `site/assets/`, dan berkas lainnya.

Untuk **repositori baru**, buat repositori GitHub kosong, lalu jalankan dari
folder proyek (ganti USERNAME dan NAMA-REPO):

```sh
git init
git branch -M main
git remote add origin https://github.com/USERNAME/NAMA-REPO.git
git add site .gitignore README_CLOUDFLARE_PAGES.md
git commit -m "Deploy GuessInChat web"
git push -u origin main
```

Perintah ini hanya mengirim hasil web, panduan, dan aturan Git. Sumber Flutter
tetap tersedia di laptop. Jika repositori sudah ada, gunakan remote dan branch
yang sudah Anda pilih; jangan jalankan `git remote add origin` lagi.

Untuk pembaruan berikutnya: jalankan BUILD_WEB_LOKAL.bat, lalu:

```sh
git add site
git commit -m "Update GuessInChat web"
git push
```

Jika hanya mengubah sumber Flutter tanpa build ulang, website masih akan memakai
hasil build sebelumnya.

## 4. Hubungkan ke Cloudflare Pages

Buka Workers & Pages → Create application → Pages → Import an existing Git
repository, lalu pilih repositori tersebut. Pilih Pages, bukan Workers.

| Pengaturan | Nilai |
| --- | --- |
| Project name | Nama yang tersedia, misalnya `guessinchat-dhimas` |
| Production branch | `main` |
| Framework preset | `None` |
| Build command | `exit 0` |
| Build output directory | `site` |
| Root directory | Kosong / root repositori |

Setelah deployment berhasil, Cloudflare memberikan alamat seperti
`https://guessinchat-dhimas.pages.dev`. Nama tersebut hanya contoh; ketersediaan
ditentukan Cloudflare. Push berikutnya akan memicu deployment hasil build terbaru.

Tidak perlu memasang Flutter di Cloudflare atau menambahkan perintah build Flutter.

## Tentang Supabase dan kunci Gemini

Backend Supabase tetap dipakai untuk autentikasi, ruang, chat, dan kuis.
Aktifkan Anonymous Sign-Ins pada proyek Supabase jika menggunakan login anonim
seperti aplikasi ini. Atur URL situs/redirect Supabase jika nanti menggunakan
OAuth atau magic link; login anonim tidak memakai redirect OAuth.

**Kunci Gemini yang dipakai langsung oleh Flutter web dapat dibaca pengunjung
dari JavaScript atau permintaan jaringan.** Mengabaikan api_config.dart dari
Git atau memakai repositori privat tidak menyembunyikan kunci dalam hasil build.
Untuk penggunaan publik, pindahkan panggilan Gemini ke backend/proxy dan simpan
kunci di sana. Paket ini menyiapkan build/deployment; belum memindahkan API Gemini.

Jika file kunci pernah masuk ke riwayat Git publik, mengabaikannya sekarang tidak
menghapus riwayat tersebut; ganti kunci yang sudah terpapar.

## Jika deployment bermasalah

- 404 di alamat utama: pastikan `site/index.html` ada di GitHub, dan output directory adalah `site`.
- Versi lama: build ulang, commit perubahan `site/`, push, lalu lakukan hard refresh.
- Build lokal gagal: jangan push hasil lama; periksa pesan kesalahan di jendela build.
- Penyiapan menolak folder site: folder itu bukan hasil skrip ini atau berisi Git terpisah.
  Ubah nama folder lama terlebih dahulu; skrip tidak menghapus data tersebut.

## Referensi

- <https://docs.flutter.dev/deployment/web>
- <https://developers.cloudflare.com/pages/framework-guides/deploy-anything/>
- <https://developers.cloudflare.com/pages/configuration/build-configuration/>

## Validasi paket

Build web release berhasil dengan Flutter 3.38.9 / Dart 3.10.8.
18 tes lulus, termasuk 6 tes penyiapan deployment. Preview HTTP untuk HTML,
JavaScript, WebAssembly, ikon, dan fallback SPA berhasil diperiksa.
Hasil build pemeriksaan berjumlah 33 berkas, sekitar 37 MiB total, dan berkas
terbesar sekitar 6,8 MiB. Hasil build tidak disertakan dalam paket sumber ini:
jalankan skrip di laptop Anda sebelum push ke GitHub.
