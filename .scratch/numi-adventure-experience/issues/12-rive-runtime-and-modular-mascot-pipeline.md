# Evaluasi Runtime Rive Flutter & Pipeline Karakter Modular Numi (`.riv` + State Machine + Data Binding)

Type: research
Status: resolved

## Question

Setelah keputusan pivot dari real-time 3D ke **Rive 2D/2.5D Interaktif (`.riv`)** pada Tiket 06, bagaimana pemilihan versi runtime `rive` Flutter, konfigurasi platform Android API 26 (RAM 2 GB) + Web **100% offline-first**, dan alur produksi aset modular `Numi` + `Pijar` (`Lemari Petualang`: `Set Pakaian` & `Aksesoris Pulau`) yang paling ringan dan berkelanjutan untuk tim kecil?

Pertanyaan spesifik yang harus dijawab dengan sumber primer (`rive.app/docs`, `pub.dev/packages/rive`, `github.com/rive-app/rive-flutter`, dan konfigurasi `app/`):
1. **Runtime & Kompatibilitas Toolchain:** Versi `rive` & `rive_native` stabil terbaru vs Flutter 3.47 (Dart 3.13.4), AGP/Gradle di `app/android/`, Android `minSdk` 26 RAM 2 GB (`Factory.flutter` vs `Factory.rive`), serta dampak ukuran APK (`.so` ABI arm64-v8a / armeabi-v7a).
2. **Syarat 100% Offline-First di Web & Android (`NFR-006`):** Bagaimana membundel file WASM Rive Web secara lokal (tanpa CDN eksternal) serta pengelolaan memori/WebGL context (`dispose()`) agar lolos navigasi berulang.
3. **Arsitektur Rig Modular `Numi` & `Pijar` di Rive Editor:** Perbandingan pendekatan pembuatan aset (Vector murni vs Raster PNG + Mesh/Bone Deformation), struktur State Machine untuk 7 emosi (`idle`, `senang`, `berpikir`, `semangat`, `sedih`, `mengantuk`, `bangga`) + kedip otomatis + bicara + ketuk, serta mekanisme pertukaran `Set Pakaian` dan 3 slot `Aksesoris Pulau` (kepala, punggung, pinggang/lentera `Pijar`) memakai **Data Binding (ViewModels / Image Properties / Enum)** vs **Solo Layers / Nested Artboards**.
4. **Kontrak Seam Dart (`NumiMascotStage`):** Menjaga agar kontrak publik yang sudah dipakai di prototipe & desain layar (`EkspresiMaskot`, `NumiWardrobeState`, callback ketuk) tinggal dipasang di atas adapter Rive tanpa mengubah layar fitur.

## Answer

Laporan lengkap berbasis sumber primer tersimpan di [research/12-rive-runtime-and-modular-mascot-pipeline.md](../research/12-rive-runtime-and-modular-mascot-pipeline.md).

Ringkasan keputusan teknis yang dikunci untuk Tiket 13 (prototipe) dan fase produksi:
1. **Runtime:** Pakai **`rive: ^0.14.11`** (`rive_native: ^0.1.11`, min Flutter 3.28.0 — cocok dengan Flutter 3.47 / Dart `^3.13.4` / AGP `9.1.0` / `minSdk = 26`). Inisialisasi wajib `await RiveNative.init()`, pemuatan via `FileLoader.fromAsset` + `RiveWidgetBuilder` + `DataBind.auto()`.
2. **Keamanan Android API 26 RAM 2 GB:** Tetapkan **`Factory.flutter`** sebagai renderer default Android untuk menghindari risiko crash konteks EGL/OpenGL ES (`EGL_BAD_CONFIG` / `SIGSEGV`) dan *black-frame on resume* yang dilaporkan pada `Factory.rive` di GPU lama (dengan aturan authoring: hindari *Vector Feathering* di Rive Editor), serta sediakan toggle uji `Factory.flutter` vs `Factory.rive` di prototipe Tiket 13.
3. **100% Offline-First di Web (`NFR-006`):** Ekstrak folder `wasm/` + `wasm_compatibility/` dari `@rive-app/flutter-native-wasm` ke `app/web/rive/` dan build Web dengan `--dart-define=RIVE_NATIVE_WASM_HOST=.../` agar nol request ke CDN eksternal.
4. **Pipeline Karakter Modular `Numi` + `Pijar`:** 1 file `numi_mascot.riv` dengan 10–12 tulang 2D (*Hybrid Raster PNG + Mesh/Bones* atau *Vector Murni* tanpa *feathering*), 1 State Machine 4 layer paralel (`Layer_BodyAndFace` 7 emosi, `Layer_AutoBlink`, `Layer_Interaction` ketuk+bicara, `Layer_Pijar`), terikat ke `NumiViewModel` (Data Binding). Gunakan **Solo Containers** untuk *vertical slice* awal dan **Data Binding Images** (`ViewModelInstanceAssetImage` + `factory.decodeImage`) untuk skala 12 `Pulau` sehingga tambah `Set Pakaian` / `Aksesoris Pulau` cukup tambah 1 PNG/WebP tanpa re-export `.riv`.
5. **Anggaran Ukuran APK:** Biner `rive_native` ~2,5–3 MB/ABI + aset `.riv` & kostum ~2–4 MB → total **~4,5–7 MB/ABI** (sangat lega di bawah target 80–100 MB).
6. **Seam Dart:** Tetap bungkus `RiveNumiAdapter` di balik *seam* `NumiMascotStage` sehingga seluruh layar fitur tidak mengenal `package:rive` secara langsung.
