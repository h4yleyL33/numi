# Progress Implementasi Terkini & Daftar Skill yang Digunakan

> Diperbarui: **5 Desember 2026** · Branch aktif: `codex/init-development` · Repo: `h4yleyL33/numi`

Dokumen ini merangkum **status progres nyata** aplikasi **Numi** (*Numi Adventure Experience*, stabilisasi, dan optimasi 60 fps) beserta **skill & plugin agent** yang digunakan sepanjang pengembangan di workspace ini.

---

## 1. Skill & Plugin yang Digunakan

Pengembangan dan dokumentasi proyek ini dibantu oleh sistem agent **Antigravity** dengan kombinasi skill/plugin berikut:

### A. Skill Rekayasa & Perencanaan (`mattpocock-skills`)
Digunakan aktif dan terdokumentasi di [`AGENTS.md`](../../AGENTS.md), [`GLOSSARY.md`](../../GLOSSARY.md), [`docs/agents/`](../agents/issue-tracker.md), serta direktori tiket [`.scratch/`](../../.scratch/):

| Skill | Peran Nyata dalam Proyek Numi |
| :--- | :--- |
| **`wayfinder`** (`/wayfinder`) | Memecah pekerjaan besar menjadi peta keputusan & eksekusi bertahap di `.scratch/numi-adventure-experience/` (13 tiket) dan `.scratch/numi-stabilitas-performa-dan-dunia/` (6 tiket), lengkap dengan `Decisions so far` & daftar *blocking*. |
| **`grilling`** (`/grill-me`) | Wawancara desain *breadth-first* bersama pemilik proyek sebelum mengeksekusi arsitektur rig `Numi`, pola `Penjelasan Interaktif`, audio, dan rancangan 12 latar `Pulau`. |
| **`domain-modeling`** | Mengunci kosakata kanonik di [`GLOSSARY.md`](../../GLOSSARY.md) (`Samudra Angka`, `Wilayah`, `Pulau`, `Intro Pulau`, `Numi`, `Pijar`, `Mercusuar`, `Penjelasan Interaktif`, `Lemari Petualang`, `Set Pakaian`, `Aksesoris Pulau`). |
| **`research`** | Riset runtime Flutter 3D vs Rive (`.scratch/numi-adventure-experience/research/01-*.md`, `12-*.md`) dan strategi audio offline (`02-*.md`). |
| **`prototype`** | Pembuatan spike prototipe 3D (`numi_3d_spike`) dan Rive (`numi_rive_spike`) sebelum memfinalisasi rig Bell-Chibi Dinamis 2.5D di aplikasi utama. |
| **`codebase-design`** | Merancang *deep modules* & *seams* agar layar fitur tetap bersih (`NumiMascotStage`, `LatarSamudraHidup`, `LayananAudioNumi`, `PanggungPenjelasanInteraktif`, `PanggungIntroPulau`). |
| **`diagnosing-bugs`** | Melacak akar penyebab bug *stuck* *"hitung kerikil"* (`TopikSheet` disposed `WidgetRef` + mode `hitungUrut` non-progresif) dan 5 sumber *frame drop*. |
| **`tdd`** | Siklus *red → green* untuk tes regresi bug, arsitektur 60 fps, serta suite E2E & smoke 12 `Pulau`. |

### B. Plugin Pengetahuan Kodebase, Desain, Cloud & Produktivitas
- **`graphify`** (tercatat di [`graphify-out/`](../../graphify-out/)): memetakan graf pengetahuan kodebase dan arsitektur lintas berkas.
- **`firebase`**: konfigurasi Firebase Auth, Google Sign-In, Cloud Firestore, Firestore Security Rules & Emulator (`firebase/`), serta Crashlytics.
- **`figma`**: perancangan antarmuka, aset vektor, dan presentasi 21 slide RPL (`docs/03-presentasi/`).
- **`gdocs` / `gdrive` / `gsheets`**: penyusunan dan pembaruan dokumen Proposal, Doktek, Deployment Diagram (`docs/05-deployment/`), dan Workbook QA (`docs/04-pengujian/`).
- **Plugin pendukung lain yang terpasang di lingkungan kerja:** `ui-ux-pro-max`, `canva`, `context7`, `humanizer`, `ponytail`, `caveman`, `anatomy`, `supabase`, `vercel-plugin`.

---

## 2. Progress Pengembangan Saat Ini

### A. Peta 1 — *Numi Adventure Experience* (**Selesai 13 / 13 Tiket**)
Lihat rincian keputusan di [`.scratch/numi-adventure-experience/map.md`](../../.scratch/numi-adventure-experience/map.md) dan [`SPEC.md`](../../.scratch/numi-adventure-experience/SPEC.md):
- **Karakter `Numi` & `Pijar` (`NumiMascotStage`):** Rig vektor **Bell-Chibi Dinamis** 2-Bone IK + *spring-damper* (`numi_interactive_25d_rig.dart`), mendukung 7 ekspresi, kedip, bicara (`sedangBicara`), ketuk-lompat gravitasi, tarik elastis, serta pergantian `Set Pakaian` & `Aksesoris Pulau`.
- **`Lemari Petualang` & Penyimpanan Lokal Aman-Sync:** `KatalogLemariPetualang` dengan unlock deterministik dari `DataBelajar` (1 `Aksesoris Pulau` per Lesson pertama + 1 `Set Pakaian` per `Mercusuar` menyala) dan store Sembast lokal `preferensi-petualangan` per `profilId` — **menjaga `DataBelajar` `versi: 5`, `sidikDataBelajar`, dan `firebase/firestore.rules` 100% utuh**.
- **Peta `Samudra Angka` 2.5D & Navigasi `MAIN`:** 3 `Wilayah` (*Teluk Pagi* `T01`–`T05`, *Selat Ramai* `T06`–`T09`, *Lautan Bintang* `T10`–`T12`), adaptif gulir vertikal (Portrait) dan horizontal (Landscape), tombol tunggal `MAIN` berbasis `LearningPathService.rekomendasi`, serta sekuens perayaan non-blocking `PerayaanPetaTertunda`.
- **`Intro Pulau` (12 `Pulau` × 2 Ketukan):** `PanggungIntroPulau` memutar sapaan `{nama}` maksimal 2 ketukan singkat (~10–15 detik), tombol `Lewati` aktif sejak detik ke-0, otomatis sekali per profil, dan dapat diputar ulang dari `TopikSheet`.
- **`Penjelasan Interaktif` 5 Pola & 48/48 Templat Soal:** `PanggungPenjelasanInteraktif` (`Meja Benda`, `Papan Nilai Tempat & Susun Kolom` berkulit Rupiah, `Jalur Lompat`, `Papan Kelompok & Bagi Rata`, `Papan Potong Pecahan`) terpasang di tahap `Kenalan` dan pembahasan salah (*In-Place Stage Swap*) dengan `Lanjut` selalu aktif.
- **Audio 3 Lapisan (`LayananAudioNumi`):** `bgmBus` (4 BGM Ogg Opus), `sfxBus` (12 SFX non-hukuman), guard TTS `id-ID` offline, mute cepat anak, serta 3 slider audio di Ruang Wali (`ProgresWaliScreen`).
- **Optimasi Aset:** Menghapus `app/assets/images/` (`−4,28 MB`) dan mengonversi 6 PNG besar `app/assets/krayon/` ke WebP.

### B. Peta 2 — *Stabilitas, Performa 60 FPS & Dunia Latar Kaya* (**Selesai 6 / 6 Tiket**)
Lihat peta aktif di [`.scratch/numi-stabilitas-performa-dan-dunia/map.md`](../../.scratch/numi-stabilitas-performa-dan-dunia/map.md):

| Tiket | Status | Ringkasan Hasil / Rencana |
| :--- | :--- | :--- |
| **[01 — Perbaikan Bug Stuck Hitung Kerikil & Audit 5 Pola](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/01-perbaikan-stuck-hitung-kerikil-dan-audit-interaksi.md)** | `resolved` | Crash `WidgetRef` disposed dari `TopikSheet` → `Intro Pulau` diperbaiki via `ProviderContainer` + `NavigatorState` sinkron; mode `hitungUrut` kini mendukung ketuk kerikil 1-per-1 (`0/3 → 3/3`); seluruh 5 pola bisa diulang tanpa ketukan mati; tombol `Lanjut` tersorot lembut setelah tuntas (tetap non-blocking). |
| **[02 — Eliminasi 5 Bottleneck Performa 60 FPS](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/02-eliminasi-bottleneck-60fps-peta-numi-dan-latar.md)** | `resolved` | Rebuild 60 fps pada 12 `PulauTopik` di `SkillMapScreen` diputus; 11 ticker `_denyut` idle dimatikan; `LatarLautStatisPetaPainter`, `PulauIsometrik25D`, dan `PelukisLatarStatisPulau` dipisah ke `RepaintBoundary` statis (0 `computeMetrics()` per frame); 4× `MaskFilter.blur` di `Numi` diganti radial gradient halus. |
| **[03 — Suite Tes E2E & Audit Keamanan 12 Pulau](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/03-suite-tes-e2e-dan-audit-alur-menyeluruh.md)** | `resolved` | Audit navigasi/ref/timer/animasi menambal timer bocor di `HomeShell` (`_tundaCek`) & guard `disableAnimations` di `_KartuStreak`; menambah suite E2E lengkap + smoke render seluruh 12 `Pulau` (`Intro Pulau` & `Kenalan`) di Portrait (`390×844`) dan Landscape (`1280×720`). |
| **[04 — Rancangan Komposisi 12 Latar Pulau & Bioma Peta](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/04-rancangan-komposisi-12-latar-pulau-dan-bioma-peta.md)** | `resolved` | Mengunci katalog 12 `Pulau` (rumah/bangunan khas, pohon/semak/perairan, fauna/gerak ringan, waktu fajar→malam), aturan bingkai tepi dengan scrim tipis (~24–34%), variasi bioma 3 `Wilayah` di peta, polesan ringan `Intro Pulau`, serta arsitektur 5 modul di `app/lib/core/widgets/latar/`. |
| **[05 — Prototipe Visual 3 Pulau Percontohan (`T01`, `T07`, `T12`) & Bioma Peta](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/05-prototipe-latar-kaya-pulau-percontohan-dan-peta.md)** | `resolved` | Membangun *seam* modular latar statis ter-cache untuk `T01`, `T07`, `T12` + bioma 3 `Wilayah` peta, memverifikasi visual Chrome, menambahkan permukaan kontras WCAG AA (`PermukaanKontras` & `TombolNumi` nonaktif solid), lalu membersihkan prototipe *throwaway*. |
| **[06 — Implementasi 9 Pulau Sisa & Verifikasi Akhir 4 Lapis](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/06-implementasi-9-pulau-sisa-dan-verifikasi-akhir-4-lapis.md)** | `resolved` | Menuntaskan 9 latar `Pulau` sisa (`T02`–`T06`, `T08`–`T11`), polesan `Intro Pulau`, kontras seluruh 7 `JenisSoal` + layar fallback/hasil, ringkasan diagnostic & status retensi pada `ProgresWaliScreen`, lulus `flutter analyze` (0 issue), **197/197 tes lulus**, dan build Web release. |

---

## 3. Verifikasi Terakhir (Kondisi Terbaru)

Seluruh perubahan terakhir pada kode aplikasi (`app/`) telah diverifikasi:
- `flutter analyze --no-pub`: **No issues found!** (`0` warning/error).
- `flutter test --no-pub -r compact`: **197/197 All tests passed!**
  - 178 tes unit, domain, state/checkpoint, widget, & responsif eksisting
  - 5 tes regresi *stuck* hitung kerikil (`app/test/widget/stuck_hitung_kerikil_regresi_test.dart`)
  - 6 tes arsitektur performa 60 fps (`app/test/widget/performa_60fps_arsitektur_test.dart`)
  - 5 tes E2E alur utama & smoke 12 `Pulau` Portrait/Landscape (`app/test/widget/e2e_alur_dan_12_pulau_test.dart`)
  - 2 tes regresi kontras 7 `JenisSoal`, `PemutarSoal`, `TombolNumi`, `Intro Pulau`, `HasilSesiView`, & `GagalSimpanSesi` (`app/test/widget/kontras_soal_dan_latar_test.dart`)
  - 1 tes tambahan ringkasan diagnostic terstruktur & status retensi pada `ProgresWaliScreen` (`app/test/widget/progres_wali_test.dart`)
- `flutter build web --release --no-pub`: **Lulus (`√ Built build\web`)**.
- `dart run tool/verifikasi_checkpoint_proses.dart`: **3/3 LULUS (`diagnostic`, `lesson`, `mastery`)**.
- `flutter build apk --profile --no-pub --dart-define=NUMI_LOCAL_DEMO=true`: **Lulus (`app-profile.apk`, 92,1 MB)** untuk demo UAS offline di Android.
- `flutter build apk --release --no-pub`: **Lulus (`app-release.apk`, 69,2 MB)**.
- Launcher demo 1-klik (`demo-uas.ps1`) dan panduan presentasi (`docs/03-presentasi/PANDUAN-DEMO-UAS.md`) tersedia.
