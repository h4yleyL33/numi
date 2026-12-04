# Eliminasi 5 Bottleneck Performa 60 FPS pada Peta Samudra Angka, Numi, dan LatarSamudraHidup

Type: task
Status: resolved

## Question

Bagaimana menyingkirkan ke-5 sumber frame drop yang teridentifikasi pada baseline agar animasi dan gulir peta `Samudra Angka`, karakter `Numi`, serta latar `LatarSamudraHidup` berjalan mulus 60 fps di laptop/Chrome Web dan Android API 26 RAM 2 GB, sekaligus menyiapkan *seam* pemisahan lapisan statis ter-cache vs lapisan animasi tipis untuk pemerkayaan 12 latar `Pulau`?

Lingkup pekerjaan:
1. Isolasi `AnimatedBuilder` `_ombakCtrl` pada `SkillMapScreen` (`app/lib/features/skill_map/skill_map_screen.dart`) agar 12 `PulauTopik` dan 3 penanda `Wilayah` tidak direbuild 60×/detik (pindahkan ke `child` statis atau pisahkan lapisan perahu & ombak).
2. Hentikan 11 `AnimationController` `_denyut` yang tidak perlu pada `PulauTopik` (`skill_map_screen.dart`): jalankan animasi denyut hanya pada `Pulau` yang sedang direkomendasikan atau baru menyala, sedangkan pulau lain/terkunci statis 0 repaint/detik.
3. Pisahkan dan cache lapisan statis pada `LatarLautPetaPainter` (`app/lib/features/skill_map/peta_kepulauan_25d.dart`)—terutama gradasi laut, batu karang, dan 11 jalur pelayaran Bézier yang sebelumnya memanggil `computeMetrics()` + `extractPath()` di setiap frame—ke dalam cache `ui.Picture` / lapisan `RepaintBoundary` statis, sehingga animasi 60 fps hanya melukis riak ringan, bintang berkedip, dan awan.
4. Ganti 4 pemanggilan `MaskFilter.blur` per frame di `NumiInteractive25DRig` (`app/lib/features/mascot/numi_interactive_25d_rig.dart`: bayangan kaki, pendar lentera, rona pipi, pendar `Pijar`) dengan radial gradient yang tampak setara namun jauh lebih ringan di CanvasKit Web & GPU mobile.
5. Pisahkan `LatarSamudraHidup` (`app/lib/core/widgets/latar_samudra_hidup.dart`) menjadi **2 lapisan terpisah**: (a) lapisan latar statis multi-kedalaman di dalam `RepaintBoundary` (0 repaint saat animasi berjalan) dan (b) lapisan gerak ambient ringan (`awan`, `Pijar`, riak ketuk) yang beranimasi di atasnya.
6. Pastikan seluruh 178 tes eksisting & `flutter analyze` tetap lulus 100%.


## Answer

Seluruh 5 bottleneck performa 60 fps pada peta `Samudra Angka`, karakter `Numi`, dan `LatarSamudraHidup` telah dieliminasi sekaligus menyiapkan *seam* lapisan statis ter-cache vs lapisan animasi tipis:

1. **Isolasi Rebuild Peta `Samudra Angka` (`app/lib/features/skill_map/skill_map_screen.dart`):**
   - `AnimatedBuilder` milik `_ombakCtrl` tidak lagi membungkus keseluruhan `Stack` peta. Lapisan laut statis (`LatarLautStatisPetaPainter`), 3 `_PenandaWilayahRingkas`, dan 12 `PulauTopik` kini duduk di luar `AnimatedBuilder` (0 rebuild/detik saat ombak berjalan).
   - Hanya lapisan ombak tipis (`LatarLautAnimasiPetaPainter`), 1 `PerahuLayar25D` (dengan `child` statis di dalam `RepaintBoundary`), dan 1 pulau perayaan aktif (bila `_perayaanAktif != null`) yang mendengar animasi.
2. **Penghentian 11 Ticker `_denyut` & Pemisahan Daratan Statis `PulauIsometrik25D` (`skill_map_screen.dart` & `peta_kepulauan_25d.dart`):**
   - `PulauTopik` kini hanya menjalankan `_denyut.repeat()` bila `widget.direkomendasikan` dan tidak terkunci (dan menyinkronkan ulang di `didUpdateWidget`); 11 pulau lain benar-benar diam (0 ticker aktif).
   - `PulauIsometrik25D` memisahkan cincin sorot tipis (`_PelukisSorotPulau`) dari daratan isometrik statis (`_PelukisPulauIsometrik` di dalam `RepaintBoundary` dengan `isComplex: true`, `shouldRepaint` hanya memeriksa `topikId` & `status`).
3. **Pemisahan Lapisan Statis vs Animasi Peta Laut (`app/lib/features/skill_map/peta_kepulauan_25d.dart`):**
   - `LatarLautStatisPetaPainter` melukis gradasi 3 `Wilayah`, kontur arus, gugusan batu karang, cincin perairan dangkal, dan 11 jalur pelayaran Bézier putus-putus (`computeMetrics()` + `extractPath()` hanya 1× saat geometri/status `terbuka` berubah, bukan 60×/detik).
   - `LatarLautAnimasiPetaPainter` hanya melukis riak pendek, bintang berkedip `Lautan Bintang`, dan 9 awan melayang memakai koordinat ter-cache (nol `Random()` per frame, nol `computeMetrics()`). `LatarLautPetaPainter` dipertahankan sebagai fasad kompatibilitas.
4. **Penghapusan 4× `MaskFilter.blur` di `NumiInteractive25DRig` (`app/lib/features/mascot/numi_interactive_25d_rig.dart`):**
   - Keempat Gaussian blur per frame (bayangan kaki, pendar lentera pinggang, rona pipi, dan pendar kunang-kunang `Pijar`) diganti dengan `ui.Gradient.radial` halus — tampilan tetap lembut dengan **0 `MaskFilter.blur`** di seluruh `app/lib/`.
5. **Pemisahan Lapisan Statis vs Ambient pada `LatarSamudraHidup` (`app/lib/core/widgets/latar_samudra_hidup.dart`):**
   - `PelukisLatarStatisPulau` (dalam `RepaintBoundary` tersendiri di luar `AnimatedBuilder`, `isComplex: true`) merender surya/rasi, bukit, pita air, daratan, pohon, bangunan, dan mercusuar statis (**0 repaint/detik** saat animasi berjalan) — sekaligus menjadi *seam* langsung untuk pemerkayaan 12 latar `Pulau`.
   - `PelukisLapisanAmbientPulau` (dalam `RepaintBoundary` terpisah) hanya melukis awan/bintang berkedip, gerak mikro khas pulau, `Pijar`, dan riak ketuk.
6. **Verifikasi Pengujian:**
   - `flutter analyze --no-pub`: **0 issues**; pencarian `MaskFilter.blur` di `app/lib/`: **0 temuan**.
   - Suite arsitektur performa baru (`app/test/widget/performa_60fps_arsitektur_test.dart`): **6/6 lulus**.
   - Seluruh suite uji aplikasi (`183` tes eksisting + `6` tes performa baru): **189/189 lulus**.
