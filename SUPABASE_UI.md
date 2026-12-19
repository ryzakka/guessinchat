# GuessInChat dan Supabase

Pemeriksaan ini memakai ekspor metadata Supabase berisi 370 baris. Tidak ada migrasi, perubahan kebijakan akses, atau penulisan ke proyek Supabase selama pemeriksaan.

[Ekspresi pemain saat kuis](#ekspresi-antarpemain) · [Indikator mengetik](#siapa-yang-sedang-mengetik) · [Karakter di chat](#karakter-di-chat) · [Animasi karakter](#ekspresi-karakter) · [Pratinjau setelah login](#pratinjau-setelah-login) · [Halaman masuk dan latihan solo](#pratinjau-web)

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


## Pratinjau setelah login

Ikuti Nara dari beranda hingga papan peringkat. Tangkapan layar ini menampilkan antarmuka Flutter asli di Chromium dengan simulasi Supabase lokal. Nama, ruang, pesan, soal, dan skor merupakan data contoh.

**Ponsel** · 390 × 844 piksel. Ketuk gambar untuk memperbesar atau buka tautan di bawahnya untuk melihat layar yang sama di desktop.

### Ekspresi karakter

![Delapan kru galaksi saat bersiap, fokus, kehabisan waktu, menjawab, dan menang](docs/pratinjau/ekspresi.gif)

Buka **Profil → Ubah profil → Avatar** dan pilih salah satu **Kru galaksi**. Ketuk [tombol senyum kuning di samping karakter](docs/pratinjau/coba-ekspresi.png) beberapa kali untuk mencoba sepuluh reaksi kuis dan chat. Setelah sebentar, karakter kembali santai. Mencoba ekspresi tidak mengubah profil.

- Saat soal muncul, karakter memasang wajah fokus. Jika belum menjawab ketika tersisa lima detik, matanya membesar. Saat waktu habis, matanya berubah menjadi tanda silang.
- Di kuis biasa dan turnamen, karakter bereaksi setelah jawaban tercatat. Karakter melompat ketika benar dan menggeleng ketika salah. Tiga jawaban benar beruntun membuat matanya berbinar.
- Di podium turnamen, juara pertama memakai mahkota. Juara kedua dan ketiga ikut tersenyum.
- Buka latihan solo dari beranda untuk bermain bersama karakter pilihanmu. Jika **Kurangi animasi** aktif, ekspresi karakter tetap berubah tanpa gerakan.

| Jawaban benar | Jawaban salah | Juara turnamen |
| --- | --- | --- |
| ![Mika tersenyum dan mendapat dua poin](docs/pratinjau/kuis-benar.png) | ![Mika menggeleng saat jawaban belum tepat](docs/pratinjau/kuis-salah.png) | ![Mika memakai mahkota di podium Piala Komet](docs/pratinjau/podium-turnamen.png) |

GIF ini memperlihatkan delapan karakter berdampingan untuk membandingkan gerakannya. Tiga tangkapan layar di atas menampilkan antarmuka permainan dengan data simulasi.

### Studio profil

Buka **Profil → Ubah profil → Avatar** untuk mencoba Mika, Raka, Piko, Mochi, Kiko, Lumi, Zumi, dan Boba. Pilih **Emoji klasik** untuk menggunakan koleksi lama.

| Kru galaksi | Pilihan bingkai | Setelah menyimpan |
| --- | --- | --- |
| ![Delapan karakter dan empat gaya cepat](docs/pratinjau/studio.png) | ![Mika dengan pilihan bingkai](docs/pratinjau/bingkai.png) | ![Nara memakai Piko dengan gaya Laguna](docs/pratinjau/profil-piko.png) |

[Studio desktop](docs/pratinjau/studio-desktop.png) · [Palet warna](docs/pratinjau/warna.png) · [Profil desktop](docs/pratinjau/profil-desktop.png)

- **Gaya cepat** memasangkan warna dan bingkai. Tombol dadu mengacak karakter, warna, dan bingkai. Nama, moto, dan julukan tetap sama.
- **Simpan profil** menerapkan pratinjau. Sebelum menyimpan, tekan panah melingkar untuk mengembalikan seluruh profil awal.
- Setiap karakter memakai satu emoji sebagai pengenal di `avatar_emoji`. Aplikasi menggambarnya secara lokal. Klien lama dapat menampilkan emoji tersebut. Warna, bingkai, julukan, dan moto tetap memakai kolom yang sudah ada.

### Masuk ke ruang

Ketuk kode **ORBIT7** di atas chat untuk menyalinnya. Pilih avatar teman untuk melihat profilnya, atau tekan lama pesannya untuk memberi reaksi. Tombol **Kuis** membuka [pilihan kategori dan tingkat kesulitan](docs/pratinjau/ajukan-kuis.png) untuk diajukan ke host.

| Beranda | Jelajah ruang | Chat |
| --- | --- | --- |
| ![Beranda Nara dengan kode ruang dan statistik](docs/pratinjau/beranda.png) | ![Pencarian dan filter tipe ruang](docs/pratinjau/jelajah.png) | ![Empat pemain mengobrol di Orbit Sore](docs/pratinjau/chat.png) |
| [Beranda desktop](docs/pratinjau/beranda-desktop.png) | [Jelajah desktop](docs/pratinjau/jelajah-desktop.png) | [Chat desktop](docs/pratinjau/chat-desktop.png) |

### Siapa yang sedang mengetik?

![Arka, Citra, dan Bima mengetik lalu membalas pesan Nara](docs/pratinjau/chat-realtime.gif)

Buka chat di ruang biasa, lobi, atau arena turnamen. Di atas kolom pesan, kamu bisa melihat hingga tiga avatar pemain yang sedang mengetik. Saat seorang pemain mengirim pesan, avatarnya menghilang dari indikator dan muncul di samping pesannya. Jika kamu sedang membaca pesan lama, posisi bacamu tetap terjaga.

| Ruang biasa | Lobi turnamen |
| --- | --- |
| ![Tiga avatar sedang mengetik di Orbit Sore](docs/pratinjau/chat-mengetik-bersama.png) | ![Arka dan Bima sedang mengetik di lobi Piala Komet](docs/pratinjau/lobi-mengetik-bersama.png) |

**Privasi dan koneksi**

Kedua pemain perlu memakai versi baru dan terhubung ke kanal ruang. Selama kamu mengetik, Supabase Broadcast membawa ID kehadiran di ruang dan status mengetik. Isi draf tetap di perangkatmu. Aplikasi memakai daftar pemain dan profil yang sudah dimuat untuk menampilkan nama dan avatar. Sinyal ini hanya dipakai untuk tampilan dan tidak disimpan ke tabel.

Indikator berhenti saat pesan dikirim, draf dikosongkan, kolom kehilangan fokus, atau setelah 1,4 detik tanpa ketikan. Bila sinyal berhenti tidak sampai, indikator hilang tiga detik setelah sinyal terakhir. Dengan **Kurangi animasi**, avatar dan keterangan tetap terlihat tanpa gerakan.

GIF memakai komponen chat Flutter dengan percakapan contoh. Tangkapan layar diambil di Chromium dengan simulasi Supabase lokal.

### Karakter di chat

![Delapan karakter mengetik, menerbangkan pesawat kertas, tertawa, dan menerima reaksi](docs/pratinjau/ekspresi-chat.gif)

Pilih **Kru galaksi** di Studio Profil, lalu buka chat di ruang biasa atau [lobi turnamen](docs/pratinjau/chat-lobi.png). Animasi juga tersedia di arena turnamen saat kolom pesan terbuka. Ketuk wajah kuning di Studio Profil untuk mencoba ekspresinya.

- Saat kamu mengetik, karakter memainkan papan ketik mini. Setelah kamu berhenti sebentar, karakter kembali santai. Pemain lain di ruang yang sama melihat [indikator mengetik](#siapa-yang-sedang-mengetik).
- Setelah pesan berhasil tersimpan, karakter menerbangkan pesawat kertas. Kirim “wkwkwk”, “haha” atau 😂 untuk membuatnya tertawa. Kamu juga bisa melihat [ekspresi pengirim](docs/pratinjau/chat-teman.png) di sebelah pesan baru.
- Saat pemain lain memberi reaksi pada pesanmu, ikon reaksi muncul sebentar di sebelah pesan dan karakter. Karakter tertawa untuk 😂 dan menampilkan mata hati untuk reaksi lain. Reaksi sendiri dan penghapusan reaksi tidak memicu animasi.
- Saat **Kurangi animasi** aktif, karakter tetap berganti ekspresi tanpa bergerak.

| Mengetik | Terkirim | Tertawa | Menerima hati |
| --- | --- | --- | --- |
| ![Mika mengetik](docs/pratinjau/chat-mengetik.png) | ![Mika mengirim pesan](docs/pratinjau/chat-terkirim.png) | ![Mika tertawa](docs/pratinjau/chat-tertawa.png) | ![Hati di pesan dan avatar](docs/pratinjau/chat-hati.png) |

**Cara kerja reaksi langsung** — Kedua pemain perlu membuka ruang yang sama dengan versi baru. Setelah penambahan reaksi terkonfirmasi, aplikasi mengirim ID pesan dan ID reaksi melalui Supabase Broadcast di kanal ruang. Penerima memeriksa reaksi di `message_reactions` untuk pesannya sendiri dalam 200 pesan yang dimuat. Efek langsung dapat terlewat jika koneksi terputus. Tekan lama pesan untuk memeriksa [jumlah reaksi yang tersimpan](docs/pratinjau/chat-panel-reaksi.png).

GIF dirender dari komponen karakter Flutter. Tangkapan layar menggunakan simulasi lokal untuk pesan, reaksi, dan kanal Supabase.

### Ekspresi antarpemain

Pilih karakter **Kru galaksi** di profil, lalu buka tab **Soal** di kuis biasa atau turnamen. Saat Arka menjawab, kamu melihat [gembok di samping avatarnya](docs/pratinjau/kuis-terkunci.png). Begitu jawabanmu tersimpan, kamu bisa melihat siapa yang benar, salah, atau masih berpikir. Geser deretan avatar untuk melihat pemain lain. Penonton melihat hasil saat ronde ditutup.

![Arka menjawab benar, Citra menjawab salah, dan Bima kehabisan waktu](docs/pratinjau/kuis-realtime.gif)

| Hasil kuis | Klasemen ronde | Juara turnamen |
| --- | --- | --- |
| ![Ekspresi Arka, Citra, dan Bima di layar Nara](docs/pratinjau/kuis-reaksi.png) | ![Avatar dan status jawaban di samping skor](docs/pratinjau/reaksi-klasemen.png) | ![Nara melihat karakter Arka mengenakan mahkota](docs/pratinjau/reaksi-juara.png) |

- **Waktu habis** muncul setelah host menutup ronde karena batas waktu tercapai dan aplikasi selesai memuat jawaban terakhir. Jika data masih dimuat, avatar menampilkan **Menunggu**.
- **Kurangi animasi** mempertahankan ekspresi tanpa gerakan. Emoji klasik tetap memakai gambar aslinya dengan ikon dan label status kuis.
- Aplikasi mengikuti perubahan `quiz_answers` dan `quiz_sessions` melalui Supabase Realtime. Penyembunyian hasil sebelum kamu menjawab berlaku di antarmuka. Event `tournament_podium` di `room_events` menyertakan ID pemain dan avatar yang tersedia bersama skor. Tidak perlu migrasi tabel.

GIF ini memakai panel kuis Flutter dengan skenario contoh. Tangkapan layar berasal dari Chromium dengan simulasi Supabase lokal dan pemain fiktif.

### Kuis biasa dan turnamen

Di **Orbit Sore**, pilih tab **Soal** untuk menjawab atau **Chat** untuk membaca percakapan. Di desktop, klik pilihan atau tekan **A**, **B**, **C**, atau **D** selama waktu masih tersisa. Pilihan yang disembunyikan oleh bantuan 50:50 juga terkunci di papan ketik.

Di **Piala Komet**, empat dari enam pemain sudah siap di ruang tunggu. Saat turnamen berlangsung, bilah progres menghitung tiga ronde yang sudah selesai dan kartu soal menampilkan ronde keempat.

| Kuis biasa | Ruang tunggu turnamen | Turnamen berlangsung |
| --- | --- | --- |
| ![Soal Danau Toba dengan timer dan tiga bantuan](docs/pratinjau/kuis-biasa.png) | ![Status kesiapan enam peserta dan tombol Saya siap](docs/pratinjau/ruang-tunggu.png) | ![Pertanyaan keempat dari delapan ronde Piala Komet](docs/pratinjau/turnamen.png) |
| [Kuis biasa desktop](docs/pratinjau/kuis-biasa-desktop.png) | [Ruang tunggu desktop](docs/pratinjau/ruang-tunggu-desktop.png) | [Turnamen desktop](docs/pratinjau/turnamen-desktop.png) |

### Papan peringkat

Podium menampilkan tiga pemain teratas. Nara berada di posisi ketiga secara global. Tab **Per level** langsung menampilkan level Nara, **Quiz Master**, dan selisih poin untuk merebut posisi pertama. Pemain bisa membandingkan skor, akurasi, jumlah permainan, dan efisiensi.

| Global | Per level | Profil pemain |
| --- | --- | --- |
| ![Podium global dan filter peringkat](docs/pratinjau/peringkat.png) | ![Posisi Nara di level Quiz Master](docs/pratinjau/peringkat-level.png) | ![Profil Nara dengan progres jawaban benar dan skor](docs/pratinjau/profil.png) |

[Lihat papan peringkat desktop](docs/pratinjau/peringkat-desktop.png)

### Arena desktop

Pada layar 1440 × 900 piksel, daftar peserta, chat, dan soal tampil berdampingan.

![Skor enam peserta, chat, dan soal dalam satu arena](docs/pratinjau/turnamen-desktop.png)
