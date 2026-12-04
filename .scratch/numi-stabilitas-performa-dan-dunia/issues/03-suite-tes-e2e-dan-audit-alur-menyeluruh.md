# Suite Tes Widget E2E Alur Utama & Audit Keamanan 12 Pulau (Portrait & Landscape)

Type: task
Status: resolved
Blocked by: 01, 02

## Question

Setelah perbaikan pada [Perbaikan Bug Stuck Hitung Kerikil (TopikSheet → Intro Pulau & Kenalan) dan Audit 5 Pola Interaktif](01-perbaikan-stuck-hitung-kerikil-dan-audit-interaksi.md) dan optimasi pada [Eliminasi 5 Bottleneck Performa 60 FPS pada Peta Samudra Angka, Numi, dan LatarSamudraHidup](02-eliminasi-bottleneck-60fps-peta-numi-dan-latar.md) selesai, bagaimana memastikan seluruh alur aplikasi dan ke-12 `Pulau` benar-benar aman dari bug navigasi, `ref`-after-dispose, kebocoran ticker animasi, maupun layout overflow di ukuran portrait dan landscape sebelum kita merombak detail visual 12 latar belakang?

Lingkup pekerjaan:
1. Audit seluruh pemanggilan `Navigator`, `WidgetRef`, `showModalBottomSheet`, `AnimationController`, dan `unawaited(...)` di seluruh fitur utama (`onboarding`, `diagnostic`, `skill_map`, `adventure`, `lesson`, `mastery`, `wardrobe`, `progress`) untuk mendeteksi bug tersembunyi sejenis `TopikSheet`.
2. Tambahkan suite tes widget *end-to-end* yang menelusuri alur nyata dari awal hingga akhir: `Onboarding → Samudra Angka → ketuk PulauTopik → TopikSheet → Intro Pulau (Lewati & Mulai!) → Kenalan interaktif → Lesson → Hasil → Mastery → Lemari Petualang → Progres`.
3. Tambahkan smoke test render otomatis untuk seluruh **12 `Pulau` (`T01`–`T12`)** pada mode `Intro Pulau`, `Kenalan`, dan `Lesson` di viewport portrait (`390×844`) dan landscape (`1280×720`) guna menjamin nol `FlutterError` dan nol *RenderFlex overflow*.
4. Pastikan `flutter analyze` nol masalah dan seluruh tes lama maupun baru lulus 100%.


## Answer

Audit keamanan alur menyeluruh dan suite pengujian E2E + smoke 12 `Pulau` (portrait & landscape) telah selesai dilaksanakan dan seluruh pengujian lulus 100%:

1. **Temuan & Perbaikan Audit Kode (`Navigator`, `WidgetRef`, `Timer`, `AnimationController`):**
   - Seluruh pemanggilan `showModalBottomSheet`, `showDialog`, `Navigator.of(context).pop()`, `AnimationController`, dan `addPostFrameCallback` di seluruh fitur telah diaudit; tidak ada lagi pola `ref`-after-dispose tersisa setelah perbaikan `TopikSheet`.
   - **Perbaikan 1 — Timer Bocor di `HomeShell` (`app/lib/features/home/home_shell.dart`):** mengganti `await Future<void>.delayed(700ms)` di `_cekPesan()` menjadi `Timer? _tundaCek` yang dibatalkan bersih di `dispose()`, sehingga perpindahan profil cepat atau teardown < 700 ms tidak pernah menyisakan timer menggantung.
   - **Perbaikan 2 — Guard Animasi di `_KartuStreak` (`app/lib/features/progress/progress_screen.dart`):** mengganti `..repeat(reverse: true)` tanpa syarat menjadi `_selaraskanApi()` di `didChangeDependencies()` & `didUpdateWidget()` yang menghormati `MediaQuery.disableAnimationsOf(context)` dan berhenti saat `widget.terancam == true`.
2. **Suite Tes E2E & Smoke 12 `Pulau` Baru (`app/test/widget/e2e_alur_dan_12_pulau_test.dart`):**
   - **E2E Alur Utama:** `Samudra Angka → ketuk Pulau Kerikil (PulauTopik) → TopikSheet → MAIN · Kenalan → Intro Pulau (2 ketukan + Mulai!) → Kenalan 3 langkah (termasuk hitung kerikil 0/3→3/3) → PemutarSoal → kembali ke Samudra Angka → Lemari Petualang → Progres`.
   - **E2E Jalur `Mastery` (`Mercusuar`):** `Samudra Angka → TopikSheet → NYALAKAN MERCUSUAR → MasteryScreen`.
   - **Smoke 12 `Pulau` (`T01`–`T12`) `Intro Pulau`:** seluruh 12 pulau × 2 ketukan × 2 viewport (`390×844` portrait & `1280×720` landscape) = **24 skenario** tanpa error/overflow.
   - **Smoke 12 `Pulau` (`T01`–`T12`) `LessonScreen Kenalan`:** seluruh 12 pulau × 3 langkah interaktif × 2 viewport (`390×844` portrait & `1280×720` landscape) = **24 skenario** tanpa error/overflow.
   - **Uji Anti-Bocor & Aksesibilitas:** verifikasi `HomeShell` dispose cepat (< 700 ms) nol pending timer & `ProgressScreen` pada `disableAnimations: true`.
3. **Verifikasi Pengujian:**
   - `flutter analyze --no-pub`: **0 issues**.
   - `app/test/widget/e2e_alur_dan_12_pulau_test.dart`: **5/5 lulus**.
   - Seluruh suite uji aplikasi: **194/194 lulus** (`189` tes lama + `5` tes E2E & smoke baru).
