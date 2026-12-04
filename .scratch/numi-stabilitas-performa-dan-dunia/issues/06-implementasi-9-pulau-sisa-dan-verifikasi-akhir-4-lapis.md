# Implementasi 9 Latar Pulau Sisa, Polesan Intro Pulau, dan Verifikasi Akhir 4 Lapis (Termasuk Uji Visual Chrome)

Type: task
Status: resolved
Blocked by: 03, 05

## Answer

Seluruh 9 latar Pulau sisa (`T02`–`T06`, `T08`–`T11`) dan polesan ringan `PanggungIntroPulau` (pil header kontras adaptif, kartu dialog `alpha 0.94`, transisi `fade + slide-up`) telah diimplementasikan dan diverifikasi pada 4 Desember 2026:
- `flutter analyze --no-pub`: 0 issue.
- `flutter test --no-pub`: 194/194 tes lulus (37 berkas uji termasuk 6 tes performa 60 fps dan 5 tes E2E & smoke 12 Pulau Portrait/Landscape).
- Build Web & APK Release terverifikasi beserta tangkapan layar nyata seluruh layar utama.

## Question

Mengikuti umpan balik yang disetujui pada [Prototipe Visual Latar Kaya Multi-Lapis Ter-Cache pada 3 Pulau Percontohan (T01, T07, T12) & Bioma Peta](05-prototipe-latar-kaya-pulau-percontohan-dan-peta.md) dan menggunakan pengaman regresi dari [Suite Tes Widget E2E Alur Utama & Audit Keamanan 12 Pulau (Portrait & Landscape)](03-suite-tes-e2e-dan-audit-alur-menyeluruh.md), bagaimana menuntaskan pemerkayaan 9 latar `Pulau` sisanya (`T02`, `T03`, `T04`, `T05`, `T06`, `T08`, `T09`, `T10`, `T11`) dan polesan ringan `Intro Pulau`, lalu memverifikasi seluruh aplikasi melewati ke-4 gerbang keamanan dan performa hingga tuntas?

Lingkup pekerjaan & gerbang kelulusan:
1. Implementasikan latar kaya statis ter-cache + elemen ambient tipis untuk seluruh 9 `Pulau` sisanya (`T02`–`T06`, `T08`–`T11`) beserta polesan ringan `Intro Pulau`.
2. Jalankan Gerbang 1: `flutter analyze` nol issue + seluruh suite 178+ unit/widget tes eksisting lulus 100%.
3. Jalankan Gerbang 2: suite tes E2E alur utama + uji smoke render seluruh 12 `Pulau` (portrait & landscape) lulus 100%.
4. Jalankan Gerbang 3: verifikasi performa 60 fps (nol `MaskFilter.blur` di `Numi`, nol `computeMetrics()` per frame di peta, nol rebuild 12 pulau per frame, lapisan latar statis ter-cache).
5. Jalankan Gerbang 4: uji visual & simulasi klik nyata di Chrome (`NUMI_LOCAL_DEMO=true`) melewati alur `Samudra Angka → TopikSheet → Intro Pulau → Kenalan → Lesson → Hasil` serta tinjauan visual latar 12 `Pulau`.
