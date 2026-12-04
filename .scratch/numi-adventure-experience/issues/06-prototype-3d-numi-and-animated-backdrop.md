# Prototipe Karakter 3D Numi (Idle + Tap + Swap Outfit) di Atas Latar 2.5D Ber-animasi Loop

Type: prototype
Status: resolved
Blocked by: 01, 03

## Question

Apakah kandidat runtime 3D terpilih (dari Tiket 01) bersama dummy `.glb` low-poly modular ber-socket (mengikuti spesifikasi Tiket 03) benar-benar mampu berjalan lancar di atas latar 2.5D *painterly* ber-animasi loop pada target Flutter 3.47 + Android API 26 (RAM 2 GB) & Web?

Hal yang harus dibuktikan lewat prototipe throwaway:
1. Animasi `idle` loop berjalan mulus (≥ 30 FPS stabil) dengan latar 2.5D parallax/gelombang bergerak tanpa lag sentuhan — **wajib uji secara eksplisit di bawah backend Impeller OpenGL ES (`ImpellerBackend=opengles`) pada Android API 26 RAM 2 GB** memakai `UnlitMaterial` (baked AO painterly, tanpa shadow map) dan uji `Scene.renderScale` (0.65–1.0).
2. Reaksi ketuk (`tap` via `scene.raycast`) dan pergantian/blending minimal 3 state animasi (`senang`, `berpikir`, `bangga`) serta UV-swap atlas wajah 512×512 (`baseColorTextureTransform`) berlangsung halus tanpa kedipan frame.
3. Toggle minimal 2 `Set Pakaian` (`node.visible` / `baseColorTexture` swap) dan 2 `Aksesoris Pulau` di `head_socket`/`back_socket`/`waist_socket` (`socketNode.add`) bekerja instan secara offline, format kompilasi `.fsceneb` vs `Node.fromGlbAsset` + `dart run flutter_scene:init` lulus pada toolchain AGP 9.1 / Gradle 9.3 / KGP 2.4, dan `Scene.dispose()` lolos stress-test 20× navigasi `Peta → Soal → Hasil` tanpa kebocoran memori (`dumpsys meminfo`).
4. Bungkus renderer 3D di balik satu *seam* Dart `NumiMascot` agar jika `flutter_scene` gagal memenuhi target FPS/RAM di API 26 GLES, fallback Tier-1 (`thermion_flutter ^0.7.0`) atau Tier-2 (2.5D layered) bisa ditukar tanpa menyentuh layar fitur.

## Answer

**Hasil Eksperimen Prototipe 3D (`numi_3d_spike`) — Pivot ke Rive 2D/2.5D (`.riv`):**

1. **Validasi Teknis 3D:** Spike di `.scratch/numi-adventure-experience/prototypes/numi_3d_spike/` berhasil membangun seam `NumiMascotStage`, memuat `flutter_scene ^0.24.6` bersama model Hunyuan 3D `Numi` yang diperbaiki wajahnya, di-rig (31 tulang tubuh + ekspresi alis/kelopak mata/mulut + 3 socket), diberi 7 animasi rangka, dan dikompilasi ke `.fsceneb` tanpa error.
2. **Temuan Hambatan Utama (Alasan Pivot):** Produksi aset 3D modular (*sculpting*, perbaikan retopo/UV, *skinning/weight-painting*, serta pembuatan siluet `Set Pakaian` & `Aksesoris Pulau` 3D lintas 12 `Pulau` agar konsisten dan tidak terlihat prosedural) terbukti **terlalu berat, lambat, dan berisiko tinggi** untuk dikerjakan berkelanjutan.
3. **Keputusan Arsitektur Baru:** Menghentikan jalur real-time 3D (`flutter_scene` pada Tiket 01 & pipeline `.glb` pada Tiket 03 **digantikan/superseded**) dan berpindah ke **Rive 2D/2.5D Interaktif (`.riv` + State Machine + Data Binding / Solo Layers)** di atas latar 2.5D ber-animasi loop — tetap di balik *seam* Dart `NumiMascotStage` yang sama sehingga seluruh keputusan audio (Tiket 02), 5 pola `Penjelasan Interaktif` (Tiket 04), dan 12 `Intro Pulau` / 3 `Wilayah` / tombol `MAIN` (Tiket 05) tetap utuh 100%.
4. **Tindak Lanjut:** Membuat dua tiket pengganti di peta — Tiket 12 (`research`: evaluasi runtime `rive` + pipeline aset modular `.riv`) dan Tiket 13 (`prototype`: validasi spike Rive `Numi` di atas latar 2.5D pada Android API 26 RAM 2 GB & Web).
