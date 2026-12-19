# GuessInChat dan Supabase

Pemeriksaan ini memakai ekspor metadata Supabase berisi 370 baris. Tidak ada migrasi, perubahan kebijakan akses, atau penulisan ke proyek Supabase selama pemeriksaan.

## Peta fitur

| Tampilan | Sumber dan perilaku |
| --- | --- |
| Beranda dan jelajah | Daftar ruang meminta 22 kolom dari `rooms` setiap 15 detik. Kolom `password` dikecualikan. Tampilan `rooms_public` belum memuat pengaturan lengkap. Jumlah pemain aktif memakai `presence` dan mengecualikan penonton. |
| Detail ruang | `check_room_password` memeriksa sandi. `get_online_players` memakai ambang aktif 45 detik. Mode duel memiliki dua kursi. Pemain yang kembali dengan ID sama tidak memakai kursi tambahan. |
| Peran dan kehadiran | `upsert_presence` mencatat peran host, pemain, atau penonton. Identitas host mengikuti `host_id`. Setelah bergabung, `log_room_visit` mencatat kunjungan. Penonton tidak menambah statistik bermain. |
| Obrolan | Aplikasi mengambil hingga 200 pesan terbaru. Permintaan kuis, ringkasan hasil, dan komentar bot ditampilkan sesuai jenisnya. Panel reaksi membaca `message_reactions` saat dibuka, setelah `toggle_message_reaction`, dan saat dimuat ulang. |
| Kuis | Waktu tersisa dihitung dari `quiz_sessions.created_at`. Jawaban dicatat sekali per sesi dan pengguna. Setelah penyimpanan berhasil, aplikasi memanggil `upsert_score` dan `update_player_stats`. Host menutup sesi saat waktu habis atau semua peserta aktif menjawab. |
| Bantuan kuis | `grant_default_powerups` dan `use_powerup` mengelola stok per pengguna dan ruang. Aplikasi menerapkan 50:50, poin ganda, dan pelindung rentetan jawaban benar. `time_freeze` belum digunakan karena skema belum menyimpan perubahan tenggat bersama per sesi. |
| Turnamen | Minimal dua peserta aktif harus siap. Status turnamen mengikuti `rooms`. Peristiwa `tournament_start` menyimpan skor awal dan daftar peserta dalam `payload`. Peringkat dan podium memakai selisih skor. `request_rematch` memberi tahu host, lalu `start_rematch` mengatur ulang kesiapan tanpa menghapus skor ruang. |
| Profil dan peringkat | `profiles.total_score` menjadi acuan skor kumulatif. Riwayat menampilkan hingga 20 ruang dan 20 lencana terbaru dari `room_visits` dan `player_moment_badges` milik pengguna. |

Tujuh tabel masuk publikasi Realtime, yaitu `messages`, `presence`, `quiz_answers`, `quiz_sessions`, `room_events`, `rooms`, dan `scores`. Profil, reaksi, riwayat, dan stok bantuan perlu dibaca ulang sesuai tindakan pengguna.

## Sebelum dipakai untuk kompetisi

- Kebijakan baca sesi dan jawaban masih luas. Batasi akses ke kunci jawaban dan pilihan pemain lain sebelum sesi ditutup. Validasi pembuatan serta penutupan sesi oleh host di server.
- Kebijakan pesan perlu memverifikasi keanggotaan dan identitas pengirim. Batasi juga akses langsung ke kolom sandi ruang. Pemeriksaan sandi dan kapasitas di UI belum menjamin pembatasan di server.
- Penyimpanan jawaban, penambahan skor ruang, dan pembaruan profil berjalan terpisah. Jika koneksi putus di antaranya, nilai bisa berbeda. Untuk kompetisi, gunakan satu transaksi server yang menghitung skor, memvalidasi bantuan, dan menolak penghitungan ganda.
- Pertandingan yang dimulai oleh versi lama mungkin belum memiliki skor awal. Uji podium menggunakan turnamen baru di versi ini. Efek bantuan yang sedang aktif hanya disimpan di perangkat selama ronde berlangsung.

## Skenario uji integrasi yang belum dijalankan

1. Gunakan dua akun pemain dan satu penonton di proyek uji. Buat duel terkunci, coba sandi salah lalu benar, dan pastikan penonton tidak mengambil kursi.
2. Tukar pesan dan reaksi, lalu buka kembali panel reaksi dari akun lain. Ajukan kuis ke host dan pastikan masuk ulang tidak membuka kembali permintaan lama.
3. Coba jawab dari dua tab dengan akun yang sama. Periksa satu baris jawaban dan satu penambahan skor. Masuk ulang di tengah ronde dan cocokkan penghitung waktunya.
4. Jalankan dua turnamen di ruang yang sama. Periksa kesiapan, skor pertandingan kedua, podium, dan permintaan tanding ulang. Keluar dan masuk kembali di antara ronde sebagai host.
5. Pastikan reset skor ruang tidak mengurangi skor kumulatif profil. Periksa daftar kunjungan dan perolehan lencana setelah lima jawaban benar beruntun.

## Pratinjau web

Tangkapan layar dari build rilis di Chromium. Pilih **Latihan solo** untuk mencoba tiga soal tanpa masuk. Ketuk maskot untuk mengganti posenya. Tombol di sebelah **Cara bermain** mengurangi animasi selama sesi berjalan.

| Masuk | Latihan solo | Jawaban benar | Hasil |
| --- | --- | --- | --- |
| ![Halaman masuk](docs/pratinjau/masuk.png) | ![Pertanyaan latihan solo](docs/pratinjau/latihan-solo.png) | ![Konfeti dan poin](docs/pratinjau/benar.png) | ![Ulasan tiga soal](docs/pratinjau/hasil.png) |

Pada ponsel 390 × 844 piksel, pilihan tersusun vertikal. Layar yang lebih lebar menampilkan dua kolom jika teks muat. Di desktop, tekan **A**, **B**, **C**, atau **D** untuk menjawab.

- [Ponsel kecil, 320 × 568](docs/pratinjau/ponsel-kecil.png)
- [Lanskap, 667 × 375](docs/pratinjau/lanskap.png)
- [Desktop, 1280 × 720](docs/pratinjau/desktop.png)
