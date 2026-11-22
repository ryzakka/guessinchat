# Pasang dukungan multi-key GuessInChat

Pembaruan ini menggantikan quiz-proxy versi satu key. Tidak berisi API key asli.

## Jika migrasi dan paket sebelumnya sudah terpasang

1. Ekstrak ZIP ini ke akar proyek Flutter dan izinkan penggantian berkas.
2. Supabase Dashboard → Edge Functions → quiz-proxy → editor kode.
3. Ganti seluruh isi index.ts dengan berkas supabase/functions/quiz-proxy/index.ts
   dari paket ini, lalu Deploy updates. Tetap gunakan nama function quiz-proxy.
4. Pertahankan Verify JWT OFF sesuai supabase/config.toml. Kode tetap memverifikasi
   sesi melalui Supabase Auth, identitas host, dan kuota database.
5. Edge Functions → Secrets → tambahkan atau perbarui satu secret:

   Name: GEMINI_API_KEYS

   Value (contoh saja, ganti placeholder dengan key baru):

   ```json
   [
     "KEY_BARU_1",
     "KEY_BARU_2",
     "KEY_BARU_3"
   ]
   ```

6. Klik Save. Nilai boleh berupa JSON satu baris atau beberapa baris.
7. Login sebagai host ruangan dan coba buat soal lewat aplikasi.

Migrasi SQL yang sudah berhasil dijalankan tidak perlu diulang. Pembaruan
multi-key ini tidak membutuhkan perubahan Flutter atau build ulang web jika
paket proxy sebelumnya sudah terpasang. Paket ini tetap menyertakan perubahan
Flutter sebelumnya agar berkas quiz_ai_service.dart tidak terlewat.

GEMINI_API_KEYS diprioritaskan jika ada. GEMINI_API_KEY (tunggal) hanya dipakai
jika secret daftar tidak ada. Daftar kosong atau JSON rusak menghasilkan 503;
tidak diam-diam memakai key tunggal. Jangan isi deklarasi Dart, tanda backslash,
atau koma sesudah key terakhir. Maksimal 50 key, duplikat dibuang otomatis.

## Pergantian key

- Key awal bergiliran dalam setiap instance Edge Function.
- Jika key ditolak (401/403), kuota tercapai (429), server Gemini bermasalah
  (5xx), jaringan gagal, atau Google menandai API_KEY_INVALID/API_KEY_EXPIRED
  pada HTTP 400, coba key berikutnya.
- Total waktu Gemini dibatasi 45 detik dan tiap percobaan multi-key 30 detik.
  Setiap key dicoba maksimal sekali dalam satu permintaan. Tidak selalu semua
  key sempat dicoba jika terjadi timeout panjang.
- Error permintaan lain, model tidak ditemukan, dan jawaban sukses yang rusak
  tidak diulang dengan semua key. Batas host/proyek di database tetap berlaku;
  pergantian key tidak membuat claim database tambahan.
- Rotasi bersifat per instance, bukan pembagian beban global atau penyimpanan
  status kesehatan key antar instance. Key yang gagal dapat dicoba lagi pada
  permintaan lain.
- Key dari proyek Google yang sama berbagi kuota proyek. Menambah key dalam
  proyek yang sama tidak menambah kuota.

Gunakan key pengganti untuk semua key yang sudah terpapar di chat atau web.
Simpan key asli hanya di Secrets; jangan tempel di index.ts, Dart, atau Git.
Setelah pengganti teruji, nonaktifkan key lama di Google AI Studio/Cloud Console.

## Validasi

Tes backend dengan layanan tiruan:

```sh
node --experimental-strip-types --test supabase/functions/quiz-proxy/index.test.ts
```

Belum dideploy atau diuji dengan key produksi di akun Supabase Anda.

Referensi:
https://supabase.com/docs/guides/functions/secrets
https://aistudio.google.com/docs/rate-limits
