# Perbaikan Bug Stuck Hitung Kerikil (TopikSheet → Intro Pulau & Kenalan) dan Audit 5 Pola Interaktif

Type: task
Status: resolved

## Question

Bagaimana memastikan alur masuk ke `Pulau Kerikil` (`T01`) maupun seluruh `Pulau` lain tidak lagi membeku di layar *"hitung kerikil"*—baik saat dibuka dari kartu `TopikSheet` menuju `Intro Pulau` maupun saat anak mengetuk kerikil satu per satu di tahap `Kenalan`—serta memastikan ke-5 pola manipulatif di `PanggungPenjelasanInteraktif` selalu memberi umpan balik visual yang jelas tanpa pernah terasa buntu?

Lingkup pekerjaan:
1. Perbaiki crash `WidgetRef` yang sudah disposed saat `TopikSheet.buka()` memanggil `Navigator.of(context).pop()` sebelum `bukaSesiDenganIntro()` (`app/lib/features/skill_map/topik_sheet.dart` & `app/lib/features/adventure/panggung_intro_pulau.dart`), termasuk memastikan guard `_sudahSelesai` tidak pernah mengunci layar jika terjadi galat transisi.
2. Perbaiki `PolaMejaBenda` mode `hitungUrut` (`app/lib/features/interactive/pola_meja_benda.dart` & `app/lib/features/interactive/panggung_penjelasan_interaktif.dart`) agar anak dapat mengetuk benda satu per satu (`1 → 2 → 3`) dengan sorotan progresif yang jelas, lalu memberi petunjuk visual halus menuju tombol `Lanjut` setelah selesai (dengan `Lanjut` tetap aktif sejak detik ke-0 agar non-blocking).
3. Audit 4 pola manipulatif lainnya (`PolaPapanNilaiTempat`, `PolaJalurLompat`, `PolaPapanKelompok`, `PolaPapanPecahan`) untuk memastikan tidak ada aksi ketuk berulang yang tanpa umpan balik visual.
4. Tambahkan tes widget regresi yang membuktikan alur `PulauTopik → TopikSheet → MAIN · Kenalan → PanggungIntroPulau → Mulai! → LessonScreen (Kenalan T01 ketuk kerikil 1-2-3 → Lanjut)` berjalan mulus tanpa error.


## Answer

Kedua akar masalah *stuck* "hitung kerikil" dan umpan balik buntu pada 5 pola `Penjelasan Interaktif` telah diperbaiki dan diverifikasi penuh (TDD red → green):

1. **Perbaikan Crash `WidgetRef` Disposed (`TopikSheet` → `Intro Pulau`):**
   - `bukaSesiDenganIntro()` (`app/lib/features/adventure/panggung_intro_pulau.dart`) kini menangkap `ProviderContainer` (`ProviderScope.containerOf(context, listen: false)`) dan `NavigatorState` secara sinkron sebelum transisi, sehingga callback `onSelesai` (baik lewat **`Mulai!`** maupun **`Lewati`**) tidak pernah menyentuh `WidgetRef` milik `TopikSheet` yang telah di-dispose.
   - `TopikSheet.buka()` & `putarUlangCerita()` (`app/lib/features/skill_map/topik_sheet.dart`) menangkap `container` dan `nav` sebelum memanggil `nav.pop()`.
   - Guard `_sudahSelesai` di `PanggungIntroPulau._selesai()` dibungkus `try/catch` yang memulihkan `_sudahSelesai = false` bila terjadi exception agar layar tidak pernah terkunci permanen.
2. **Hitung Kerikil 1-per-1 & Umpan Balik Jelas di 5 Pola `Penjelasan Interaktif`:**
   - `PanggungPenjelasanInteraktif` (`app/lib/features/interactive/panggung_penjelasan_interaktif.dart`) kini menghitung `_maksTahap` per `SpecManipulatif` & `ModePenjelasanInteraktif`:
     - `ModeMejaBenda.hitungUrut` pada `Kenalan`: mendukung ketuk benda 1-per-1 (`0 → 1 → 2 → 3` untuk `T01` kerikil; benda individual `+1`, tombol aksi loncat `+3` untuk `jumlahA > 5` seperti `T04` 9 ikan), lalu mengulang ke `0` bila diketuk lagi setelah tuntas.
     - `ModePapanPecahan.samakanLaluGabung`: berjalan 2 tahap (`0 → 1 → 2 → 0`).
     - Seluruh mode 1-langkah di ke-5 pola (`PolaMejaBenda`, `PolaPapanNilaiTempat`, `PolaJalurLompat`, `PolaPapanKelompok`, `PolaPapanPecahan`): berganti `0 → 1 → 0` sehingga setiap ketukan selalu memunculkan perbandingan sebelum/sesudah (nol ketukan mati).
   - `PolaMejaBenda` (`app/lib/features/interactive/pola_meja_benda.dart`) menampilkan lencana progres (`0 / 3` → `3 / 3`) dan membuat setiap kerikil dapat diketuk langsung dengan animasi pop skala & nomor urut bertahap.
   - `LessonScreen._Kenalan` (`app/lib/features/lesson/lesson_screen.dart`) menerima callback `onStatusTuntas` dan menyorot lembut tombol `Lanjut` / `Ayo latihan!` setelah mini-eksperimen tuntas (tetap aktif sejak detik ke-0, 100% non-blocking).
3. **Verifikasi Pengujian:**
   - `flutter analyze --no-pub`: **0 issues**.
   - Suite regresi baru (`app/test/widget/stuck_hitung_kerikil_regresi_test.dart`): **5/5 lulus** (semua 4 tes awal terbukti gagal *red* terlebih dulu sebelum perbaikan, termasuk reproduksi tepat `StateError: Using "ref" when a widget is about to or has been unmounted`).
   - Seluruh suite pengujian (`178` tes eksisting + `5` tes regresi baru): **183/183 lulus**.
