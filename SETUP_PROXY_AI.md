# Memperbaiki GH013 dan memindahkan kunci AI ke backend

GitHub menolak push karena kunci Google/Gemini tertanam di JavaScript hasil build.
`lib/config/api_config.dart` boleh diabaikan Git, tetapi kuncinya tetap masuk
bundle jika dipakai langsung oleh Flutter. Kunci provider juga tetap terbuka
jika dimasukkan melalui `--dart-define`.

Paket ini mengubah alur menjadi **Flutter → Supabase quiz-proxy → Gemini**.
Kunci provider hanya dibaca oleh Edge Function dari Secrets, bukan dikirim ke
Flutter. Supabase URL dan anon/publishable key yang memang publik tetap boleh
berada di aplikasi.

## 1. Pasang paket

Ekstrak isi ZIP ke folder proyek yang berisi `pubspec.yaml`, izinkan penggantian
berkas. Paket ini diterapkan di atas versi perbaikan desain terakhir. Tidak perlu
mengisi `lib/config/api_config.dart` lagi; berkas tersebut tidak lagi diimpor.

## 2. Aktifkan backend sekali di Supabase

Gunakan proyek yang sama dengan URL Supabase di `lib/main.dart`.

1. Buka **SQL Editor**. Jalankan seluruh isi
   `supabase/migrations/202611220001_quiz_ai_limits.sql`.
2. Buka **Edge Functions**, buat function bernama **`quiz-proxy`** melalui editor.
   Salin seluruh isi `supabase/functions/quiz-proxy/index.ts`, lalu deploy.
3. Pada pengaturan function, nonaktifkan pemeriksaan gateway **Verify JWT**
   sesuai `supabase/config.toml`. Function ini tetap memvalidasi sesi pengguna
   melalui Supabase Auth dan RPC khusus host; pengguna tanpa sesi tetap ditolak.
   Ini mendukung proyek dengan signing key JWT asimetris.
4. Pada **Edge Function Secrets**, isi:

   | Nama | Isi |
   | --- | --- |
   | `GEMINI_API_KEYS` | Daftar JSON key baru, misalnya `["KEY_BARU_1","KEY_BARU_2"]`. Isi hanya di Supabase Secrets |
   | `GEMINI_API_KEY` | Opsional untuk kompatibilitas satu key. Hanya dibaca jika `GEMINI_API_KEYS` tidak ada |
   | `GEMINI_MODEL` | Opsional; default `gemini-3.5-flash-lite`. Sesuaikan jika proyek Anda memakai model lain yang tersedia |
   | `ALLOWED_ORIGINS` | Opsional; URL Pages Anda, misalnya `https://nama-proyek.pages.dev`. Pisahkan beberapa origin dengan koma |

   Jangan menempel deklarasi Dart (`static const ...`) ke kolom Value.
   Daftar JSON memakai tanda petik ganda dan tidak boleh ada koma setelah elemen terakhir.
   Lihat `PASANG_MULTI_KEY.md` untuk langkah mengganti function yang sudah dipasang.

   `SUPABASE_URL` dan anon/publishable key sudah disediakan oleh runtime Supabase.
   Function ini tidak membutuhkan service-role key.
5. Setelah pengganti aktif dan bekerja, nonaktifkan/hapus kunci Google lama yang
   pernah dimasukkan ke aplikasi web. Jangan memilih **allow secret** di GitHub
   untuk mempertahankan kunci asli di bundle publik.

Alternatif deployment melalui Supabase CLI yang sudah terpasang:

```sh
supabase login
supabase functions deploy quiz-proxy --project-ref PROJECT_REF --no-verify-jwt
```

SQL dan Secrets tetap harus disiapkan seperti di atas. Jangan membagikan access
token CLI atau kunci provider.

## 3. Build ulang di laptop

```bat
.\BUILD_WEB_LOKAL.bat --no-pause
```

Skrip membuat `build/web`, memeriksa pola kunci Google dan kunci privat Supabase,
lalu memperbarui `site`. Jika masih ada pola kunci, proses berhenti sebelum
menimpa `site`. Pemeriksa tidak mencetak isi kunci. Pemeriksaan pola ini bukan
pengganti seluruh pemindaian secret GitHub.

Untuk memeriksa kembali hasil yang akan dikirim:

```sh
dart run tool/assert_no_client_secrets.dart site
```

## 4. Bersihkan commit yang ditolak

Menambah commit baru dengan bundle bersih tidak menghapus kunci dari commit lama.
GitHub memerlukan kunci dihapus dari semua commit yang akan dikirim.

Periksa commit terakhir:

```sh
git log -1 --format=%H
```

**Jika hasilnya tepat `ee7c431a625c19b24da9950e731a02aa1de1719b`**, yaitu commit
terakhir yang ditolak pada pesan Anda, setelah build bersih jalankan:

```sh
git rm -r --cached --ignore-unmatch build/web
git rm --cached --ignore-unmatch lib/config/api_config.dart
git add .
git commit --amend --no-edit
git push origin main
```

`--cached` menghentikan pelacakan Git tanpa menghapus berkas lokal.
`--amend` memperbaiki commit terakhir yang belum berhasil dipush. Tidak perlu
force push untuk commit yang memang belum diterima GitHub.

**Jika commit terakhir berbeda**, jangan menjalankan amend secara acak. Periksa:

```sh
git fetch origin
git log --oneline origin/main..HEAD
```

Kirim hasil daftar commit tersebut agar posisi commit yang memuat kunci dapat
ditentukan. Jangan mengirim isi API key. Hindari `git reset --hard` dan force push
sebagai langkah coba-coba.

## Perilaku dan batas bawaan

- Mendukung 1–50 key melalui `GEMINI_API_KEYS`. Key duplikat dihapus otomatis.
- Key awal bergiliran dalam satu instance function. Saat gagal karena otorisasi,
  kuota, error server sementara, atau jaringan, function mencoba key berikutnya.
  Rotasi ini bukan antrean global lintas instance Supabase.
- Setiap key dicoba paling banyak sekali per permintaan, dengan total waktu Gemini
  maksimal 45 detik; tiap percobaan multi-key maksimal 30 detik. Jadi saat timeout
  tidak selalu semua key sempat dicoba.
- Respons sukses yang formatnya rusak tidak memicu generasi ulang dengan key lain.
- Banyak key dari proyek Google yang sama tetap berbagi kuota proyek tersebut.

- Hanya pengguna dengan sesi Supabase valid dan `rooms.host_id` miliknya yang
  boleh membuat soal. Ruang lama yang `host_id`-nya kosong harus dibuat ulang
  atau diperbaiki identitas host-nya oleh pengelola database.
- Satu permintaan membuat 1–5 soal. Antrean 20 soal di aplikasi tetap dibagi
  menjadi beberapa batch.
- Pembatasan tersimpan di database: 8 permintaan/host/menit, 40/proyek/menit,
  dan 1000/proyek/hari UTC. Angka ini dapat diubah pada SQL sebelum dipasang.
- Jawaban AI harus sesuai format soal; error upstream dan kunci tidak diteruskan
  ke pengguna. Kuota yang ditolak tidak memanggil Gemini.
- Sebelum Edge Function, SQL, dan Secrets aktif, situs bisa dibuild tanpa kunci,
  tetapi pembuatan soal AI belum dapat berjalan.

## Pemeriksaan paket

Tes Flutter dan tes backend memakai layanan tiruan. SQL pembatasan juga diuji
di PostgreSQL lokal berbasis WASM, termasuk hak akses dan pergantian jendela waktu.
Deploy produksi belum dilakukan; aktivasi pada dashboard Supabase perlu Anda
lakukan. Tidak ada kunci asli di paket perbaikan ini.

Referensi resmi:

- https://docs.github.com/en/code-security/how-tos/secure-your-secrets/work-with-leak-prevention/push-protection-on-the-command-line
- https://supabase.com/docs/guides/functions/secrets
- https://supabase.com/docs/guides/functions/auth
- https://aistudio.google.com/docs/api-key
