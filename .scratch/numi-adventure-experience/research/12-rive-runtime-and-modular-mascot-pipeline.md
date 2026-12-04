# Riset Runtime Rive Flutter & Pipeline Karakter Modular `Numi` (`.riv` + State Machine + Data Binding)

> Artefak riset untuk [Evaluasi Runtime Rive Flutter & Pipeline Karakter Modular Numi (`.riv` + State Machine + Data Binding)](../issues/12-rive-runtime-and-modular-mascot-pipeline.md) — pengganti jalur 3D pasca-pivot pada Tiket 06.

## Ringkasan Keputusan

- **Paket & Versi Utama:** `rive: ^0.14.11` (menarik `rive_native: ^0.1.11` berbasis core C++ secara otomatis; syarat minimum Flutter 3.28.0 — kompatibel penuh dengan repo `app/` yang memakai Flutter 3.47 / Dart `^3.13.4`, Android `minSdk = 26`, AGP `9.1.0`, Kotlin `2.4.0`).
- **Renderer Default (Kritis untuk Android API 26 RAM 2 GB):** Gunakan **`Factory.flutter`** sebagai default di Android (dan uji perbandingan `Factory.rive` di prototipe Tiket 13) untuk menghindari risiko crash konteks EGL/OpenGL ES (`EGL_BAD_CONFIG` / `SIGSEGV`) serta *black-frame on resume* yang tercatat di `rive-flutter` pada GPU Android lama. Konsekuensi authoring: **hindari efek *Vector Feathering*** di Rive Editor agar visual 100% identik di `Factory.flutter`.
- **100% Offline-First di Web (`NFR-006`):** Wajib *self-host* folder `wasm/` dan `wasm_compatibility/` dari paket `@rive-app/flutter-native-wasm` ke dalam `app/web/` dan build dengan `--dart-define=RIVE_NATIVE_WASM_HOST=...` (dengan *trailing slash* `/`) agar runtime tidak memanggil CDN jsDelivr.
- **Arsitektur Karakter Modular `Numi` + `Pijar`:** 1 file `numi_mascot.riv` (~200 KB–1 MB) dengan 1 *State Machine* 4 layer paralel (`Layer_BodyPose`, `Layer_Blink`, `Layer_TapTalk`, `Layer_Pijar`), terikat ke **Rive Data Binding (`ViewModelInstance`)**, serta mendukung **Solo Layers** (untuk *vertical slice* awal) + **Data Binding Images (`ViewModelInstanceAssetImage` via `factory.decodeImage`)** agar penambahan `Set Pakaian` & 3 slot `Aksesoris Pulau` lintas 12 `Pulau` cukup menaruh PNG/WebP baru di `assets/` tanpa re-export `.riv`.
- **Dampak Ukuran APK:** Overhead biner `rive_native` hanya **~2,5–3 MB per ABI** (`arm64-v8a` / `armeabi-v7a` via AAB atau `--split-per-abi`; ~10–12 MB pada universal APK), ditambah total aset `.riv` + kostum 2D **~2–4 MB** — total **~4,5–7 MB per ABI**, sangat lega di bawah batas 80–100 MB.

---

## 1. Evaluasi Runtime `rive ^0.14.11` & Kompatibilitas Toolchain `app/`

### Kondisi Repo Lokal (`app/`)
Berdasarkan inspeksi langsung berkas repo:
- `app/pubspec.yaml`: Dart SDK `^3.13.4` (Flutter 3.47).
- `app/android/app/build.gradle.kts`: `minSdk = 26`, `JavaVersion.VERSION_17`, `JvmTarget.JVM_17`.
- `app/android/settings.gradle.kts`: AGP `com.android.application` `9.1.0`, Kotlin `2.4.0`, `google-services` `4.4.4`.

### Fakta Sumber Primer `rive ^0.14.11` (`rive_native: ^0.1.11`)
1. **Arsitektur Modern (0.14+):** Mulai `0.14.0`, Rive menggantikan runtime Dart lama (`rive_common` dihapus) dengan core C++ `rive_native`, widget baru `RiveWidget` + `RiveWidgetBuilder`, pemuat berkas `FileLoader.fromAsset`, inisialisasi wajib `await RiveNative.init()`, serta dukungan penuh **Data Binding (`ViewModelInstance`)** (*sumber: [pub.dev/packages/rive/changelog](https://pub.dev/packages/rive/changelog), [rive.app/docs/runtimes/flutter](https://rive.app/docs/runtimes/flutter)*).
2. **Syarat Minimum & Fitur 0.14.11:** Membutuhkan Flutter ≥ 3.28.0 (sudah terpenuhi oleh Flutter 3.47); `0.14.11` menambahkan `RenderResolution` (`display()`, `layout()`, `fixed()`), pembatasan ukuran tekstur maks. 4.096 px per sumbu, *WebGL context reuse pool* terbatas untuk mencegah habisnya konteks WebGL di browser, serta `RiveNative.instance.releaseRenderResources()` untuk membersihkan sumber daya render saat halaman ditutup (*sumber: [pub.dev/packages/rive/changelog](https://pub.dev/packages/rive/changelog)*).
3. **`Factory.flutter` vs `Factory.rive` di Android API 26 (RAM 2 GB):**
   - `Factory.rive` menjalankan Rive Renderer langsung melalui konteks EGL/OpenGL ES C++ (`rive_native_android.cpp`). Di pelacak isu resmi `rive-app/rive-flutter`, tercatat laporan crash `EGL_BAD_CONFIG` / `SIGSEGV`, layar hitam setelah *background→resume*, potensi ANR kompilasi shader di perangkat rendah, dan pertumbuhan *file descriptor* saat widget dibiarkan lama (*sumber: [github.com/rive-app/rive-flutter/issues](https://github.com/rive-app/rive-flutter/issues)*).
   - `Factory.flutter` merender lewat *pipeline* kanvas Flutter sendiri (Skia/Impeller), melewati jalur konteks EGL kustom tersebut, tetap mendukung **kanvas transparan** di atas latar 2.5D Flutter, **Bones + Mesh Deformation**, **Raster Images**, **State Machine**, **Solos**, dan **Data Binding Images** (`Factory.flutter.decodeImage`). Fitur yang tidak aktif di `Factory.flutter` hanya fitur eksklusif Rive Renderer seperti *Vector Feathering* (*sumber: [rive.app/docs/runtimes/flutter](https://rive.app/docs/runtimes/flutter), [pub.dev/packages/rive](https://pub.dev/packages/rive)*).
   - **Keputusan:** Pilih **`Factory.flutter` sebagai default aman** pada Android API 26 RAM 2 GB, sediakan tombol uji `Factory.flutter` vs `Factory.rive` pada prototipe Tiket 13, dan tambahkan *guard* `AppLifecycleListener` untuk `scheduleRepaint()` saat `AppLifecycleState.resumed`.
4. **Dampak Ukuran APK & AAB:**
   - Biner native `rive_native` berkisar **~2,5–3 MB per ABI** (`arm64-v8a`, `armeabi-v7a`) atau **~10–12 MB** bila dibungkus seluruh ABI dalam satu universal APK. Dengan distribusi `.aab` atau `flutter build apk --split-per-abi`, tambahan bobot pengguna nyata tetap ~3 MB (*sumber: [github.com/rive-app/rive-flutter](https://github.com/rive-app/rive-flutter), [rive.app/docs](https://rive.app/docs)*).
   - Karena `minSdk = 26` (≥ 23), AGP mengemas `.so` tanpa kompresi (`extractNativeLibs="false"`), sehingga ukuran mentah universal APK tampak lebih besar meski hemat ruang setelah instalasi — tetap sangat aman dalam pagu ~80–100 MB.

---

## 2. Konfigurasi 100% Offline-First untuk Flutter Web & Android (`NFR-006`)

Secara bawaan, `rive_native` pada Flutter Web mengunduh `rive_native.js` dan biner `.wasm` dari CDN publik (jsDelivr). Untuk memenuhi batas keras **100% offline-first & tanpa panggilan jaringan eksternal**:

1. **Bundel WASM Lokal:** Ekstrak folder `wasm/` dan `wasm_compatibility/` dari paket npm `@rive-app/flutter-native-wasm` (versi selaras dengan `rive_native: ^0.1.11`) ke direktori `app/web/rive/` (`app/web/rive/wasm/` dan `app/web/rive/wasm_compatibility/`) (*sumber: [rive.app/docs/runtimes/flutter/web](https://rive.app/docs/runtimes/flutter)*).
2. **Override Host saat Build Web:** Selalu kompilasi Web dengan `--dart-define=RIVE_NATIVE_WASM_HOST=<origin-atau-path-lokal>/` (wajib berakhiran `/`).
3. **Bundel CanvasKit & Font Lokal:** Pastikan `app/web/index.html` memakai CanvasKit lokal jika offline penuh dan seluruh font (`Mali`, `Cabin Sketch`) tetap dibundel via `app/pubspec.yaml` (sudah terpenuhi).
4. **Disposisi Memori:** Setiap pemakaian `FileLoader` dan `RiveWidgetController` wajib memanggil `.dispose()` pada `State.dispose()`, dan prototipe Tiket 13 wajib memverifikasi 20× navigasi `Peta → Soal → Hasil` menggunakan `RiveNative.debugRenderTextureLogging` (Web) dan `dumpsys meminfo` (Android).

---

## 3. Arsitektur Rig Karakter Modular `Numi` + `Pijar` di Rive Editor

### A. Gaya Aset: Vector Murni vs Hybrid Raster PNG + Mesh/Bones
| Pendekatan di Rive Editor | Kelebihan untuk Tim Kecil | Kekurangan | Rekomendasi |
| :--- | :--- | :--- | :--- |
| **Vector Murni (gaya Duolingo)** | File `.riv` sangat kecil (~150–300 KB), tajam di semua resolusi, ganti warna tema baju bisa langsung lewat *Data Binding Color* | Butuh menggambar ulang bentuk vektor di Rive Editor (kurang terasa tekstur kuas/kertas kecuali pakai gradien lembut) | Sangat cocok jika ingin tampilan bersih vektor & super cepat ubah warna |
| **Hybrid Raster PNG/PSD + Bones & Mesh** *(disarankan bila ingin gaya ilustrasi *storybook* / [numi-turnaround-v1.jpg](../assets/numi-turnaround-v1.jpg))* | Bisa menggambar/men-generate 8–10 bagian tubuh 2D PNG transparan (*painterly/krayon*), import ke Rive Editor, pasang **Bones + Mesh Deformation** -> langsung lentur & hidup; tambah baju baru cukup 1 PNG transparan! | Ukuran file sedikit lebih besar (~400 KB–1,2 MB untuk rig dasar), resolusi PNG harus konsisten (mis. basis 512–768 px) | **Direkomendasikan** untuk menjaga hangatnya estetika *cozy storybook* Numi sambil mempermudah produksi 12 `Set Pakaian` |

> **Aturan Keras Authoring untuk `Factory.flutter`:** Jangan aktifkan *Vector Feathering* (blur vektor khusus Rive Renderer) pada artboard `Numi` agar tampilan 100% konsisten di Android API 26.

### B. Hierarki Tulang 2D Sederhana (10–12 Bones — Jauh Lebih Ringan dari 3D!)
- `root` → `hips` → `torso` → `neck` → `head` (anak: `slot_topi`, `wajah_ekspresi`, `rambut_belakang`)
- Dari `torso`: `arm_L_upper` → `arm_L_lower`, `arm_R_upper` → `arm_R_lower`, `slot_ransel` (di belakang `torso`), `slot_baju` (diikat ke `torso` + bahu via mesh)
- Dari `hips`: `leg_L`, `leg_R`, `slot_lentera` (mengayun lembut, berisi nested artboard/grup `Pijar`)

### C. Struktur State Machine `NumiStateMachine` (4 Layer Paralel)
1. **`Layer_BodyAndFace`:** 7 state sesuai kontrak `EkspresiMaskot` (`idle`, `senang`, `berpikir`, `semangat`, `sedih`, `mengantuk`, `bangga`) dengan transisi *mix/blend* `150–250 ms` yang dikendalikan oleh properti ViewModel **`ekspresi`** (`Enum` atau `Number` `0..6`).
2. **`Layer_AutoBlink`:** Loop kedip alami tiap ~2,5–4 detik di atas pose mana pun (otomatis di-override/dijeda saat `sedih` atau `mengantuk` memakai kelopak sayu).
3. **`Layer_Interaction`:**
   - Trigger **`ketuk`** (*tap*): memicu animasi pantulan ceria + kilau `Pijar` (~0,6 detik) lalu kembali mulus ke state sebelumnya.
   - Boolean **`sedangBicara`**: menggerakkan mulut ringan (*loop* bicara ramah anak) saat klip Ogg `Intro Pulau` atau suara soal sedang diputar.
4. **`Layer_Pijar`:** Number **`intensitasPijar`** (`0.0..1.0`) yang mengendalikan skala cahaya, opasitas pendar emas, dan kecepatan melayang kunang-kunang `Pijar` (selaras dengan kontrak `IntroPulauSpec.intensitasPijar` pada Tiket 05).

### D. Kontrak Modular `Lemari Petualang` (`Set Pakaian` & `Aksesoris Pulau`)
Menggabungkan 2 fitur native Rive (`rive ^0.14.11` + Rive Editor):
1. **Tahap *Vertical Slice* (2–3 Pulau awal):** Gunakan **Solo Containers** (`solo_set_pakaian`, `solo_topi`, `solo_ransel`, `solo_lentera`) terikat ke properti enum/angka di `NumiViewModel` — pergantian instan 0 ms, nol beban *decoding*, sangat mudah diuji di Rive Editor.
2. **Skala Penuh 12 `Pulau` (tanpa membengkakkan `.riv`):** Gunakan **Data Binding Images (`ViewModelInstanceAssetImage`)** yang mengikat slot gambar (`bajuImage`, `topiImage`, `ranselImage`, `lenteraImage`) langsung pada tulang karakter. Di Dart, cukup baca PNG/WebP dari `rootBundle.load(...)`, decode lewat `await riveFactory.decodeImage(bytes)`, lalu tetapkan ke `imageProp.value = renderImage` (*sumber: [rive.app/docs/runtimes/data-binding](https://rive.app/docs/runtimes/data-binding), contoh resmi `databinding_images.dart` di [github.com/rive-app/rive-flutter](https://github.com/rive-app/rive-flutter)*).
   - **Keuntungan utama:** Menambah `Set Pakaian` atau `Aksesoris Pulau` baru cukup membuat 1 gambar 2D PNG/WebP transparan sejajar templat kanvas — **tidak perlu membuka ulang/re-export file `.riv`**!

---

## 4. Kontrak *Seam* Dart (`NumiMascotStage`) — Tetap Utuh 100%

Kontrak *seam* yang sudah dibuat di prototipe sebelumnya tetap dapat dipertahankan hampir tanpa perubahan pada seluruh layar fitur (`Peta`, `Intro Pulau`, `Kenalan`, `Lesson`, `Lemari Petualang`):

```dart
// Pemetaan 1-ke-1 ke ViewModel `NumiViewModel` di dalam numi_mascot.riv:
// - Enum/Number `ekspresi`: idle | senang | berpikir | semangat | sedih | mengantuk | bangga
// - Trigger `ketuk`: dipicu saat tap widget / Rive Listener
// - Boolean `sedangBicara`: sinkron dengan audio Intro Pulau / TTS
// - Number `intensitasPijar`: 0.0..1.0
// - Enum/Image `setPakaian`, `aksesorisKepala`, `aksesorisPunggung`, `aksesorisPinggang`
```

Dengan membungkus `RiveWidgetBuilder` + `FileLoader.fromAsset` + `DataBind.auto()` di balik `RiveNumiAdapter` di belakang `NumiMascotStage`, layar fitur tidak pernah mengimpor `package:rive/rive.dart` secara langsung dan fallback ke 2.5D Flutter layered tetap aman bila diperlukan.

---

## Sumber Primer

1. Rive Flutter Package & Changelog (`0.14.0`–`0.14.11`, `rive_native` `0.1.11`, `RenderResolution`, `releaseRenderResources`): https://pub.dev/packages/rive/changelog
2. Rive Native Flutter Companion Package (`rive_native`): https://pub.dev/packages/rive_native
3. Dokumentasi Resmi Rive Flutter Runtime (`RiveNative.init()`, `Factory.rive` vs `Factory.flutter`, `FileLoader`, `RiveWidgetBuilder`, `DataBind`): https://rive.app/docs/runtimes/flutter
4. Dokumentasi Resmi Rive Data Binding & Runtime Image Swapping (`ViewModelInstance`, `ViewModelInstanceAssetImage`, `decodeImage`): https://rive.app/docs/runtimes/data-binding & contoh resmi `databinding_images.dart` pada https://github.com/rive-app/rive-flutter
5. Dokumentasi Resmi Self-Hosting WASM Web (`@rive-app/flutter-native-wasm`, `RIVE_NATIVE_WASM_HOST`): https://rive.app/docs/runtimes/flutter
6. Dokumentasi Resmi Rive Editor (Solos, Raster Images, Meshes & Bones): https://rive.app/docs/editor
7. Pelacak Isu Resmi `rive-app/rive-flutter` (isu `Factory.rive` EGL/OpenGL ES Android & *workaround* `Factory.flutter` + `scheduleRepaint` saat resume): https://github.com/rive-app/rive-flutter/issues
8. Konfigurasi lokal repo: [app/pubspec.yaml](../../../app/pubspec.yaml), [app/android/app/build.gradle.kts](../../../app/android/app/build.gradle.kts), [app/android/settings.gradle.kts](../../../app/android/settings.gradle.kts), [app/web/index.html](../../../app/web/index.html).
