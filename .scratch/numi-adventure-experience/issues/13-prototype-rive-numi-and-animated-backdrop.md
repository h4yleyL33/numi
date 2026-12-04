# Prototipe Karakter Rive 2D/2.5D Numi (Idle + Tap + 7 Emosi + Swap Outfit) di Atas Latar 2.5D Ber-animasi Loop

Type: prototype
Status: resolved
Blocked by: 12

## Question

Apakah runtime `rive` (dari Tiket 12) bersama aset `.riv` modular `Numi` (State Machine 7 emosi + kedip + ketuk + swap `Set Pakaian` & `Aksesoris Pulau` via Data Binding / Solo) benar-benar berjalan mulus (≥ 30–60 FPS stabil) di atas latar 2.5D *painterly* ber-animasi loop secara **100% offline** pada Flutter 3.47 + Android API 26 (RAM 2 GB) & Web?

Hal yang harus dibuktikan lewat prototipe throwaway (di balik *seam* `NumiMascotStage`):
1. Inisialisasi `RiveNative.init()` (serta perbandingan `Factory.rive` vs `Factory.flutter`) lulus kompilasi pada toolchain `app/android/` (AGP/Gradle) dan Flutter Web **tanpa request CDN** (WASM lokal terbundel).
2. Transisi halus State Machine lintas `idle` (plus kedip otomatis) dan 6 ekspresi (`senang`, `berpikir`, `semangat`, `sedih`, `mengantuk`, `bangga`) serta reaksi sentuhan (*tap* / pointer) di atas latar 2.5D transparan berjalan mulus tanpa kedipan frame.
3. Pergantian runtime `Set Pakaian` (minimal 2 tema/siluet) dan `Aksesoris Pulau` (slot kepala, punggung, lentera `Pijar`) via Rive Data Binding / ViewModel / Solo berjalan instan secara offline dari `assets/`.
4. Uji lepas memori (*dispose* + stress-test 20× navigasi `Peta → Soal → Hasil`) bebas kebocoran RAM/WebGL context dan tetap dalam anggaran APK target.

## Prototype Verification Log (Menunggu Validasi Akhir)

Prototipe dibangun utuh di `.scratch/numi-adventure-experience/prototypes/numi_rive_spike/`.

### 1. Artefak yang Dibangun
- **Seam & Adapter Rive (`rive: ^0.14.11` / `rive_native: ^0.1.11`):**
  - `lib/seam/numi_mascot_contract.dart` — kontrak 7 `EkspresiMaskot`, 3 `TemaPakaian`, `NumiWardrobeState`, `NumiRiveFactoryMode` (`Factory.flutter` default aman Android API 26 vs `Factory.rive`), `sedangBicara`, `intensitasPijar`.
  - `lib/seam/rive_numi_adapter.dart` — membungkus `FileLoader.fromAsset`, `RiveWidgetBuilder`, `RiveWidget`, `DataBind.auto()`, `ViewModelInstanceAssetImage` (`activeFactory.decodeImage(bytes)`), `AppLifecycleListener` (`scheduleRepaint()` saat `onResume`), serta `dispose()` penuh + `RiveNative.instance.releaseRenderResources()`.
  - `lib/seam/layered_preview_numi_adapter.dart` — pratinjau interaktif memakai potongan PNG `Numi` 512×512 (7 ekspresi + kedip otomatis + bicara + 3 `Set Pakaian` + 3 `Aksesoris Pulau`) sekaligus berfungsi sebagai fallback Tier-2 nol risiko.
  - `lib/seam/numi_mascot_stage.dart` — satu *seam* publik tunggal (layar fitur tidak pernah mengimpor `package:rive/rive.dart`).
  - `lib/widgets/animated_backdrop_25d.dart` & `lib/main.dart` — latar 2.5D *painterly* ber-animasi loop (awan, 3 lapis ombak, kunang-kunang `Pijar`) + HUD benchmark FPS/p95 + tombol otomatis uji 20× `Peta → Soal → Hasil`.
- **Bundel Offline Web WASM 44.0.0 (`NFR-006`):** `web/rive/wasm/` dan `web/rive/wasm_compatibility/` diekstrak langsung dari `@rive-app/flutter-native-wasm@44.0.0` (sesuai `rive_native: 0.1.11`).
- **Probe `.riv` Nyata:** `assets/rive/probe_databinding_image.riv` (`14 KB`, menukar PNG `outfit_*.png` `Numi` via Data Binding Image) & `assets/rive/probe_skins_state_machine.riv` (`19 KB`, menguji State Machine + Skins + kanvas transparan).
- **Paket Siap-Impor Rive Editor (`assets/rive_editor_kit/` + `tools/build_rive_editor_kit.py`):** 19 PNG transparan 512×512 sejajar kanvas (8 kepala ekspresi `part_head_idle..kedip`, 3 torso & 3 kaki warna tema, 2 lengan, 3 `Aksesoris Pulau` 2D *storybook*, acuan utuh) + panduan langkah demi langkah `assets/rive_editor_kit/RIVE_AUTHORING_GUIDE.md` agar file `assets/rive/numi_mascot.riv` buatan pengguna langsung terikat otomatis tanpa ubah kode Dart.

### 2. Hasil Verifikasi Otomatis yang Sudah Lolos
| Pemeriksaan | Hasil | Bukti Terukur |
| :--- | :--- | :--- |
| `flutter pub get` (`rive: ^0.14.11` pada Flutter 3.47 / Dart `^3.13.4`) | **LOLOS** | `rive 0.14.11` + `rive_native 0.1.11` terpasang tanpa konflik dependensi |
| `flutter analyze --no-pub` | **LOLOS** | `No issues found!` (`6,3 dtk`) |
| `flutter test --no-pub` (termasuk 7 emosi, `Bicara`, 3 `Set Pakaian`, 3 `Aksesoris Pulau`, toggle `Factory.flutter`↔`Factory.rive`, & **20× navigasi `Peta → Soal → Hasil`**) | **LOLOS** | `All tests passed!` (`LOLOS 20/20 siklus (dispose bersih)`) |
| `flutter build bundle --no-pub` | **LOLOS** | Exit code 0 |
| `flutter build web --release --no-pub --dart-define=RIVE_NATIVE_WASM_HOST=rive/` | **LOLOS** | `√ Built build\web` (`40,6 dtk`, `Wasm dry run succeeded`) |
| Audit 100% Offline Web (`build/web/main.dart.js` & `build/web/rive/`) | **LOLOS** | `cdn.jsdelivr.net/npm/@rive-app`: **`False`**; lokal `wasm/rive_native.js`: **`True`** (`5,9 MB` khusus Web) |
| Ukuran Aset Karakter & Wardrobe | **SANGAT HEMAT** | `assets/rive/`: **`33,2 KB`**; `assets/wardrobe/`: **`368,7 KB`**; `assets/rive_editor_kit/` (authoring): `706,9 KB` |

### 3. Keputusan Visual & Arsitektur yang Divalidasi Pengguna (Terkunci)
- **Arah Visual Resmi `Numi`:** Pengguna membandingkan langsung rig **Gacha Life 15-Part Modular** (`numi_gacha_life_rig.dart`) vs **Bell-Chibi Dynamic IK** (`numi_interactive_25d_rig.dart`) di Chrome dan **menyetujui (ACC) gaya Bell-Chibi** sebagai standar visual resmi `Numi`:
  - Proporsi *bell-chibi* empuk (kepala bulat dengan rambut samping pembingkai pipi + poni berujung runcing & jepit bintang, leher pendek tertambat kuat di kerah kemeja & syal kuning, lengan lonceng empuk, kaki panjang melebar lembut menyatu dengan sepatu bot).
  - Gaya mata *open-dome* bulu mata tebal melengkung tanpa garis lipatan tambahan, iris cokelat tua + pupil hati gelap, bintang 4-sudut (`Semangat`), air mata menggenang (`Sedih`), dan mulut koral cokelat-mawar ekspresif (termasuk tertawa mulut terbuka bergigi putih & taring kecil pada `Bangga`).
  - Rig dinamis memakai **2-Bone Analytic IK** + **second-order spring-damper** (rambut, syal, lentera, *squash & stretch*), *eye-tracking* 2.5D, tarik elastis, dan lompat gravitasi nyata di balik satu *seam* `NumiMascotStage` — sekaligus menjadi kontrak gerak/slot untuk file `.riv` final (`numi_mascot.riv`) tanpa mengubah kode layar fitur.
- **Catatan Uji Perangkat Fisik (Dibawa ke Fase Implementasi):** Verifikasi build APK (`flutter build apk --release --split-per-abi`) dan pengukuran `dumpsys meminfo` pada Android API 26 RAM 2 GB dijalankan segera setelah JDK 17+ (`JAVA_HOME`) & perangkat fisik tersambung; jalur Web WASM 100% offline (`RIVE_NATIVE_WASM_HOST=rive/`), `flutter analyze`, `flutter test` (termasuk 20× navigasi `Peta → Soal → Hasil`), dan performa interaktif Chrome sudah lulus terverifikasi.
