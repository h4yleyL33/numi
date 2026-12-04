# Graph Report - app  (2026-12-03)

## Corpus Check
- Corpus is ~47,709 words - fits in a single context window. You may not need a graph.

## Summary
- 1774 nodes · 2581 edges · 110 communities (98 shown, 12 thin omitted)
- Extraction: 98% EXTRACTED · 2% INFERRED · 0% AMBIGUOUS · INFERRED: 56 edges (avg confidence: 0.84)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Question Generator Engine
- Numi Riverpod State Controller
- Quiz Question Display Widgets
- Quiz Session & Cloud Models
- Local Profile & Sync Repository
- Core App & Test Imports
- Mascot Dialogue Catalog
- Guardian Account App Shell
- Skill Map & Custom Painters
- Learning Records Data Models
- Flutter Pubspec & Dependencies
- Quiz Player & Answer Flow
- Question Model Definitions
- Learning Data Snapshot Model
- Firebase Emulator Verification Tool
- Companion Mascot Service
- Animated Numi Mascot Painter
- Checkpoint State Tests
- Story Onboarding Flow
- Checkpoint & Recovery Tests
- Adaptive Diagnostic Engine
- App Docs & Font Licenses
- Firebase Auth Repository Tests
- Core Interactive UI Components
- Domain & Repository Unit Tests
- Student Progress Screen
- Home Shell & Consumer Screens
- Session Results View
- Test Harness & Font Config
- Lesson Learning Screen
- App Entry & Navigation Shell
- Guardian Progress & Topic Sheet
- Mastery Test Screen
- Child Profile Management Screen
- Student Profile Data Model
- App Theme & Color Palette
- Krayon Sprite Atlas Asset
- Diagnostic Checkpoint Model
- Confetti Celebration Widget
- Controller Unit Tests
- Feature Screen Sub-Widgets
- Account App Widget Tests
- Mascot Speech Bubble Widget
- Guardian Sign-In Screen
- App Learning Rules Config
- App Bootstrap & Wiring
- Riverpod Consumer Screens
- Diagnostic Test Screen
- Krayon Button Widget
- Krayon Background & Atlas Helpers
- Math Expression Text Widget
- Diagnostic Results Screen
- Date & Number Formatting Utils
- Curriculum Topic Data Model
- Account Repository Contract
- Firebase Auth Repository
- Answer Feedback Banner Widget
- Grade Curriculum Packages
- Learning Path Recommendation Service
- Auth & Storage Test Fakes
- Profile Repository Unit Tests
- Splash & Routing Screen
- Guardian Math Gate Dialog
- Lesson Data Model
- Web PWA Manifest Config
- Local Sembast Learning Repository
- Cloud Profile Sync Tests
- Lesson Content Catalog
- Sync Conflict UI Tests
- Unused Portrait Background Asset
- Progress Bar Widget
- Skill Map Access Service
- IO Sembast Database Opener
- Learning Repository Interface
- Profile Repository Interface
- Unused Landscape Background Asset
- Fraction Island Background Asset
- Rainbow Island Background Asset
- Default Ocean Background Asset
- Session Review Widget
- Unused Night Background Widget
- Progress Service Unit Tests
- Retention Path Unit Tests
- Dart Analyzer Lint Options
- Half-Orange Fraction Asset
- Progress Screen Background Asset
- Topic Status Chip Widget
- Island Lighthouse Decoration Widget
- Unused Numi Background Widget
- Badge Data Model
- Riverpod Provider Definitions
- Firebase Platform Options
- Diagnostic Engine Unit Tests
- Krayon Story Panel Asset
- Krayon Coral Feedback Panel
- Curriculum Topic Catalog
- Krayon Neutral Class Card Asset
- Krayon Mint Feedback Panel
- Krayon Secondary Button Asset
- Krayon Primary CTA Button Asset
- Badge Catalog Definitions
- Android MainActivity Entry
- Krayon Name Input Chrome Asset
- Web Sembast Database Opener
- Profile Form Widget State

## God Nodes (most connected - your core abstractions)
1. `numiControllerProvider` - 22 edges
2. `dependencies` - 13 edges
3. `Krayon 4x3 Sprite Atlas (atlas.png)` - 13 edges
4. `Aplikasi Numi (app/README.md)` - 12 edges
5. `NumiController` - 10 edges
6. `jamProvider` - 8 edges
7. `learningPathProvider` - 8 edges
8. `DataBelajar` - 7 edges
9. `Numi Portrait Coastal Rainbow Background Illustration (numi-portrait.png)` - 7 edges
10. `NumiRepository` - 6 edges

## Surprising Connections (you probably didn't know these)
- `AkunUji` --implements--> `AkunRepository`  [EXTRACTED]
  test/widget/akun_app_test.dart → lib/data/repositories/akun_repository.dart
- `RepositoryMemori` --implements--> `NumiRepository`  [EXTRACTED]
  test/state/numi_controller_test.dart → lib/data/repositories/numi_repository.dart
- `Cabin Sketch Font Software` --conceptually_related_to--> `Aplikasi Numi (app/README.md)`  [INFERRED]
  assets/fonts/cabinsketch-OFL.txt → README.md
- `Mali Font Software` --conceptually_related_to--> `Aplikasi Numi (app/README.md)`  [INFERRED]
  assets/fonts/mali-OFL.txt → README.md
- `Latar Numi Background Assets (assets/images/README.md)` --conceptually_related_to--> `Aplikasi Numi (app/README.md)`  [INFERRED]
  assets/images/README.md → README.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Portrait Top-and-Bottom Framed Negative-Space Composition** — assets_images_numi_portrait_rainbow_clouds_header, assets_images_numi_portrait_open_sky_negative_space, assets_images_numi_portrait_coastal_lighthouse_horizon, assets_images_numi_portrait_floral_meadow_foreground [EXTRACTED 1.00]
- **Firefly Mascot Four-Pose Expression Set (Row 1)** — assets_krayon_atlas_firefly_mascot, assets_krayon_atlas_firefly_waving, assets_krayon_atlas_firefly_thinking, assets_krayon_atlas_firefly_celebrating, assets_krayon_atlas_firefly_resting [EXTRACTED 1.00]
- **Four-Island Lighthouse World Map Set (Row 2)** — assets_krayon_atlas_island_rocky, assets_krayon_atlas_island_palm, assets_krayon_atlas_island_rainbow, assets_krayon_atlas_island_misty, assets_krayon_atlas_ui_world_progression [INFERRED 0.85]
- **Lit vs Unlit Lighthouse Visual State System** — assets_krayon_atlas_lighthouse_lit, assets_krayon_atlas_lighthouse_unlit, assets_krayon_atlas_island_rocky, assets_krayon_atlas_island_palm, assets_krayon_atlas_island_rainbow, assets_krayon_atlas_island_misty [INFERRED 0.85]
- **Half-Orange (1/2) Pedagogical Fraction Visual Composition** — assets_krayon_jeruk_setengah_orange_slice, assets_krayon_jeruk_setengah_dashed_whole_outline, assets_krayon_jeruk_setengah_fraction_one_half, assets_krayon_jeruk_setengah_krayon_style [EXTRACTED 1.00]
- **Vertical Coastal Harbor Mobile Background Composition** — assets_krayon_progres_background, assets_krayon_progres_open_sky_negative_space, assets_krayon_progres_moored_sailboat_dock, assets_krayon_progres_bay_lighthouse [EXTRACTED 1.00]
- **Pulau Pecahan Layered Coastal Island Background Composition** — assets_krayon_pulau_pecahan_illustration, assets_krayon_pulau_pecahan_coastal_island_scene, assets_krayon_pulau_pecahan_lighthouse_landmark, assets_krayon_pulau_pecahan_watermelon_vines, assets_krayon_pulau_pecahan_portrait_hud_composition [EXTRACTED 1.00]
- **Pulau Pelangi Layered Coastal Landscape Scene** — assets_krayon_pulau_pelangi_rainbow_arch_and_clouds, assets_krayon_pulau_pelangi_lighthouse_and_coastal_islands, assets_krayon_pulau_pelangi_turquoise_ocean_waves, assets_krayon_pulau_pelangi_foreground_flower_hillside [EXTRACTED 1.00]
- **Samudra Coastal Seascape Scene** — assets_krayon_samudra_sky_and_clouds, assets_krayon_samudra_coastal_lighthouse, assets_krayon_samudra_rocky_islets, assets_krayon_samudra_ocean_waves [EXTRACTED 1.00]

## Communities (110 total, 12 thin omitted)

### Community 0 - "Question Generator Engine"
Cohesion: 0.03
Nodes (71): _acak, _acakUrutan, _benda, buat, _duaAngka, _duaBilanganBeda, _faktor, _fpb (+63 more)

### Community 1 - "Numi Riverpod State Controller"
Cohesion: 0.04
Nodes (46): _antreanSesi, benar, _buatBukti, build, _companion, daftar, _diagnostic, finalisasiDiagnostic (+38 more)

### Community 2 - "Quiz Question Display Widgets"
Cohesion: 0.04
Nodes (47): aktif, _arti, benda, build, createState, dicoret, didUpdateWidget, _dihitung (+39 more)

### Community 3 - "Quiz Session & Cloud Models"
Cohesion: 0.05
Nodes (35): KonteksJawaban, catat, commandId, fromJson, hasil, id, jawaban, konteks (+27 more)

### Community 4 - "Local Profile & Sync Repository"
Cohesion: 0.05
Nodes (40): _antrean, aturCloud, _baca, cloud, cloudAktif, daftar, database, _db (+32 more)

### Community 5 - "Core App & Test Imports"
Cohesion: 0.09
Nodes (13): generator, main, main, main, main, soal, main, main (+5 more)

### Community 6 - "Mascot Dialogue Catalog"
Cohesion: 0.05
Nodes (30): ekspresi, kalimatDiagnostic, KalimatMaskot, variasi, AksesMateri, alasan, bantuan, BuktiSkill (+22 more)

### Community 7 - "Guardian Account App Shell"
Cohesion: 0.05
Nodes (32): _aktif, akun, AkunApp, _AkunAppState, _atasiKonflik, _aturSinkron, baru, build (+24 more)

### Community 8 - "Skill Map & Custom Painters"
Cohesion: 0.06
Nodes (30): _PelukisKonfeti, _PelukisNumi, _PelukisPecahan, createState, data, _denyut, direkomendasikan, dispose (+22 more)

### Community 9 - "Learning Records Data Models"
Cohesion: 0.06
Nodes (32): badgeId, bantuan, benar, DiagnosticResult, diperbarui, fromJson, Jawaban, jumlahAktivitas (+24 more)

### Community 10 - "Flutter Pubspec & Dependencies"
Cohesion: 0.06
Nodes (32): dependencies, cloud_firestore, crypto, firebase_auth, firebase_core, flutter, flutter_riverpod, google_sign_in (+24 more)

### Community 11 - "Quiz Player & Answer Flow"
Cohesion: 0.07
Nodes (25): build, _cek, createState, _gagalLanjut, _gagalSimpan, _indeks, _jawaban, jawabanAwal (+17 more)

### Community 12 - "Question Model Definitions"
Cohesion: 0.06
Nodes (30): benda, fromJson, gambarPecahan, id, jawabanBenar, jenis, JenisSoal, jumlahBenda (+22 more)

### Community 13 - "Learning Data Snapshot Model"
Cohesion: 0.07
Nodes (25): aksesMateri, buktiSkill, copyWith, diagnosticSelesai, fromJson, hasilDiagnostic, hasilMastery, jumlahBuktiAwal (+17 more)

### Community 14 - "Firebase Emulator Verification Tool"
Cohesion: 0.07
Nodes (28): a, app, aturCloud, auth, b, belajar, close, cloud (+20 more)

### Community 15 - "Companion Mascot Service"
Cohesion: 0.07
Nodes (20): buat, CompanionService, periksaSaatMembuka, progress, _rng, aktifHariIni, catatAktivitas, durasi (+12 more)

### Community 16 - "Animated Numi Mascot Painter"
Cohesion: 0.07
Nodes (27): _antena, _badan, _badanGelap, build, createState, didUpdateWidget, dispose, ekspresi (+19 more)

### Community 17 - "Checkpoint State Tests"
Cohesion: 0.08
Nodes (23): buka, container, data, isi, _KonfirmasiTerputus, kontrol, main, putus (+15 more)

### Community 18 - "Story Onboarding Flow"
Cohesion: 0.07
Nodes (23): adegan, _AdeganCerita, _berikut, build, _cerita, createState, dispose, ekspresi (+15 more)

### Community 19 - "Checkpoint & Recovery Tests"
Cohesion: 0.09
Nodes (13): db, direktori, main, prefs, repo, uid, jawabDiagnostic, main (+5 more)

### Community 20 - "Adaptive Diagnostic Engine"
Cohesion: 0.08
Nodes (22): GeneratorSoal, _buatSoal, catat, _catat, _generator, _hasil, hasilAkhir, hasilPerTopik (+14 more)

### Community 21 - "App Docs & Font Licenses"
Cohesion: 0.12
Nodes (25): Cabin Sketch Font Software, Cabin Sketch License File (cabinsketch-OFL.txt), SIL Open Font License Version 1.1 (Cabin Sketch), Mali License File (mali-OFL.txt), Mali Font Software, SIL Open Font License Version 1.1 (Mali), Figma Numi Revised Background Illustration (imageHash 35b889298a6cf125274183d5acc433f81bb37c91), Latar Numi Background Assets (assets/images/README.md) (+17 more)

### Community 22 - "Firebase Auth Repository Tests"
Cohesion: 0.09
Nodes (18): authenticate, authentication, authStateChanges, batal, currentUser, displayName, gagalKeluar, galat (+10 more)

### Community 23 - "Core Interactive UI Components"
Cohesion: 0.12
Nodes (21): TombolNumi, _TombolNumiState, MasukScreen, _MasukScreenState, _FormProfil, _Kenalan, _KenalanState, KartuLencana (+13 more)

### Community 24 - "Domain & Repository Unit Tests"
Cohesion: 0.11
Nodes (9): main, remove, setString, main, data, main, snapshot, main (+1 more)

### Community 25 - "Student Progress Screen"
Cohesion: 0.09
Nodes (19): aktif, _api, _balik, children, createState, diperoleh, dispose, hari (+11 more)

### Community 26 - "Home Shell & Consumer Screens"
Cohesion: 0.10
Nodes (16): build, DiagnosticScreen, _DiagnosticScreenState, build, _cekPesan, createState, dispose, HomeShell (+8 more)

### Community 27 - "Session Results View"
Cohesion: 0.09
Nodes (20): _Angka, build, catatan, HasilSesiView, hiasan, hitung, ikon, judul (+12 more)

### Community 28 - "Test Harness & Font Config"
Cohesion: 0.10
Nodes (16): cari, fontMateri, kandidatAkar, muat, testExecutable, testMain, buatSnapshot, catat (+8 more)

### Community 29 - "Lesson Learning Screen"
Cohesion: 0.10
Nodes (20): _buatSesi, build, createState, _finalisasi, initState, _jalankan, latihanUlang, lesson (+12 more)

### Community 30 - "App Entry & Navigation Shell"
Cohesion: 0.12
Nodes (7): bilahWali, build, home, navigatorKey, NumiApp, of, periksaProfilAnak

### Community 31 - "Guardian Progress & Topic Sheet"
Cohesion: 0.10
Nodes (14): _namaTopik, _BarisLesson, _BarisMercusuar, kurang, lesson, nomor, onTap, selesai (+6 more)

### Community 32 - "Mastery Test Screen"
Cohesion: 0.10
Nodes (15): SesiMastery, SesiSoal, build, createState, initState, MasteryScreen, _MasteryScreenState, _mulai (+7 more)

### Community 33 - "Child Profile Management Screen"
Cohesion: 0.11
Nodes (16): build, createState, dispose, _form, _galat, _kelas, _menyimpan, _nama (+8 more)

### Community 34 - "Student Profile Data Model"
Cohesion: 0.10
Nodes (17): copyWith, dariKelas, dibuatPada, fase, fromJson, gaya, id, kelas (+9 more)

### Community 35 - "App Theme & Color Palette"
Cohesion: 0.11
Nodes (18): benar, benarMuda, cahaya, cahayaMuda, garis, kartu, krem, langit (+10 more)

### Community 36 - "Krayon Sprite Atlas Asset"
Cohesion: 0.21
Nodes (18): Hand-Drawn Crayon / Colored-Pencil Children's Storybook Art Style, Firefly Mascot - Joyful Celebrating Pose with Radiating Lines (Row 1 Col 3), Glowing Yellow Firefly Mascot Character, Firefly Mascot - Calm Closed-Eyes Resting Pose (Row 1 Col 4), Firefly Mascot - Curious Thinking Pose with Hand on Chin (Row 1 Col 2), Firefly Mascot - Happy Waving Greeting Pose (Row 1 Col 1), Fluffy White Cloud with Pastel Blue Crayon Shading (Row 3 Col 4), Purple-Cloud Shrouded Island with Unlit Gray-Roofed Lighthouse (Row 2 Col 4) (+10 more)

### Community 37 - "Diagnostic Checkpoint Model"
Cohesion: 0.11
Nodes (13): blok, catat, CheckpointDiagnostic, ditutup, fromJson, hasilAkhir, id, jawaban (+5 more)

### Community 38 - "Confetti Celebration Widget"
Cohesion: 0.12
Nodes (17): build, _c, createState, dispose, goyang, jumlah, kecepatan, _Kertas (+9 more)

### Community 39 - "Controller Unit Tests"
Cohesion: 0.11
Nodes (15): container, controller, daftarDanDiagnostic, data, gagalSimpan, hapus, jumlahSimpan, main (+7 more)

### Community 40 - "Feature Screen Sub-Widgets"
Cohesion: 0.12
Nodes (16): _BilahWali, _FormProfil, _HalamanCerita, _Lipatan, _Statistik, _Bandingkan, _GambarPecahan, _GridPilihan (+8 more)

### Community 41 - "Account App Widget Tests"
Cohesion: 0.12
Nodes (12): bukaWali, events, frame, gagal, gagalKeluar, ganti, hasil, keluar (+4 more)

### Community 42 - "Mascot Speech Bubble Widget"
Cohesion: 0.13
Nodes (12): build, _c, createState, dispose, ekspresi, gaya, gelap, MascotBubble (+4 more)

### Community 43 - "Guardian Sign-In Screen"
Cohesion: 0.13
Nodes (11): akun, build, createState, LayananAkunScreen, _masuk, _menunggu, onCoba, _pesan (+3 more)

### Community 44 - "App Learning Rules Config"
Cohesion: 0.12
Nodes (13): AppConfig, batasLessonCepat, maksRiwayatJawaban, maksTopikDiagnostic, masteryThreshold, minBenarLesson, soalDiagnosticPerTopik, soalMastery (+5 more)

### Community 45 - "App Bootstrap & Wiring"
Cohesion: 0.13
Nodes (4): data, demo, main, repository

### Community 46 - "Riverpod Consumer Screens"
Cohesion: 0.31
Nodes (14): DiagnosticIntroScreen, build, ProgresWaliScreen, build, ProgressScreen, build, SkillMapScreen, build (+6 more)

### Community 47 - "Diagnostic Test Screen"
Cohesion: 0.13
Nodes (10): build, createState, _gagal, initState, _jalankan, _menyimpan, _sesi, _siapkan (+2 more)

### Community 48 - "Krayon Button Widget"
Cohesion: 0.13
Nodes (12): build, createState, _ditekan, _gelapkan, ikon, label, lebar, onTap (+4 more)

### Community 49 - "Krayon Background & Atlas Helpers"
Cohesion: 0.13
Nodes (14): build, child, _folder, ilustrasi, IlustrasiKrayon, kertasKrayon, kolom, kolomPulauKrayon (+6 more)

### Community 50 - "Math Expression Text Widget"
Cohesion: 0.13
Nodes (13): build, isi, kalimat, kotak, KotakKosong, _pecahan, sorot, teks (+5 more)

### Community 51 - "Diagnostic Results Screen"
Cohesion: 0.14
Nodes (11): HasilAkhirDiagnostic, _BarisPulau, blok, build, DiagnosticResultScreen, hasil, ikon, nama (+3 more)

### Community 52 - "Date & Number Formatting Utils"
Cohesion: 0.14
Nodes (13): a, b, bagian, bulan, dariKunciTanggal, difference, formatAngka, hari (+5 more)

### Community 53 - "Curriculum Topic Data Model"
Cohesion: 0.14
Nodes (12): KelompokBelajar, capaian, Fase, id, ikon, kelas, kelompok, label (+4 more)

### Community 54 - "Account Repository Contract"
Cohesion: 0.14
Nodes (11): AkunRepository, AkunWali, HasilMasuk, keluar, masukGoogle, nama, perubahanAkun, uid (+3 more)

### Community 55 - "Firebase Auth Repository"
Cohesion: 0.15
Nodes (8): _auth, _google, _inisialisasiGoogle, keluar, masukGoogle, perubahanAkun, uidAktif, web

### Community 56 - "Answer Feedback Banner Widget"
Cohesion: 0.15
Nodes (9): Soal, BannerUmpanBalik, benar, build, labelLanjut, onLanjut, _pujian, soal (+1 more)

### Community 57 - "Grade Curriculum Packages"
Cohesion: 0.15
Nodes (11): daftar, fokus, id, kelas, PaketKelas, prasyarat, skillId, statusValidasi (+3 more)

### Community 58 - "Learning Path Recommendation Service"
Cohesion: 0.17
Nodes (9): Topik, alasan, jadwalPeriksaUlang, LearningPathService, lesson, lessonBerikutnya, Rekomendasi, siapMastery (+1 more)

### Community 59 - "Auth & Storage Test Fakes"
Cohesion: 0.18
Nodes (6): _Credential, _Firebase, _Google, _GoogleUser, PreferensiMenolak, _PreferensiTertunda

### Community 60 - "Profile Repository Unit Tests"
Cohesion: 0.18
Nodes (9): gagal, getString, isi, main, prefs, repo, setString, tunggu (+1 more)

### Community 61 - "Splash & Routing Screen"
Cohesion: 0.20
Nodes (6): build, createState, initState, _lanjut, SplashScreen, _SplashScreenState

### Community 62 - "Guardian Math Gate Dialog"
Cohesion: 0.20
Nodes (9): a, acak, b, build, bukaGerbangWali, createState, _GerbangWali, _GerbangWaliState (+1 more)

### Community 63 - "Lesson Data Model"
Cohesion: 0.18
Nodes (9): contoh, id, judul, label, Lesson, penjelasan, tipe, TipeLesson (+1 more)

### Community 64 - "Web PWA Manifest Config"
Cohesion: 0.18
Nodes (10): background_color, description, display, icons, name, orientation, prefer_related_applications, short_name (+2 more)

### Community 65 - "Local Sembast Learning Repository"
Cohesion: 0.20
Nodes (7): database, hapus, _kunci, muat, _prefs, _record, simpan

### Community 66 - "Cloud Profile Sync Tests"
Cohesion: 0.20
Nodes (9): baca, commit, daftar, main, offline, profil, putusSesudahCommit, simpan (+1 more)

### Community 67 - "Lesson Content Catalog"
Cohesion: 0.22
Nodes (7): contoh, isi, _IsiKenalan, judul, _kenalan, lessonUntuk, penjelasan

### Community 69 - "Unused Portrait Background Asset"
Cohesion: 0.32
Nodes (6): Turquoise Surf Ocean, Rocky Islets, Distant Coastal Hills, and Red-and-White Striped Lighthouse on Headland, Pastel Sky Cyan, Turquoise Sea, Lime Meadow Green, Coral Red-Orange, Soft Lavender, and Warm Yellow Palette, Bottom Sloping Lime-Green Grassy Meadow with Coral Five-Petal Flowers, White Daisies, Bushes, and Textured Boulders, Numi Portrait Coastal Rainbow Background Illustration (numi-portrait.png), Warm Whimsical Pastel Crayon and Colored-Pencil Storybook Illustration Theme, Top-Edge Six-Band Pastel Rainbow Arch with Fluffy White and Lavender-Shaded Clouds

### Community 70 - "Progress Bar Widget"
Cohesion: 0.25
Nodes (6): BilahProgres, build, latar, nilai, tinggi, warna

### Community 71 - "Skill Map Access Service"
Cohesion: 0.25
Nodes (5): _akses, prasyaratBelumDikuasai, SkillMapService, susunAkses, topik

### Community 72 - "IO Sembast Database Opener"
Cohesion: 0.25
Nodes (4): bukaDatabase, create, direktori, openDatabase

### Community 73 - "Learning Repository Interface"
Cohesion: 0.25
Nodes (6): LocalNumiRepository, _DataProfilRepository, hapus, muat, NumiRepository, simpan

### Community 74 - "Profile Repository Interface"
Cohesion: 0.25
Nodes (6): LocalProfilRepository, daftar, ProfilRepository, tambah, ubah, untukProfil

### Community 75 - "Unused Landscape Background Asset"
Cohesion: 0.43
Nodes (6): Bright Daytime Pastel Coastal Palette: Pale Sky Cyan, Turquoise Ocean, Cream-Lavender Clouds, Sandy Ochre Cliffs, Emerald Foliage, Coral-Red Accent, Widescreen Symmetrically Framed Horizon with Expansive Open Central Sky Negative Space, numi-landscape.png - Hand-Painted Coastal Lighthouse Seascape Background, Coral-Red and Cream Striped Lighthouse with Glowing Golden Lantern on Right Rocky Island, Warm Storybook Gouache and Soft Brushstroke Painterly Illustration Style, Coastal Seascape: Turquoise Waves, White Sea Foam, Lush Green Headlands, Mossy Sea Rocks, Distant Hazy Islets, and Billowing Cumulus Clouds

### Community 76 - "Fraction Island Background Asset"
Cohesion: 0.48
Nodes (7): Coastal Island Shoreline, Meadow, and Turquoise Sea, Pulau Pecahan (Fraction Island T05) Visual Environment, Pulau Pecahan Background Illustration (pulau-pecahan.png), Hand-Drawn Crayon and Pastel Picture-Book Art Style, Red-Roofed Coastal Lighthouse and Cottage Landmark, Portrait Open-Sky Negative Space Composition for Mobile UI, Foreground Striped Watermelons on Curling Leafy Vines

### Community 77 - "Rainbow Island Background Asset"
Cohesion: 0.43
Nodes (6): Hand-Drawn Pastel Crayon Picture-Book Art Style, Sloping Lime-Green Meadow with Red Five-Petal Flowers, White Daisies, Bushes, and Boulders, Pulau Pelangi (T03) Background Illustration, Red-and-White Striped Lighthouse on Sandy-Cliffed Coastal Islands, Six-Band Pastel Rainbow Arch with Fluffy Lavender-Tinted Clouds, Turquoise Ocean with White Sea-Foam Waves and Mossy Sea Rocks

### Community 78 - "Default Ocean Background Asset"
Cohesion: 0.38
Nodes (6): Coastal Lighthouse and Red-Roofed Cottage, Soft Pastel Wax Crayon Art Style, Samudra Default Ocean Background Illustration, Layered Turquoise Ocean Waves with Foamy Crests, Green Coastal Headlands and Sea Rocks, Expansive Pastel Blue Sky with Crayon Clouds

### Community 79 - "Session Review Widget"
Cohesion: 0.29
Nodes (4): blok, build, PembahasanSesi, _teks

### Community 80 - "Unused Night Background Widget"
Cohesion: 0.29
Nodes (4): build, child, jumlahBintang, LatarMalam

### Community 81 - "Progress Service Unit Tests"
Cohesion: 0.29
Nodes (4): hariIni, log, main, service

### Community 82 - "Retention Path Unit Tests"
Cohesion: 0.29
Nodes (5): data, jalur, lesson, main, tesPada

### Community 83 - "Dart Analyzer Lint Options"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 84 - "Half-Orange Fraction Asset"
Cohesion: 0.53
Nodes (5): One-Half (1/2) Circular Area Fraction Model (Setengah), Jeruk Setengah (1/2 Orange Slice Crayon Illustration), Hand-Drawn Textured Crayon (Krayon) Storybook Art Style, Circular Orange Cross-Section (4 Colored Left Segments, 4 Unfilled Right Segments), Krayon Asset Pack Elementary Fraction Visual Aid

### Community 85 - "Progress Screen Background Asset"
Cohesion: 0.60
Nodes (4): Progres Screen Crayon Coastal Background Illustration, Red-and-White Coastal Headland Lighthouse and Turquoise Bay Strait, Krayon Hand-Drawn Pastel Storybook Art Style, Wooden Pier with Moored Coral-and-Cream Sailboat and Red Pennant

### Community 86 - "Topic Status Chip Widget"
Cohesion: 0.33
Nodes (4): build, ChipStatus, status, StatusTopik

### Community 87 - "Island Lighthouse Decoration Widget"
Cohesion: 0.33
Nodes (4): build, menyala, PulauHias, ukuran

### Community 88 - "Unused Numi Background Widget"
Cohesion: 0.33
Nodes (4): build, child, gelap, LatarNumi

### Community 89 - "Badge Data Model"
Cohesion: 0.33
Nodes (5): id, ikon, Lencana, nama, syarat

### Community 90 - "Riverpod Provider Definitions"
Cohesion: 0.33
Nodes (5): DataBelajar, companionServiceProvider, dataAwalProvider, NumiController, repositoryProvider

### Community 92 - "Diagnostic Engine Unit Tests"
Cohesion: 0.33
Nodes (3): jalankan, main, sesiBaru

### Community 93 - "Krayon Story Panel Asset"
Cohesion: 0.60
Nodes (4): Hand-Drawn Tan Crayon Outer Outline and Dashed Inner Border, Top-Right Dog-Ear Folded Page Corner Accent, Krayon Story Panel Surface (panel-cerita.png), Warm Cream Paper Texture Surface

### Community 94 - "Krayon Coral Feedback Panel"
Cohesion: 0.60
Nodes (4): Soft Coral Horizontal Feedback Panel Surface, Hand-Drawn Crayon Outline and Dashed Inner Border, Top-Right Folded Paper Corner and Subtle Fiber Texture, Panel Koral (Coral Crayon UI Panel Surface)

### Community 96 - "Krayon Neutral Class Card Asset"
Cohesion: 0.67
Nodes (4): Kelas Netral Crayon Card Background (Rounded Pale Sage-Grey Card with Stitched Border and Folded Top-Right Corner), Neutral Class Card UI Container Role (Blank Horizontal Card Template for Kelas Netral), Krayon Hand-Drawn Stitched Paper Card Style (Warm Taupe Crayon Outline, Inset Dashed Stitching, Paper Grain Flecks, Dog-Ear Corner), Neutral Pale Sage-Grey and Warm Taupe Color Palette

### Community 97 - "Krayon Mint Feedback Panel"
Cohesion: 0.83
Nodes (4): Krayon Hand-Drawn Craft Paper Style, Top-Right Folded Paper Corner Accent, panel-mint.png (Krayon Mint Panel Surface), Positive Feedback Mint UI Panel Surface

### Community 98 - "Krayon Secondary Button Asset"
Cohesion: 0.83
Nodes (4): Tombol Putih (White Crayon Button UI Asset), Krayon Hand-Drawn Crayon Outline and Subtle Hatch Texture, Wide Rounded-Rectangle Blank Button Backdrop, Secondary Action Button UI Role (Neutral Off-White Surface)

### Community 99 - "Krayon Primary CTA Button Asset"
Cohesion: 0.67
Nodes (3): Tombol Utama (tombol-utama.png) — Warm Golden-Orange Crayon Primary CTA Button Asset, Krayon Hand-Drawn Visual Style (Golden-Amber Fill, Diagonal Cream Crayon Strokes, Wobbly Ochre-Brown Outline), Primary Call-to-Action (CTA) Button UI Container

### Community 102 - "Krayon Name Input Chrome Asset"
Cohesion: 1.00
Nodes (3): kolom-nama.png — Krayon Name Input Field Chrome, Crayon & Paper-Craft Input Style (Warm Cream Fill, Hand-Drawn Tan-Brown Border, Dashed Inner Stitch, Subtle Hatch Marks, Dog-Ear Top-Right Corner), Name Entry Text Input Container (Kolom Nama UI Role)

## Knowledge Gaps
- **1091 isolated node(s):** `home`, `bilahWali`, `navigatorKey`, `build`, `AppConfig` (+1086 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1247 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **12 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `DataBelajar` connect `Riverpod Provider Definitions` to `Numi Riverpod State Controller`, `Local Profile & Sync Repository`, `Guardian Account App Shell`, `Skill Map & Custom Painters`, `Controller Unit Tests`, `Learning Data Snapshot Model`?**
  _High betweenness centrality (0.011) - this node is a cross-community bridge._
- **What connects `home`, `bilahWali`, `navigatorKey` to the rest of the system?**
  _1091 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Question Generator Engine` be split into smaller, more focused modules?**
  _Cohesion score 0.027777777777777776 - nodes in this community are weakly interconnected._
- **Why does `NumiRepository` connect `Learning Repository Interface` to `Numi Riverpod State Controller`, `Checkpoint State Tests`, `Guardian Account App Shell`?**
  _High betweenness centrality (0.009) - this node is a cross-community bridge._
- **Should `Numi Riverpod State Controller` be split into smaller, more focused modules?**
  _Cohesion score 0.03571428571428571 - nodes in this community are weakly interconnected._
- **Why does `StatusTopik` connect `Topic Status Chip Widget` to `Skill Map & Custom Painters`, `Learning Records Data Models`, `Diagnostic Results Screen`, `Guardian Progress & Topic Sheet`?**
  _High betweenness centrality (0.004) - this node is a cross-community bridge._
- **Should `Quiz Question Display Widgets` be split into smaller, more focused modules?**
  _Cohesion score 0.041666666666666664 - nodes in this community are weakly interconnected._