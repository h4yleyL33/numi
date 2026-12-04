# Evaluasi Runtime 3D Flutter untuk Karakter `.glb` Modular di Android API 26 RAM 2 GB & Web

Type: research
Status: resolved

## Question

Runtime 3D Flutter mana (`thermion_flutter`, `flutter_scene`, `flutter_3d_controller`, `model_viewer_plus`, atau alternatif native lain) yang paling layak untuk menampilkan `Numi` sebagai karakter `.glb` low-poly modular di Flutter 3.47 / Dart 3.13?

Fokus investigasi terhadap sumber primer (dokumentasi resmi, `pub.dev`, repo sumber):
1. Kompatibilitas dengan Flutter 3.47 / Dart 3.13, Android minSdk 26 (RAM 2 GB), dan Flutter Web.
2. Kemampuan bekerja **100% offline** dari Flutter bundled assets tanpa dependensi CDN/internet.
3. Dukungan **skeletal animation** (`idle` loop + transisi/blending 6 state `EkspresiMaskot`) dan **interaksi sentuh** (tap reaction).
4. Dukungan **modularitas runtime** untuk `Lemari Petualang`: menyembunyikan/menampilkan child mesh/node di dalam `.glb` (untuk `Set Pakaian` & 3 *attachment sockets* `Aksesoris Pulau`) serta *runtime texture swap* (untuk UV-swap wajah & varian warna pakaian).
5. Dampak terhadap ukuran APK (binary native `.so` / WASM), penggunaan RAM/GPU, serta risiko build Gradle/Impeller/KGP pada stack `app/pubspec.yaml` saat ini.

## Answer

- **Rekomendasi Utama:** **`flutter_scene` (`^0.24.6`)** (berbasis `flutter_gpu` + Impeller untuk native dan backend WebGL2 bawaan untuk Web).
  - Satu-satunya runtime yang serentak memenuhi seluruh syarat `Numi` dan `Lemari Petualang` secara *native*: 100% offline (`.fsceneb` build-time atau `Node.fromGlbAsset`), animasi skeletal + *weighted blending* (`AnimationPlayer`), triangle raycast (`scene.raycast`), toggle `node.visible` & attachment bone socket (`head_socket`/`back_socket`/`waist_socket`), runtime `baseColorTexture` swap & UV-offset ekspresi wajah (`baseColorTextureTransform`), latar transparan langsung di Flutter `Canvas` (`scene.skybox = null`), ukuran APK minimal (~1–3 MB, 0 byte `.so` C++), nol konflik dengan `AGP 9.1.0` / `Gradle 9.3.1` / `KGP 2.4.0`, serta Web tanpa `COOP`/`COEP` (aman bagi `google_sign_in` / `firebase_auth` popup).
- **Syarat Validasi di Tiket 06:** Wajib benchmark FPS dan stabilitas memori pada jalur fallback **Impeller OpenGL ES** untuk Android API 26 RAM 2 GB (`bdero/flutter_scene#484`) memakai **`UnlitMaterial`** (atau PBR tanpa bayangan dinamis) dan penyetelan `Scene.renderScale`, serta membungkus runtime di balik satu adapter/seam Dart.
- **Fallback Tier-1 (Native):** **`thermion_flutter` (`^0.7.0`, Filament `1.77.2`)** jika OpenGL ES pada `flutter_scene` gagal mencapai ≥ 30 FPS di API 26 — dengan catatan tambahan ukuran `.so` per ABI dan konflik `COOP: same-origin` Web WASM terhadap `signInWithPopup` Google Sign-In.
- **Fallback Tier-2 (Ultra-Low-End):** Degradasi anggun ke 2.5D layered sprite/rig untuk GPU API 26 yang gagal di kedua engine 3D.
- **Ditolak:** `flutter_3d_controller`, `model_viewer_plus`, dan `o3d` (WebView `SandboxedProcessService` boros RAM native di API 26, `<model-viewer>` tidak membuka API publik hide/show node & bone socket, wajib `usesCleartextTraffic="true"`, plus `flutter_inappwebview <= 6.1.5` gagal di AGP 9.1); `three_js` + `flutter_angle` (ANGLE butuh `minSdk 28` & sedang ditinggalkan menuju Impeller).

Laporan lengkap beserta tabel perbandingan, analisis, risiko prototipe, dan sitasi sumber primer tersedia di [../research/01-flutter-3d-runtime.md](../research/01-flutter-3d-runtime.md).
