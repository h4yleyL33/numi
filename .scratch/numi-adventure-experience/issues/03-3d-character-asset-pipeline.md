# Riset Pipeline Produksi Base Mesh 3D Low-Poly Modular Numi (`.glb` + UV-Swap + Sockets)

Type: research
Status: resolved

## Question

Bagaimana alur produksi aset 3D yang paling realistis, reproducible, dan hemat ukuran dari *concept turnaround sheet* ([numi-turnaround-v1.jpg](../assets/numi-turnaround-v1.jpg)) menjadi model 3D low-poly modular `.glb` bergaya *Animal Crossing* untuk `Numi` + `Lemari Petualang`?

Fokus investigasi terhadap sumber primer (dokumentasi Blender/glTF 2.0, spesifikasi Khronos glTF, dokumentasi tool 3D & kompresi `gltfpack`/Draco/KTX2):
1. Perbandingan jalur pembuatan base mesh low-poly chibi (≤ 2.500 tris, topologi bersih untuk deformasi & tekstur *painterly/paper-grain* 512px): Blender manual / *low-poly base template* vs AI 3D generator (Tripo/Meshy/Rodin) + retopology Blender, serta jalur rigging & 6 animasi dasar (Blender Rigify / Mixamo / AccuRIG).
2. Spesifikasi teknis glTF 2.0 untuk **1 base rig + modular `Set Pakaian` & `Aksesoris Pulau`**: struktur hierarki node (`head_socket`, `back_socket`, `waist_socket`), mekanisme UV-swap ekspresi wajah ala *Animal Crossing* (tanpa morph target berat), serta strategi apakah 12 `Set Pakaian` disimpan sebagai tekstur terpisah + beberapa mesh varian dalam 1 `.glb` atau file aksesoris terpisah.
3. Pipeline kompresi glTF/GLB (`gltfpack` / meshopt / WebP texture extension `EXT_texture_webp` / KTX2) dan estimasi total ukuran file untuk 1 base mesh + 6 animasi + 12 `Set Pakaian` + ~18 `Aksesoris Pulau`.

## Answer

Laporan riset lengkap bersumber primer tersimpan di [03-3d-character-asset-pipeline.md](../research/03-3d-character-asset-pipeline.md).

**Ringkasan Rekomendasi:**
1. **Produksi Base Mesh & Rigging:** Bangun base mesh `Numi` (~2.000–2.400 tris, tanpa normal/ORM map — cukup 1 *albedo painterly* 512×512 matte/`KHR_materials_unlit`) dan 3–4 siluet `Set Pakaian` secara **manual/template low-poly di Blender** (karena AI Image-to-3D menyatukan ransel/lentera/rompi dan *turnaround sheet* belum punya tampak belakang); gunakan **Tripo3D / Meshy / Hyper3D Rodin** hanya untuk *blockout* proporsi atau prototipe cepat **`Aksesoris Pulau` kaku** lalu decimate ke 150–400 tris. Untuk rigging, pakai **custom chibi armature 22–26 *deform bones* di Blender** (`Export Deformation Bones Only` + keyframe manual 7 klip `anim_idle` + 6 `EkspresiMaskot`), atau **Reallusion AccuRIG** (mendukung 0–5 jari & sendi manual); **hindari Mixamo** karena gagal/distorsi pada proporsi chibi ~2,3 kepala dan tangan non-5-jari.
2. **Arsitektur Modular glTF 2.0:**
   - **1 `numi_base.glb` ramping** memuat base body/head/hair + 1 rig + 7 klip animasi + **3–4 siluet mesh `Set Pakaian` ter-skinning** (toggle visibilitas) + **3 empty socket** (`head_socket`, `back_socket`, `waist_socket`) yang di-parent langsung ke *deform bones* (`DEF_Head`, `DEF_Chest`, `DEF_Hips`).
   - **Ekspresi wajah ala *Animal Crossing*:** Pakai 1 atlas wajah 512×512 (grid 2×4) pada `mat_numi_face` via **UV-offset / texture-swap runtime** (atau fallback universal 7 *curved face-card* tipis ~16–24 tris yang di-toggle visibilitasnya). Hindari *morph targets* (glTF 2.0 hanya menjamin 8 atribut morph = 4 target dengan normal) dan jangan bergantung pada `KHR_animation_pointer` (tidak didukung Filament `gltfio`).
   - **Pengemasan hemat VRAM:** Simpan 11 tekstur `Set Pakaian` tambahan (512×512) secara eksternal (*lazy-load* saat dipakai) agar tidak membakar ~16 MB VRAM, dan pisahkan ~18 `Aksesoris Pulau` kaku menjadi `.glb` kecil terpisah (~20–35 KB/item, tekstur 256×256) yang di-`setParent` ke 3 socket (*fallback* `<model-viewer>`: child node tersembunyi + atlas aksesori bersama).
3. **Kompresi & Anggaran Ukuran (12 `Pulau` Penuh):** Simpan `.blend` + `.glb` tak terkompresi sebagai sumber kebenaran, lalu jalankan **`gltfpack -cc -kn -km -ke -af 24 -ar 12`** (`EXT_meshopt_compression` mengompresi geometri **sekaligus animasi** dan bersinergi dengan ZIP/DEFLATE APK, jauh lebih cepat didekode dibanding Draco):
   - **Profil Optimal RAM 2 GB (Filament/`thermion_flutter`):** `meshopt` + **KTX2 Hibrida** (`KHR_texture_basisu` ETC1S untuk pakaian/aksesori + UASTC untuk atlas wajah) → **~1,25–1,65 MB di APK**, hanya **~0,82 MB VRAM aktif**.
   - **Profil Alternatif (WebP / WebView `<model-viewer>`):** `meshopt` + `EXT_texture_webp` → **~1,05–1,30 MB di APK**, **~5,0 MB VRAM aktif** (jika memakai `<model-viewer>` dengan Draco/KTX2, wajib bundle decoder WASM secara lokal/offline).
