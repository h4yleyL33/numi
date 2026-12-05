# Numi Stabilitas, Performa 60 FPS & Dunia Latar Kaya — Wayfinder Map

Labels: `wayfinder:map`

## Destination

Seluruh alur utama *Numi* bebas bug kritis (termasuk *stuck* "hitung kerikil"), berjalan mulus 60 fps di laptop/Chrome & Android API 26 RAM 2 GB, memiliki 12 latar `Pulau` (`LatarSamudraHidup`) dan peta `Samudra Angka` yang kaya detail (rumah/bangunan khas, pohon/semak/perairan, fauna/serangga kecil, dan variasi waktu hari — tidak monoton) dengan keterbacaan soal terjaga, serta lulus 4 lapis pengujian menyeluruh (`flutter analyze`, tes unit/widget E2E + 12 `Pulau`, audit performa 60 fps, dan uji visual + klik langsung di Chrome).

## Notes

- **Domain & Kosakata:** Selalu baca [GLOSSARY.md](../../GLOSSARY.md) dan gunakan istilah kanonik (`Samudra Angka`, `Wilayah`, `Pulau`, `Intro Pulau`, `Numi`, `Pijar`, `Mercusuar`, `Penjelasan Interaktif`, `Lemari Petualang`, `Set Pakaian`, `Aksesoris Pulau`).
- **Pengecualian Eksekusi (Disetujui Pengguna):** Peta ini secara eksplisit membawa eksekusi bertahap ke dalam tiket `task` agar aplikasi segera aman dan lancar diuji. Gelombang 1 memprioritaskan perbaikan bug kritis *stuck* "hitung kerikil", eliminasi 5 bottleneck 60 fps, dan suite tes E2E menyeluruh; Gelombang 2 merancang, memprototipekan, dan membangun 12 latar `Pulau` kaya detail, bioma 3 `Wilayah` peta `Samudra Angka`, polesan ringan `Intro Pulau`, serta verifikasi akhir 4 lapis.
- **Arah Visual & Render Terkunci:**
  - Pertahankan karakter `Numi` gaya Bell-Chibi bersih (tanpa shader/goresan *Crayon Picture Book* yang telah dibatalkan).
  - Gunakan **Opsi A — ilustrasi vektor multi-lapis yang di-cache statis (`RepaintBoundary` / `ui.Picture`) + lapisan animasi ambient tipis** pada `LatarSamudraHidup` dan `LatarLautPetaPainter` (0 KB tambahan APK, tajam di portrait & landscape, ringan di RAM 2 GB & Web CanvasKit).
  - Tiap `Pulau` (`T01`–`T12`) memadukan **rumah/bangunan khas, pepohonan/semak/perairan, fauna/serangga kecil, dan waktu hari berbeda** (pagi → siang → sore → senja → malam berbintang).
  - Bingkai elemen detail utama di tepi kiri–kanan, cakrawala bawah, dan langit atas lalu tipiskan scrim tengah (sementara kartu soal tetap solid kontras WCAG AA) agar latar tetap hidup dan jelas saat bermain.
- **Batas Keras (Hard Constraints):**
  1. 100% **offline-first** saat bermain.
  2. Mulus di **Android API 26+ RAM 2 GB** (`NFR-004`) dan **Chrome/Web**.
  3. Non-blocking: tombol `Lewati` di `Intro Pulau` dan `Lanjut` di `Kenalan`/pembahasan salah selalu aktif sejak detik ke-0; jawaban salah nol efek negatif.
  4. Nol perubahan merusak pada `DataBelajar` `versi: 5`, `sidikDataBelajar`, dan `firebase/firestore.rules`.
- **Skills yang perlu dikonsultasikan di tiap sesi:** `grilling`, `domain-modeling`, `codebase-design` (seam render & cache), `diagnosing-bugs` (audit alur & performa), `prototype` (prototipe 3 `Pulau` percontohan), `tdd` (tes E2E & regresi).
- **Catatan Lingkungan Windows:** `flutter` terletak di `E:\D\khalee\flutter\bin` dan `git` di `E:\D\khalee\Git\cmd`; tambahkan ke `$env:PATH` sebelum menjalankan perintah CLI.

## Decisions so far

- [Perbaikan Bug Stuck Hitung Kerikil (TopikSheet → Intro Pulau & Kenalan) dan Audit 5 Pola Interaktif](issues/01-perbaikan-stuck-hitung-kerikil-dan-audit-interaksi.md): Crash `WidgetRef` disposed dari `TopikSheet` ke `Intro Pulau` diperbaiki via `ProviderContainer` + `NavigatorState` sinkron, `hitungUrut` di `Kenalan` mendukung ketuk kerikil 1-per-1 (`0→3`) dengan sorotan non-blocking ke `Lanjut`, seluruh 5 pola interaktif dapat diulang tanpa ketukan mati, dan seluruh 183/183 tes lulus.
- [Eliminasi 5 Bottleneck Performa 60 FPS pada Peta Samudra Angka, Numi, dan LatarSamudraHidup](issues/02-eliminasi-bottleneck-60fps-peta-numi-dan-latar.md): Rebuild 60 fps pada 12 `PulauTopik` diputus, 11 ticker `_denyut` idle dimatikan, `LatarLautStatisPetaPainter` + `PulauIsometrik25D` + `PelukisLatarStatisPulau` dipisah ke `RepaintBoundary` statis (nol `computeMetrics()` per frame), 4× `MaskFilter.blur` di `Numi` diganti radial gradient, dan seluruh 189/189 tes lulus.
- [Suite Tes Widget E2E Alur Utama & Audit Keamanan 12 Pulau (Portrait & Landscape)](issues/03-suite-tes-e2e-dan-audit-alur-menyeluruh.md): Audit navigasi/ref/animasi menambal timer bocor `HomeShell` dan guard `disableAnimations` `_KartuStreak`, menambah suite E2E lengkap + smoke 12 `Pulau` (`Intro Pulau` & `Kenalan` di portrait `390×844` & landscape `1280×720`), dan seluruh 194/194 tes lulus.
- [Rancangan Komposisi, Arsitektur Cache & Katalog Visual 12 Latar Pulau, Bioma Peta Samudra Angka, dan Polesan Intro Pulau](issues/04-rancangan-komposisi-12-latar-pulau-dan-bioma-peta.md): Kunci katalog 12 `Pulau` (rumah/bangunan, pohon/semak/perairan, fauna/gerak ringan, waktu fajar→malam), scrim tengah tipis (~24–34%) berbingkai tepi/bawah/langit, bioma 3 `Wilayah` di peta, polesan ringan `Intro Pulau`, serta struktur 5 modul di `app/lib/core/widgets/latar/`.
- [Prototipe Visual Latar Kaya Multi-Lapis Ter-Cache pada 3 Pulau Percontohan (T01, T07, T12) & Bioma Peta](issues/05-prototipe-latar-kaya-pulau-percontohan-dan-peta.md): Bangun *seam* 5 modul `app/lib/core/widgets/latar/`, prototipe `T01`/`T07`/`T12` + bioma 3 `Wilayah` peta, tinjau langsung di Chrome (Portrait & Landscape), tutup temuan kontras layar malam lewat `PermukaanKontras` + `TombolNumi` nonaktif solid, lalu bersihkan berkas prototipe *throwaway*.
- [Implementasi 9 Latar Pulau Sisa, Polesan Intro Pulau, dan Verifikasi Akhir 4 Lapis (Termasuk Uji Visual Chrome)](issues/06-implementasi-9-pulau-sisa-dan-verifikasi-akhir-4-lapis.md): Tuntaskan 9 latar `Pulau` sisa (`T02`–`T06`, `T08`–`T11`), polesan `PanggungIntroPulau`, kontras lintas 7 `JenisSoal`/fallback/hasil, dan verifikasi akhir 4 lapis (`flutter analyze` 0 issue, 197/197 tes lulus, build Web release & APK release).

## Not yet specified

- Kalibrasi performa nyata (FPS, jejak memori, cold-start) pada perangkat fisik Android API 26 RAM 2 GB setelah lulus verifikasi Web/Chrome.
- Pembersihan berkas/widget latar usang (mis. berkas latar lama yang tidak lagi direferensikan) bila terkonfirmasi aman saat audit menyeluruh.

## Out of scope

- Gaya *Crayon Picture Book* / fragment shader krayon per-piksel yang telah dibatalkan.
- Aset 12 latar gambar WebP pra-render (Opsi B — tidak dipilih karena Opsi A lebih ringan ukuran APK dan adaptif portrait/landscape).
- Perubahan materi kurikulum, bank soal numerasi, skema `DataBelajar` `versi: 5`, `sidikDataBelajar`, maupun `firebase/firestore.rules`.
- Fitur baru di luar stabilitas, performa 60 fps, dan kekayaan latar (toko berbayar, multiplayer, atau perekaman aset audio suara Ogg baru).
