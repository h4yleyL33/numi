# Progress Implementasi Terkini & Panduan Handoff Tim (`v0.3.0`)

> Diperbarui: **6 Desember 2026** · Branch aktif: `codex/init-development` · Tag terbaru: **`v0.3.0-qa.20261206`** (`0.3.0+4`) · Repo: `h4yleyL33/numi`

Dokumen ini menjadi **titik serah terima (*handoff*) lengkap** agar anggota tim lain dapat langsung melakukan `git pull` di laptopnya, memahami seluruh perubahan hingga **`v0.3.0-qa.20261206`**, menjalankan aplikasi/tes secara lokal, dan melanjutkan pekerjaan tanpa menebak-nebak konteks sebelumnya.

---

## 1. Ringkasan Cepat Status Terkini (TL;DR)

| Komponen | Status Terbaru (6 Desember 2026) |
| :--- | :--- |
| **Branch & Commit** | `codex/init-development` (sinkron dengan `origin/codex/init-development`) |
| **Versi & Tag Rilis** | `0.3.0+4` (`versionName=0.3.0`, `versionCode=4`) · Tag `v0.3.0-qa.20261206` |
| **Ukuran Codebase** | **104 berkas Dart** di `app/lib/` · **40 berkas pengujian** di `app/test/` |
| **Analisis Statis** | `flutter analyze` → **Exit 0 (`No issues found!`)** |
| **Suite Tes Otomatis** | `flutter test --no-pub` → **221/221 lulus** (22 berkas workbook 92 TC + 18 berkas fitur/regresi) |
| **Probe Crash-Recovery** | `dart run tool/verifikasi_checkpoint_proses.dart` → **3/3 LULUS** (`diagnostic`, `lesson`, `mastery`) |
| **Build Android Release QA** | `numi-0.3.0-qa-20261206.apk` (`72.544.394` byte / `69,18 MB`, SHA-256 `fcbf4ef7c2a7cf8e47a6935558e61c34a6de61248a153c8b2e64b10bf0322848`) — Firebase Auth + Firestore `numi-imun` terverifikasi `aapt2` & `apksigner` |
| **Build Android Demo Offline** | `app-profile.apk` (`96.694.934` byte / `92,22 MB`, SHA-256 `4267cc40577bcdc60e0df84f68f676c700fb1ded91e770a6626b071faf207f85`) — mode `NUMI_LOCAL_DEMO=true` tanpa login Google |
| **Build Web Firebase** | `flutter build web --release --no-pub --dart-define-from-file=firebase-web.local.json` → **Exit 0** (61,1 dtk, 0 galat konsol Chrome E2E) |
| **Proposal Google Docs** | `Numi-Proposal-PPL-v3.0-Final` sudah disinkronkan penuh ke versi `0.3.0+4` & 221/221 tes |

---

## 2. Riwayat Lengkap Pekerjaan yang Sudah Diselesaikan

### A. Peta 1 — *Numi Adventure Experience* (**Selesai 13 / 13 Tiket**)
Lihat keputusan lengkap di [`.scratch/numi-adventure-experience/map.md`](../../.scratch/numi-adventure-experience/map.md) dan [`SPEC.md`](../../.scratch/numi-adventure-experience/SPEC.md):
- **Karakter `Numi` & `Pijar` (`NumiMascotStage`):** Rig vektor **Bell-Chibi Dinamis** 2-Bone IK + *spring-damper* (`numi_interactive_25d_rig.dart`), mendukung 7 ekspresi, kedip, lip-sync bicara (`sedangBicara`), ketuk-lompat gravitasi, tarik elastis, serta pergantian `Set Pakaian` & `Aksesoris Pulau`.
- **`Lemari Petualang` & Penyimpanan Lokal Aman-Sync:** `KatalogLemariPetualang` dengan unlock deterministik murni dari `DataBelajar` (1 `Aksesoris Pulau` per Lesson pertama + 1 `Set Pakaian` per `Mercusuar` menyala) dan store Sembast lokal `preferensi-petualangan` per `profilId` — **menjaga `DataBelajar` `versi: 5`, `sidikDataBelajar`, dan `firebase/firestore.rules` 100% utuh**.
- **Peta `Samudra Angka` 2.5D & Navigasi `MAIN`:** 3 `Wilayah` (*Teluk Pagi* `T01`–`T05`, *Selat Ramai* `T06`–`T09`, *Lautan Bintang* `T10`–`T12`), adaptif gulir vertikal (Portrait) dan horizontal (Landscape), tombol tunggal `MAIN` berbasis `LearningPathService.rekomendasi`, serta sekuens perayaan non-blocking `PerayaanPetaTertunda`.
- **`Intro Pulau` (12 `Pulau` × 2 Ketukan):** `PanggungIntroPulau` memutar sapaan `{nama}` maksimal 2 ketukan singkat (~10–15 detik), tombol `Lewati` aktif sejak detik ke-0, otomatis sekali per profil, dan dapat diputar ulang dari `TopikSheet`.
- **`Penjelasan Interaktif` 5 Pola & 48/48 Templat Soal:** `PanggungPenjelasanInteraktif` (`Meja Benda`, `Papan Nilai Tempat & Susun Kolom` berkulit Rupiah, `Jalur Lompat`, `Papan Kelompok & Bagi Rata`, `Papan Potong Pecahan`) terpasang di tahap `Kenalan` dan pembahasan salah (*In-Place Stage Swap*) dengan `Lanjut` selalu aktif.
- **Audio 3 Lapisan (`LayananAudioNumi`):** `bgmBus` (4 BGM Ogg Opus), `sfxBus` (12 SFX non-hukuman), guard TTS `id-ID` offline, mute cepat anak, serta 3 slider audio di Ruang Wali (`ProgresWaliScreen`).
- **Optimasi Aset:** Menghapus `app/assets/images/` (`−4,28 MB`) dan mengonversi 6 PNG besar `app/assets/krayon/` ke WebP.

### B. Peta 2 — *Stabilitas, Performa 60 FPS & Dunia Latar Kaya* (**Selesai 6 / 6 Tiket**)
Lihat rincian di [`.scratch/numi-stabilitas-performa-dan-dunia/map.md`](../../.scratch/numi-stabilitas-performa-dan-dunia/map.md):

| Tiket | Status | Ringkasan Hasil |
| :--- | :--- | :--- |
| **[01 — Perbaikan Stuck Hitung Kerikil & Audit 5 Pola](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/01-perbaikan-stuck-hitung-kerikil-dan-audit-interaksi.md)** | `resolved` | Crash `WidgetRef` disposed dari `TopikSheet` → `Intro Pulau` diperbaiki via `ProviderContainer` + `NavigatorState`; mode `hitungUrut` mendukung ketuk kerikil 1-per-1 (`0/3 → 3/3`); seluruh 5 pola bebas ketukan mati. |
| **[02 — Eliminasi 5 Bottleneck Performa 60 FPS](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/02-eliminasi-bottleneck-60fps-peta-numi-dan-latar.md)** | `resolved` | Memutus rebuild 60 fps pada 12 `PulauTopik`; mematikan 11 ticker `_denyut` idle; memisahkan pelukis latar ke `RepaintBoundary` statis (0 `computeMetrics()` per frame); mengganti 4× `MaskFilter.blur` dengan radial gradient halus. |
| **[03 — Suite Tes E2E & Audit 12 Pulau](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/03-suite-tes-e2e-dan-audit-alur-menyeluruh.md)** | `resolved` | Menambal timer bocor di `HomeShell` (`_tundaCek`) & guard `disableAnimations` di `_KartuStreak`; menambah suite E2E + smoke render seluruh 12 `Pulau` di Portrait (`390×844`) dan Landscape (`1280×720`). |
| **[04 — Rancangan Komposisi 12 Latar Pulau & Bioma](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/04-rancangan-komposisi-12-latar-pulau-dan-bioma-peta.md)** | `resolved` | Mengunci katalog 12 `Pulau` (bangunan khas, flora, fauna/gerak ringan, waktu fajar→malam), bingkai tepi + scrim kontras, variasi bioma 3 `Wilayah`, dan arsitektur modular `app/lib/core/widgets/latar/`. |
| **[05 — Prototipe 3 Pulau Percontohan (`T01`, `T07`, `T12`)](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/05-prototipe-latar-kaya-pulau-percontohan-dan-peta.md)** | `resolved` | Membangun *seam* modular latar ter-cache, verifikasi visual Chrome, menambahkan permukaan kontras WCAG AA (`PermukaanKontras`), lalu membersihkan prototipe *throwaway*. |
| **[06 — Implementasi 9 Pulau Sisa & Verifikasi 4 Lapis](../../.scratch/numi-stabilitas-performa-dan-dunia/issues/06-implementasi-9-pulau-sisa-dan-verifikasi-akhir-4-lapis.md)** | `resolved` | Menuntaskan 9 latar `Pulau` sisa (`T02`–`T06`, `T08`–`T11`), kontras WCAG AA seluruh 7 `JenisSoal` + layar hasil/fallback, ringkasan diagnostic & status retensi wali (`ProgresWaliScreen`), dan pembersihan impor murni Dart di `penjelasan_interaktif.dart` agar probe CLI kembali lulus 3/3. |

### C. Rilis QA Android & Perbaikan Uji Perangkat Fisik (`v0.2.0` → `v0.2.2`, 5 Desember 2026)
- **`v0.2.0-qa.20261205`** (`2092693`, `1dd3200`): Integrasi penuh `google-services.json` & `firebase-web.local.json` proyek **`numi-imun`**, verifikasi login Google + sinkronisasi Firestore langsung pada HP Android fisik, serta pembaruan dokumen Proposal v3.0.
- **`v0.2.1-qa.20261205`** (`de16082`): Memperbaiki bug perangkat fisik — `KotakKosong` & `_KartuSeret` tidak lagi melebar penuh (deret angka seperti `7, 8, [?], 10` dan perbandingan selalu sejajar satu baris + koma pemisah deret angka murni), serta membatasi plafon tinggi lompatan fisika Numi (`_maxPhysJumpY = 44.0`) di `Lemari Petualang` agar tidak terbang keluar layar saat diklik berulang cepat.
- **`v0.2.2-qa.20261205`** (`e1282b1`): Menghilangkan bocor latar belakang global saat overscroll mentok atas/bawah di peta `Samudra Angka` dengan `ClampingScrollPhysics` + lapisan penyambung warna tepi laut (`#1A345D` atas / `#5CCAD1` bawah).

### D. Penuntasan Lengkap 19 Bug Audit QA (`v0.3.0-qa.20261206`, 6 Desember 2026 · Commit `76cc312`)
Seluruh 19 temuan terverifikasi dari audit QA `v0.2.2` telah diperbaiki beserta **20 tes regresi otomatis baru** (`audit_v030_regresi_test.dart`, `layanan_audio_numi_test.dart`, `firebase_akun_repository_test.dart`):

| # | Prioritas | Bug yang Diperbaiki | Berkas Utama |
| :-: | :--- | :--- | :--- |
| 1 | **HIGH** | *Pembahasan jawaban* kosong setelah selesai Mastery Test — `_sesi` kini disegarkan dari `sesudah.sesiMastery[topikId]` saat `_selesai()`. | `features/mastery/mastery_screen.dart` |
| 2 | **HIGH** | Freeze permanen di `SplashScreen` & dialog `Ruang wali` menumpuk — `SplashScreen` memakai `Navigator.replace(oldRoute: ...)` bila tertutup dialog; `_BilahWali` & `_SesiWaliState` memakai guard anti-tumpuk. | `features/onboarding/splash_screen.dart`, `features/account/akun_app.dart` |
| 3 | **HIGH** | Reset profil tidak mereset Lemari Petualang & item terkunci tetap terpasang/macet — tambah `reset(profilId)`, pembersihan koleksi terkunci, sinyal asiklik `resetPreferensiEpochProvider`, dan izinkan lepas pin yang terpasang. | `data/repositories/preferensi_petualangan_repository.dart`, `state/preferensi_petualangan_controller.dart`, `state/numi_controller.dart`, `features/wardrobe/lemari_petualang_screen.dart` |
| 4 | **HIGH** | BGM mati permanen setelah cabut earphone / putus Bluetooth — `becomingNoisyEventStream` memanggil `_saatAudioNoisy()` tanpa mengunci `_interupsiJeda` permanen, dan BGM pulih saat kembali ke foreground. | `core/audio/layanan_audio_numi.dart` |
| 5 | **HIGH** | Konflik sinkronisasi Cloud saat startup tersembunyi permanen — `initState()` kini memanggil `_ulangKirim(cloud, paksaSegarkan: true)` agar tombol **Selesaikan konflik** langsung tampil otomatis. | `features/account/akun_app.dart` |
| 6 | MEDIUM | Nama anak ber-emoji menampilkan counter `7/30` tapi gagal simpan — tambah `BatasUtf16Formatter(30)` (memotong di batas *grapheme* tanpa melewati 30 unit UTF-16; 100% selaras validasi lokal & Firestore Rules) dan counter UTF-16. | `core/utils/batas_utf16_formatter.dart`, `features/account/profil_screen.dart`, `features/onboarding/onboarding_screen.dart` |
| 7 | MED-HIGH | SFX `mercusuarNyala` bergema dobel di layar hasil & perayaan peta bisu — `SkillMapScreen` menunda konsumsi `perayaanPetaTertunda` hingga `TickerMode.valuesOf(context).enabled && isCurrent`. | `features/skill_map/skill_map_screen.dart` |
| 8 | MEDIUM | Pecahan terpotong/overflow di dalam `KotakKosong` (T11) — ganti tinggi tetap dengan `BoxConstraints(minHeight: ukuran * 1.55)` + padding vertikal fleksibel (aman hingga skala teks 1.5x). | `core/widgets/teks_matematika.dart` |
| 9 | MEDIUM | Penjelasan interaktif KPK (T12) terpotong di kelipatan ke-8 — hapus `.take(8)` sehingga titik temu KPK selalu tampil & disorot penuh. | `features/interactive/pola_jalur_lompat.dart` |
| 10 | MEDIUM | Pita pecahan T09 menyusut jadi blok gelap & label pecah 2 baris di HP 320–360dp — gunakan KPK penyebut, `CustomPaint` (`_PelukisPitaPecahan`), dan label `FittedBox` 1 baris. | `features/interactive/pola_papan_pecahan.dart`, `data/content/generator_soal.dart` |
| 11 | MEDIUM | Putar ulang *Intro Pulau* dari ikon buku tanpa narasi & tanpa tombol Mute — pasang `TombolMuteAnak`, `onPutarKetukan`, dan `onHentikanAudio` pada `putarUlangCerita()`. | `features/skill_map/topik_sheet.dart` |
| 12 | MEDIUM | Tombol `MAIN` & controller bisa menembus pulau terkunci jika ada checkpoint lama — filter status terkunci/belum tersedia di `rekomendasi()`, `mulaiSesiLesson()`, dan `mulaiMastery()`. | `domain/learning_path_service.dart`, `state/numi_controller.dart` |
| 13 | MEDIUM | Mematikan sinkronisasi Cloud menyisakan tombol "Selesaikan konflik" error — `aturCloud(false)` membersihkan `_konflik` & mereset `hasilSinkron`, serta UI mengecek `cloud.cloudAktif`. | `data/repositories/local_profil_repository.dart`, `features/account/akun_app.dart` |
| 14 | MEDIUM | BGM mulai berputar di latar belakang bila langsung tekan Home/Mute saat file `.ogg` sedang dimuat — tambah `_aplikasiDijeda`, `_bgmEpoch`, dan `_bgmDimintaJeda` setelah `await loadAsset()`. | `core/audio/layanan_audio_numi.dart` |
| 15 | MEDIUM | `TombolNumi` berwarna tak merespons Android TalkBack — tambah `Semantics(onTap: ...)` + `GestureDetector(excludeFromSemantics: true, onTap: ...)` + `ExcludeSemantics` untuk label tunggal bersih. | `core/widgets/tombol_numi.dart` |
| 16 | MEDIUM | Karosel lencana `ProgressScreen` reset ke kiri & bocor `PageController` — ekstrak `_KaroselLencana` stateful yang membuat sekali dan men-dispose `PageController`. | `features/progress/progress_screen.dart` |
| 17 | MEDIUM | Crash `ValueNotifier` pasca-dispose, kebocoran buffer native SoLoud saat ganti profil, & double-init `_pastikanSiap()` — memoize init, guard `_disposed` pasca-`await`, dan dispose seluruh sumber SoLoud. | `core/audio/layanan_audio_numi.dart` |
| 18 | LOW | Mode *Jelajah Ulang* (12/12 mercusuar) macet di pulau yang sama — hitung rotasi dari `hasilMastery.length + total progresLesson.jumlahPercobaan`. | `domain/learning_path_service.dart` |
| 19 | LOW | Google Sign-In gagal permanen setelah error inisialisasi pertama & bug DST streak — reset `_inisialisasiGoogle = null` pada `.catchError(...)`; `selisihHari()` memakai `DateTime.utc(...).difference(...).inDays`. | `data/repositories/firebase_akun_repository.dart`, `core/utils/tanggal.dart` |

---

## 3. Panduan Melanjutkan di Laptop Rekan Tim (Handoff Setup)

Ikuti langkah berikut secara berurutan di laptop yang akan melanjutkan pengembangan atau membangun rilis baru:

### Langkah 1 — Pastikan Prasyarat Lingkungan Terpasang
- **Flutter SDK** `3.47.x` (stable) & **Dart SDK** `^3.13.4`
- **Android SDK** (API 36, Build-Tools 36.0.0) + **JDK 17 / 21** (untuk build APK Android & `apksigner`)
- **Git** dengan akses ke repositori privat `h4yleyL33/numi`

### Langkah 2 — Ambil Kode & Tag Terbaru dari GitHub
```bash
git fetch --all --tags
git checkout codex/init-development
git pull origin codex/init-development
cd app
flutter pub get
```
Pastikan `git log -n 3 --oneline` sudah memuat commit **`76cc312`** dan tag **`v0.3.0-qa.20261206`**.

### Langkah 3 — Pasang Berkas Konfigurasi Firebase Lokal (Gitignored)
> **PENTING:** Berkas kredensial berikut sengaja **di-gitignore** dan **tidak pernah di-commit** ke GitHub. Untuk mode **demo offline** (`NUMI_LOCAL_DEMO=true`) langkah ini tidak wajib; untuk **Login Google & Firestore `numi-imun`** langkah ini **wajib**:

1. **Android (`app/android/app/google-services.json`):**
   - Buka **Firebase Console** → proyek **`numi-imun`** → *Project Settings* → *Your apps* → **`Numi Android`** (`id.ac.unpad.numi.numi`).
   - Unduh `google-services.json` dan simpan persis di `app/android/app/google-services.json`.
   - **Perhatian SHA-1 / SHA-256 Debug Keystore:** Saat ini dua pasang sidik jari debug milik tim sudah terdaftar di Firebase Console (`6a:f9:72:...` dan `d8:9d:b5:...`). Jika laptopmu memakai `~/.android/debug.keystore` baru yang belum terdaftar, Google Sign-In di APK hasil build laptopmu akan gagal (`ApiException: 10`). Cek sidik jari laptopmu dengan:
     ```bash
     keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
     ```
     Lalu tambahkan SHA-1 & SHA-256-nya di **Firebase Console → Numi Android → Add fingerprint**, unduh ulang `google-services.json`, dan build ulang APK.
2. **Web (`app/firebase-web.local.json`):**
   - Buat file lokal `app/firebase-web.local.json` mengikuti format `firebase/README.md` dari konfigurasi **`Numi Web`** (`1:262282560966:web:0003e6768be493834cdec7`) pada proyek `numi-imun`.

### Langkah 4 — Menjalankan Aplikasi & Verifikasi di Laptop
Dari folder `app/`:
```bash
# 1. Jalankan demo lokal cepat di Chrome (tanpa perlu Firebase/internet)
flutter run -d chrome --dart-define=NUMI_LOCAL_DEMO=true

# 2. Jalankan langsung di HP Android yang terhubung USB (mode Firebase)
flutter run

# 3. Gerbang verifikasi wajib sebelum commit / tag rilis baru
flutter analyze
flutter test --no-pub
dart run tool/verifikasi_checkpoint_proses.dart
```
*(Khusus Windows, dapat juga memakai launcher `demo-uas.ps1` di root repo — bila PowerShell memblokir skrip karena ExecutionPolicy, jalankan perintah `flutter` / `dart` di atas secara langsung atau pakai `powershell -ExecutionPolicy Bypass -File .\demo-uas.ps1 -Mode bukti`.)*

### Langkah 5 — Membangun APK Rilis QA Baru (Jika Ada Perubahan Lagi)
1. Naikkan `version:` di `app/pubspec.yaml` (mis. `0.3.1+5`).
2. Jalankan gerbang verifikasi Langkah 4 (semua wajib `exit 0`).
3. Build APK:
   ```bash
   # APK Release QA (Firebase Auth + Firestore aktif)
   flutter build apk --release --no-pub --build-name=0.3.1 --build-number=5

   # APK Demo Offline (untuk presentasi tanpa login/internet)
   flutter build apk --profile --no-pub --build-name=0.3.1 --build-number=5 --dart-define=NUMI_LOCAL_DEMO=true
   ```
   *(Catatan: setiap kali `version:` di `pubspec.yaml` berubah, hook native C++ `flutter_soloud` akan dikompilasi ulang untuk 3 ABI Android sehingga `assembleRelease` membutuhkan ~7–8 menit — ini normal dan bukan hang.)*
4. Salin `app/build/app/outputs/flutter-apk/app-release.apk` menjadi `numi-<versi>-qa-<YYYYMMDD>.apk`, verifikasi dengan `aapt2 dump badging` + `aapt2 dump resources` (`default_web_client_id`, `numi-imun`) + `apksigner verify --print-certs`, lalu unggah ke **GitHub Releases**.

---

## 4. Aturan Arsitektur Wajib Dijaga Saat Melanjutkan

1. **Kontrak data & keamanan Cloud:** Jangan ubah skema `DataBelajar` (`versi: 5`), format `sidikDataBelajar`, atau aturan di `firebase/firestore.rules` (mis. `siswa.nama.size() <= 30`, validasi XP, isolasi lintas UID) tanpa migrasi & uji emulator penuh.
2. **Offline-first & ramah anak:** Seluruh alur belajar wajib jalan 100% offline; tombol `Lewati` pada *Intro Pulau* & `Lanjut` pada *Penjelasan Interaktif* harus selalu aktif (non-blocking).
3. **Performa 60 fps:** Jangan tambahkan `MaskFilter.blur` di dalam `CustomPainter` animasi; pisahkan lapisan latar statis ke `RepaintBoundary`.
4. **Kejujuran bukti & rahasia:** Jangan pernah commit `google-services.json`, `firebase-web.local.json`, atau keystore; jangan mengklaim validasi pendidik (`PENDING_EDUCATOR_REVIEW`) atau data pilot fisik sebelum benar-benar dilakukan.

---

## 5. Pekerjaan Tersisa / Langkah Lanjutan

- [ ] **Publikasi GitHub Release `v0.3.0-qa.20261206`:** Tag sudah ada di GitHub (`https://github.com/h4yleyL33/numi/releases/new?tag=v0.3.0-qa.20261206`); tinggal unggah aset `numi-0.3.0-qa-20261206.apk` melalui halaman GitHub Releases jika belum di-publish.
- [ ] **Verifikasi ulang QA di HP Android fisik untuk `v0.3.0`:** Tes ulang skenario ke-19 bug audit QA pada perangkat nyata + verifikasi pergantian 2 akun Google nyata pada build release.
- [ ] **Validasi bank soal oleh pendidik (`PENDING_EDUCATOR_REVIEW`):** Peninjauan kesesuaian butir soal & kesepadanan paket pemeriksaan ulang oleh guru SD.
- [ ] **Uji lapangan / pilot siswa kelas 1–6 (NFR-001, NFR-002, NFR-004):** Observasi nyata pada perangkat Android API 26+ (RAM 2–4 GB) dengan pencatatan waktu startup/respons dan penyelesaian lesson.
- [ ] **Penandatanganan produksi (*release keystore*):** Jika aplikasi akan dirilis publik di luar lingkup QA internal, buat keystore produksi (`key.properties`) dan daftarkan SHA-1/SHA-256 produksi di Firebase Console.
- [ ] **Opsional — Merge ke `main`:** Setelah seluruh QA `v0.3.0` disetujui tim, buka Pull Request dari `codex/init-development` ke `main`.

---

## 6. Skill & Plugin AI yang Digunakan dalam Pengembangan

Untuk transparansi proses pengembangan pada mata kuliah RPL:
- **Rekayasa & Perencanaan (`mattpocock-skills`):** `wayfinder` (`.scratch/` 13 + 6 tiket), `grilling`, `domain-modeling` (`GLOSSARY.md`), `research`, `prototype`, `codebase-design`, `diagnosing-bugs`, `tdd`.
- **Integrasi & Dokumentasi:** `firebase`, `figma`, `gdocs`, `gdrive`, `gsheets`, `graphify`.

Detail instalasi Android tersedia di [`INSTAL-ANDROID.md`](INSTAL-ANDROID.md) dan rekap hasil pengujian lengkap di [`docs/04-pengujian/RINGKASAN-HASIL.md`](../04-pengujian/RINGKASAN-HASIL.md).
