# Riset Pipeline Produksi Aset 3D Low-Poly Modular `Numi` (`.glb` + UV-Swap + Sockets)

- **Tiket:** [03-3d-character-asset-pipeline.md](../issues/03-3d-character-asset-pipeline.md)
- **Acuan Visual:** [numi-turnaround-v1.jpg](../assets/numi-turnaround-v1.jpg)
- **Konteks Batas Keras:** 100% *offline-first*, target Android API 26+ RAM 2 GB (`NFR-004`) + Web, anggaran total APK ~80–100 MB, 12 `Pulau` (`T01`–`T12`) dengan 12 `Set Pakaian` + ~18 `Aksesoris Pulau` pada `Lemari Petualang`, serta 6 state `EkspresiMaskot` (`senang`, `berpikir`, `semangat`, `sedih`, `mengantuk`, `bangga`) + `idle`.

---

## Ringkasan Eksekutif & Rekomendasi Utama

1. **Pembuatan Base Mesh & Rigging:** Gunakan **Blender manual / template low-poly chibi** (~2.000–2.400 tris, 22–26 *deform bones*, tangan chibi sederhana tanpa tulang jari penuh) sebagai jalur utama untuk base mesh `Numi` + siluet `Set Pakaian`, dan gunakan **AI Image-to-3D** (Tripo3D / Meshy / Hyper3D Rodin) **hanya** untuk *blockout* proporsi awal atau pembuatan cepat `Aksesoris Pulau` kaku (*rigid props*) yang kemudian di-*decimate*/retopo ke 150–400 tris di Blender. Untuk rigging, hindari **Mixamo** (gagal/distorsi pada proporsi chibi ~2,3 kepala dan tangan non-5-jari); gunakan **custom chibi armature di Blender** (atau **Reallusion AccuRIG** sebagai alternatif *auto-rigger* karena mendukung 0–5 jari dan penempatan sendi manual).
2. **Arsitektur Modular glTF 2.0:** Pisahkan peran aset berdasarkan sifat deformasinya:
   - **1 file `numi_base.glb`** berisi base body/head/hair + 1 rig + 7 klip animasi (`idle` + 6 `EkspresiMaskot`) + **3–4 mesh siluet `Set Pakaian` ter-skinning** yang di-toggle visibilitasnya + **3 empty node socket** (`head_socket`, `back_socket`, `waist_socket`) yang di-parent langsung ke *deform bones*.
   - **Ekspresi wajah ala *Animal Crossing*:** Gunakan **atlas wajah 512×512 (2×4)** pada material terpisah `mat_numi_face` via **UV-offset / texture-swap runtime** (atau **fallback universal tanpa shader API**: 7 *curved face-card* tipis ~16–24 tris yang berbagi 1 atlas dan di-toggle visibilitasnya). Hindari *morph targets* karena spesifikasi glTF 2.0 hanya menjamin minimal 8 atribut morph (hanya 4 target jika membawa `POSITION`+`NORMAL`).
   - **11 tekstur `Set Pakaian` tambahan (512×512)** + **~18 file `.glb` `Aksesoris Pulau` kaku (256×256)** dimuat *on-demand* saat dipasang agar tidak memboroskan ~16 MB VRAM pada perangkat RAM 2 GB.
3. **Kompresi & Anggaran Ukuran:** Simpan aset master sebagai `.blend` + `.glb` tak terkompresi, lalu jalankan **`gltfpack`** (`meshoptimizer`) sebagai langkah build akhir dengan flag wajib **`-kn -km -ke -cc -af 24 -ar 12`**.
   - **Profil Optimal (Filament/`thermion_flutter`):** `EXT_meshopt_compression` + **`KHR_texture_basisu` KTX2 hibrida** (ETC1S untuk pakaian/aksesori + UASTC untuk atlas wajah agar garis mata tetap tajam) → **~1,25–1,65 MB di APK**, hanya **~0,82 MB VRAM aktif** (6× lebih hemat VRAM dibanding WebP).
   - **Profil Alternatif (`<model-viewer>`/Three.js atau tanpa transcoder KTX2):** `EXT_meshopt_compression` + **`EXT_texture_webp`** → **~1,05–1,35 MB di APK**, **~5,0 MB VRAM aktif** (masih aman selama tekstur pakaian tak terpakai tidak diunggah sekaligus).

---

## 1. Perbandingan Jalur Produksi: Turnaround 2D → Base Mesh `.glb` + Rig + Animasi

### Audit Visual [numi-turnaround-v1.jpg](../assets/numi-turnaround-v1.jpg)

Inspeksi langsung terhadap *turnaround sheet* memperlihatkan 4 implikasi teknis penting bagi pipeline 3D:
1. **Proporsi chibi ~2,3–2,5 kepala** dengan kepala bulat besar, gumpalan rambut bergaya (*stylized hair chunks*), tungkai pendek, tangan chibi sederhana (bukan anatomi jari realistis), dan sepatu bot bulat.
2. **Estetika *painterly* matte / kertas bertekstur (*paper-grain*)** tanpa kilap logam berat (kecuali pendaran hangat Lentera + `Pijar`), sehingga material **tidak memerlukan normal map maupun metallic/roughness map** — cukup 1 *albedo map* 512×512 + *roughness* skalar tinggi (~0,92) atau `KHR_materials_unlit`.
3. **Banyak aksesori menempel di konsep:** jepit bintang di rambut (`head_socket`), ransel + gulungan peta (`back_socket`), tali selempang + Lentera kuningan berisi `Pijar` (`waist_socket`). Seluruh elemen ini **wajib dipisah** dari base mesh agar `Lemari Petualang` dapat menukarnya.
4. **Tidak ada tampak belakang ortografis (*back view*):** *sheet* hanya menampilkan tampak depan, profil samping, 3/4, dan pose duduk memegang lentera. Celah ini krusial saat mengevaluasi generator AI *multi-view*.

### 1.1 Base Mesh: Blender Manual/Template vs AI Image-to-3D + Cleanup

| Kriteria | Blender Manual / Low-Poly Chibi Template | Tripo3D (`multiview_to_model`) | Meshy (`multi-image-to-3d` + Remesh) | Hyper3D Rodin (`Gen-2.5` + Quad) |
| :--- | :--- | :--- | :--- | :--- |
| **Input Multi-View** | Cukup Front + Side (tampak belakang dibentuk simetris dengan Mirror Modifier) | 2–4 gambar berurutan `[front, left, back, right]`; tampak belakang absen akan dihalusinasikan AI [1] | 1–4 sudut gambar; mendukung remesh pasca-generasi [2][3] | 1–5 sudut gambar (`concat` multi-view) [4] |
| **Kontrol Topologi & Polycount ≤ 2.500 tris** | **Presisi penuh:** *edge loop* bahu, pinggul, lutut, dan siku bersih untuk *skinning*; simetri sempurna | `smart_low_poly=true` menarget 500–20.000 faces (≤10.000 jika `quad=true`); mengaktifkan `quad=true` **memaksa output FBX** alih-alih GLB dan dapat gagal pada detail kompleks [1] | API Remesh mendukung `topology="quad"` dan `target_polycount` (100–300.000) [3] | Mendukung `mesh_mode="Quad"` dan preset `polygon_count="low-poly"`, ekspor GLB/FBX [4] |
| **Pemisahan Modular (`Set Pakaian` & `Aksesoris Pulau`)** | **Terpisah sejak awal:** tubuh, kepala, rambut, bidang wajah, dan baju memiliki UV island terpisah yang mudah dicat ulang untuk 12 `Pulau` | **Tercampur (watertight):** ransel, tali lentera, rompi, dan rambut menyatu menjadi 1 mesh; UV chart terfragmentasi sehingga sulit dibuat 12 varian warna/motif | Sama — aksesori pada *concept art* ikut menyatu ke badan dan butuh pemotongan + re-UV manual di Blender | Sama — prop menempel ke badan dan tetap memerlukan pemisahan + retopo manual untuk *skinning* bersih |
| **Kualitas Tekstur *Painterly* 512px** | Sangat tinggi (hand-painted / Texture Paint + overlay tekstur kertas di Blender/Krita, konsisten di 12 `Pulau`) | Tekstur AI cenderung memanggang bayangan (*baked lighting*) & menghasilkan PBR 4-map berat [1] | Tekstur AI berisiko belang antar-varian dan membawa bayangan terbakar | Sama — bagus untuk *concept lookdev*, kurang konsisten untuk sistem kostum 12 tema |
| **Rekomendasi Peran di Numi** | **Wajib untuk Base Mesh `Numi` + 3–4 siluet `Set Pakaian`** | **Sangat cocok untuk prototipe cepat / `Aksesoris Pulau` kaku** (topi, ransel, lentera) lalu decimate/re-UV di Blender | **Alternatif setara untuk `Aksesoris Pulau` kaku** & *proportion blockout* | **Alternatif setara untuk `Aksesoris Pulau` kaku** & *proportion blockout* |

**Kesimpulan Modeling:** Untuk **base mesh `Numi`** (aset tunggal yang akan menopang seluruh 12 `Set Pakaian` dan 7 animasi), membangun/memodifikasi **template low-poly chibi langsung di Blender** jauh lebih cepat total waktu kerjanya, 100% *reproducible*, dan bebas masalah *skinning* dibanding membersihkan hasil retopo AI. Sebaliknya, **Tripo3D / Meshy / Rodin sangat bernilai untuk mempercepat produksi ~18 `Aksesoris Pulau` kaku** (tidak butuh deformasi tulang — cukup *generate* → *remesh/decimate* ke 150–400 tris → *bake/repaint* ke tekstur 256×256 di Blender).

### 1.2 Rigging & 7 Animasi Dasar (`idle` + 6 `EkspresiMaskot`)

| Jalur Rigging | Kesesuaian untuk Chibi `Numi` (~2,3 Kepala) | Jumlah Tulang & Tangan Chibi | Kompatibilitas Ekspor glTF 2.0 (Blender) | Rekomendasi |
| :--- | :--- | :--- | :--- | :--- |
| **Custom Chibi Armature (Blender) / Rigify *Basic Human* Disederhanakan** | **Terbaik:** penempatan pivot kepala besar, bahu pendek, dan *weight paint* rompi terkontrol penuh | **22–26 *deform bones*** (tanpa 30 tulang jari individual; opsional 2 tulang *hair bounce*) | Native via Blender `io_scene_gltf2` dengan `Export Deformation Bones Only` (`export_def_bones`) + `Always Sample Animations` [5][6] | **Pilihan Utama** |
| **Reallusion AccuRIG** | **Baik:** dirancang untuk karakter *stylized*; menyediakan *override* manual penempatan penanda sendi jika deteksi otomatis meleset pada proporsi kepala besar [7] | Mendukung eksplisit **0 hingga 5 jari** (cocok untuk tangan chibi *mitten*/3-jari) [7] | Ekspor FBX/USD → impor ke Blender (atau via CC/iClone Blender Tools) → bersihkan nama tulang → ekspor `.glb` [7] | **Alternatif Terbaik jika butuh *auto-rig*** |
| **Adobe Mixamo** | **Buruk:** dokumentasi resmi Adobe menyatakan *auto-rigger* gagal atau mendistorsi kerangka pada proporsi tubuh terlalu terdeformasi (*deformed/chibi*) [8] | Mengharapkan anatomi manusia 5 jari terpisah; cenderung merusak *weight* tangan chibi dan menghasilkan ~52–65 tulang berlebih [8] | FBX → butuh perbaikan *weight*, *twist bone*, dan *scale* di Blender sebelum ekspor `.glb` | **Tidak direkomendasikan** |
| **Auto-Rig AI (Tripo / Meshy)** | Sedang; dirancang untuk biped generik, penamaan & orientasi tulang tidak terstandar untuk socket modular | Bervariasi; batas Meshy Rigging ≤ 380.000 tris [9]; Tripo memakai preset tulang/gerak sendiri [1] | Tetap perlu bongkar ulang di Blender agar patuh pada kontrak nama node & socket | **Hanya untuk uji cepat, bukan produksi** |

**Catatan Animasi (7 klip dari `EkspresiMaskot` di `companion_message.dart`):**
Karena seluruh gerak `Numi` berupa reaksi chibi singkat (1,2–2,5 detik: napas *idle*, lompat `senang`, garuk dagu/miring kepala `berpikir`, kepal tangan `semangat`, bahu turun lembut `sedih`, mengangguk pelan `mengantuk`, dada busung `bangga`), **keyframing manual 7 klip pada rig 24 tulang di Blender (24 fps, NLA Tracks)** jauh lebih ekspresif, ringan, dan bebas artefak *clipping* bahu/kepala dibanding *retargeting* *mocap* realistis.

---

## 2. Arsitektur Modularitas glTF 2.0 (`Set Pakaian`, `Aksesoris Pulau`, & Ekspresi Wajah)

### 2.1 Kontrak Hierarki Node, Tulang, Material, & Klip Animasi

Berdasarkan spesifikasi **Khronos glTF 2.0** [10] dan perilaku ekspor **Blender `io_scene_gltf2`** [5], seluruh aset `Numi` mengikuti kontrak penamaan deterministik berikut agar tidak bergantung pada indeks numerik yang berubah saat ekspor ulang:

```text
numi_root                         # Root node (Scale 1,1,1; Y-up; +Z menghadap kamera; tinggi ~1.0 m)
├── numi_armature                 # Skeleton root (skin.joints: 22–26 deform bones)
│   └── DEF_Hips                  # Root deformasi (translation + rotation)
│       ├── waist_socket          # Empty node, Parent-to-Bone: DEF_Hips (posisi pinggul kiri/kanan — Lentera & Pijar)
│       ├── DEF_Spine
│       │   └── DEF_Chest
│       │       ├── back_socket   # Empty node, Parent-to-Bone: DEF_Chest (punggung — Ransel/Peta/Sayap)
│       │       ├── DEF_Neck
│       │       │   └── DEF_Head
│       │       │       ├── head_socket   # Empty node, Parent-to-Bone: DEF_Head (ubun/samping rambut — Topi/Jepit)
│       │       │       ├── DEF_Hair_L    # Opsional (secondary bounce)
│       │       │       └── DEF_Hair_R    # Opsional (secondary bounce)
│       │       ├── DEF_Shoulder_L → DEF_UpperArm_L → DEF_LowerArm_L → DEF_Hand_L
│       │       └── DEF_Shoulder_R → DEF_UpperArm_R → DEF_LowerArm_R → DEF_Hand_R
│       ├── DEF_UpperLeg_L → DEF_LowerLeg_L → DEF_Foot_L
│       └── DEF_UpperLeg_R → DEF_LowerLeg_R → DEF_Foot_R
├── mesh_numi_body                # Skinned: kepala, leher, tangan, kaki dasar (mat_numi_skin)
├── mesh_numi_hair                # Skinned: rambut default (mat_numi_hair)
├── mesh_numi_face                # Skinned (100% weight DEF_Head): bidang wajah melengkung (mat_numi_face)
│   # [Opsional Fallback Zero-Shader-API]: ganti mesh_numi_face dengan 7 child toggleable:
│   # face_senang, face_berpikir, face_semangat, face_sedih, face_mengantuk, face_bangga, face_kedip
├── outfit_vest_explorer          # Skinned: siluet rompi penjelajah + celana pendek (default; mat_numi_outfit)
├── outfit_coat_poncho            # Skinned: siluet jas hujan/ponco/jubah laut (hidden by default; mat_numi_outfit)
├── outfit_kain_nusantara         # Skinned: siluet baju daerah/sarung/selendang (hidden by default; mat_numi_outfit)
└── outfit_tunic_sailor           # Skinned: siluet tunik pelaut/bintang (hidden by default; mat_numi_outfit)
```

**Aturan Wajib Authoring di Blender (agar tidak rusak saat ekspor glTF & `gltfpack`):**
1. **Socket harus di-parent ke *Deform Bone* (`DEF_*`):** Saat `Export Deformation Bones Only` (`export_def_bones`) aktif di Blender [5], tulang non-deformasi dibuang. Menggunakan *Empty* dengan `Object → Parent → Bone` pada `DEF_Head`, `DEF_Chest`, dan `DEF_Hips` menjamin node `head_socket`, `back_socket`, dan `waist_socket` terekspor sebagai *child node* langsung di bawah *joint node* pada glTF JSON dan ikut bergerak presisi mengikuti animasi kerangka [5][10].
2. **Apply All Transforms (`Ctrl+A`):** Semua mesh dan armature wajib berskala `(1, 1, 1)` dan rotasi `(0, 0, 0)` sebelum *skinning* maupun ekspor agar tidak muncul *matrix* terdistorsi pada node yang dianimasikan (spesifikasi glTF 2.0 melarang channel animasi TRS menargetkan node yang menggunakan properti `matrix` alih-alih TRS) [10].
3. **Batas Bobot Skinning:** Maksimal **4 tulang per vertex** (`JOINTS_0` / `WEIGHTS_0`) agar 100% kompatibel dengan spesifikasi inti glTF 2.0 dan shader mobile OpenGL ES 3.0 / WebGL [10].
4. **Kontrak Nama Material & Klip Animasi:**
   - Material permanen (dipertahankan dengan `gltfpack -km` [11]): `mat_numi_skin`, `mat_numi_hair`, `mat_numi_face`, `mat_numi_outfit`, `mat_prop_lantern_glow` (emissive untuk `Pijar`/Lentera).
   - Klip animasi (1 NLA track per aksi di Blender [5], dipetakan 1:1 ke enum `EkspresiMaskot`):
     `anim_idle` (loop), `anim_senang`, `anim_berpikir`, `anim_semangat`, `anim_sedih`, `anim_mengantuk`, `anim_bangga`.
5. **Shading *Storybook Matte* Hemat GPU:** Gunakan `Principled BSDF` dengan `Base Color` saja (`Roughness = 0.92`, `Metallic = 0.0`, tanpa Normal/ORM map) jika ingin menerima cahaya lembut scene, **atau** gunakan `Background` shader node di Blender agar `io_scene_gltf2` menulis ekstensi **`KHR_materials_unlit`** [5][12] dengan *ambient occlusion* terlukis langsung di tekstur 512px (zero perhitungan PBR lighting per piksel — sangat ramah baterai & GPU Android API 26).

### 2.2 Ekspresi Wajah: UV-Swap / Texture-Swap (*Animal Crossing*) vs Blendshapes (*Morph Targets*)

| Aspek | UV-Swap / Texture-Swap (*Animal Crossing*) | Face-Card Visibility Toggle (Fallback Universal) | Morph Targets / Blendshapes (`targets` + `weights`) |
| :--- | :--- | :--- | :--- |
| **Kesesuaian Spesifikasi glTF 2.0** | `KHR_texture_transform` mengubah UV offset/scale per material [13]. **Catatan penting:** core glTF 2.0 animation `path` hanya mendukung `translation`, `rotation`, `scale`, `weights` [10]; menganimasikan UV di dalam klip butuh `KHR_animation_pointer` yang **tidak didukung Filament `gltfio`** [14]. Jadi UV-offset/texture-swap **wajib digerakkan dari kode aplikasi (Dart/JS)** saat state `EkspresiMaskot` berubah! | Menggunakan struktur node inti glTF 2.0 saja (100% runtime mendukung toggle visibilitas node atau keyframe `STEP` skala 0↔1) | Spesifikasi glTF 2.0 hanya mewajibkan client mendukung **minimal 8 atribut morph** — artinya hanya **4 morph target** jika membawa `POSITION`+`NORMAL`, atau hanya **2** jika membawa `TANGENT` [10] |
| **Estetika 2D *Storybook* (`numi-turnaround-v1.jpg`)** | **Sangat otentik:** garis mata ekspresif, pipi merona, dan mulut terlukis tajam 100% mirip *concept art* | **Sangat otentik:** identik secara visual karena memakai 1 atlas 512×512 yang sama | Cenderung tampak "karet" pada low-poly ≤2.500 tris kecuali menambah ratusan poligon di sekitar mata/mulut |
| **Beban GPU & Ukuran File** | **0 overhead vertex shader**, 1 tekstur atlas 512×512 (2×4 sel = 8 ekspresi termasuk kedip & bicara; ~30–120 KB) | Tambahan hanya ~120–160 tris (7 *curved card* × ~20 tris), 1 atlas bersama, **0 mutasi material/shader** | Menyimpan vektor delta per vertex per target; pada Draco memaksa *sequential coding* yang lebih besar & lambat [15]; menambah beban vertex shader bersamaan dengan *skinning* |
| **Kompatibilitas Runtime Flutter** | Butuh API mutasi `uvOffset` / `setTexture` (tersedia di `thermion_flutter`, Three.js, `<model-viewer>` `createTexture`/`setTexture` [16], `flutter_scene`) | **100% universal** di semua runtime 3D tanpa butuh API UV-transform | Rentan terpotong batas 4 target di GPU/driver mobile lawas bila memakai normal |

**Rekomendasi Ekspresi Wajah:**
- **Utama:** Gunakan **1 atlas 512×512 (grid 2×4)** berisi 6 ekspresi `EkspresiMaskot` + `kedip` + `bicara` pada `mat_numi_face`.
- **Pilihan mekanisme ganti ekspresi bergantung pada hasil Tiket 01:**
  - Jika runtime pilihan memiliki API stabil untuk mutasi UV offset / `setTexture` per-material (`thermion_flutter` / Three.js / `flutter_scene`), gunakan **UV-offset pada 1 `mesh_numi_face`** (atau swap 6 tekstur 256×256).
  - Jika runtime memiliki keterbatasan mutasi UV material (atau untuk menghilangkan ketergantungan shader kustom), gunakan **7 *curved face-card* tipis (`face_senang`..`face_kedip`) yang berbagi 1 atlas 512×512** dan di-toggle visibilitasnya via kode Dart — biaya geometri < 160 tris (~2 KB setelah `meshopt`) dan 100% bebas masalah kompatibilitas.

### 2.3 Strategi Pengemasan Modular: 1 `.glb` Tunggal vs File Terpisah

Pertimbangan terpenting pada glTF 2.0 adalah **perbedaan antara mesh ter-skinning (`Set Pakaian`) vs objek kaku (`Aksesoris Pulau`)**, serta **anggaran VRAM pada Android RAM 2 GB**:

1. **Mengapa siluet `Set Pakaian` tetap di dalam `numi_base.glb`, tetapi teksturnya terpisah?**
   - Dalam glTF 2.0, mesh ter-skinning terikat pada indeks `skin.joints` di dalam file yang sama [10]. Memisahkan mesh baju ter-skinning ke 12 file `.glb` berbeda memaksa runtime melakukan *cross-asset skeleton rebinding* (rumit di Filament `gltfio`, dan tidak didukung langsung oleh `<model-viewer>`).
   - Sebaliknya, **3–4 siluet mesh baju** (*explorer vest*, *coat/poncho*, *kain Nusantara*, *sailor tunic*) di dalam `numi_base.glb` hanya menambah ~1.500–2.000 tris (~20–35 KB setelah `gltfpack -cc`) dan cukup di-toggle visibilitasnya!
   - **PERINGATAN VRAM:** Jangan menanam seluruh **12 tekstur 512×512** dalam format WebP/PNG langsung di dalam `numi_base.glb` jika runtime mengunggah seluruh tekstur di file saat *load*: 12 × 1,33 MB (RGBA8 + mipmap) = **~16 MB VRAM terbuang** untuk pakaian yang sedang tidak dipakai! Simpan 11 tekstur `Set Pakaian` tambahan sebagai **aset tekstur eksternal** yang dimuat *on-demand* ke `mat_numi_outfit` saat siswa mengganti pakaian di `Lemari Petualang`.
   - *Catatan `KHR_materials_variants`:* Spesifikasi `KHR_materials_variants` mendefinisikan daftar varian di **level root/global aset** (1 varian aktif sekaligus untuk seluruh model) [17]. Oleh karena itu, `KHR_materials_variants` **hanya boleh dipakai untuk 1 sumbu** (mis. `Set Pakaian` saja — **jangan** dicampur dengan ekspresi wajah karena akan meledakkan kombinasi menjadi 12 × 6 = 72 varian!). Jika Tiket 01 memilih runtime tanpa *external texture loading* yang mudah, fallback-nya adalah `KHR_materials_variants` memakai **KTX2 ETC1S** (12 tekstur hanya ~2 MB VRAM total meski termuat bersama).
2. **Mengapa ~18 `Aksesoris Pulau` paling ideal sebagai file `.glb` terpisah per item?**
   - Seluruh `Aksesoris Pulau` pada `head_socket`, `back_socket`, dan `waist_socket` adalah **objek kaku (*rigid*) tanpa skinning** (kecuali opsional ayunan kecil lewat transform kode).
   - Setiap aksesori berupa `.glb` mungil (~150–400 tris + 1 tekstur 256×256 = **~20–35 KB**), dengan origin lokal `(0, 0, 0)` tepat di titik pasang socket. Saat siswa memasang aksesori, runtime memuat file tersebut dari Flutter bundled assets dan melakukan `setParent` ke `head_socket` / `back_socket` / `waist_socket` (maksimal 3 aksesori aktif di memori bersamaan!).
   - *Fallback jika Tiket 01 memilih `<model-viewer>` (single-scene WebView):* Karena `<model-viewer>` tidak mendukung *parenting* `.glb` kedua ke tulang tanpa kustomisasi Three.js internal, seluruh 18 aksesori dapat diletakkan sebagai child node tersembunyi di bawah 3 socket di dalam `numi_base.glb` dengan **1–2 atlas tekstur aksesori bersama (512×512)** agar tidak memuat 18 tekstur terpisah.

---

## 3. Pipeline Kompresi glTF/GLB, Kompatibilitas Runtime, & Estimasi Ukuran

### 3.1 Perbandingan Ekstensi Kompresi Geometri & Tekstur

| Ekstensi | Fokus Kompresi | Dampak Ukuran APK/Disk | Dampak VRAM & CPU Decode (Android API 26, RAM 2 GB) | Catatan Spesifikasi / Caveat |
| :--- | :--- | :--- | :--- | :--- |
| **`EXT_meshopt_compression`** + `KHR_mesh_quantization` (`gltfpack -cc`) | Geometri, indeks, skinning, **DAN keyframe animasi** pada level `bufferView` [11][18] | **Sangat kecil**; dirancang khusus untuk bersinergi dengan kompresi **ZIP/DEFLATE** pada APK/AAB maupun Gzip/Brotli Web [11][18] | **Decode sangat cepat** (~GB/s), ukuran decoder WASM sangat kecil (<30 KB); vertex terkuantisasi lebih hemat memori GPU [15][18] | Wajib pakai `-kn -km -ke` agar socket & nama material tidak dihapus `gltfpack` [11] |
| **`KHR_draco_mesh_compression`** | Geometri mesh statis per-primitive saja [15] | Geometri sedikit lebih kecil standalone, tetapi **animasi tidak terkompresi** [15] | **CPU decode jauh lebih lambat** (berisiko *hitch* saat load di ARM kelas bawah); decoder WASM besar (~250–300 KB) [15] | Lossy (jangan re-import); turun ke *sequential mode* bila ada morph target [15] |
| **`EXT_texture_webp`** (`gltfpack -tw`) | Tekstur raster 2D (WebP lossy/lossless) [19] | **Terkecil untuk APK** (512px painterly: ~30–55 KB vs PNG ~250–380 KB) | **VRAM tetap besar:** didekode ke RGBA8 penuh di GPU (**~1,33 MB** per tekstur 512px + mipmap) [15] | Butuh `WebpTextureProvider` di Filament [20] atau dukungan native browser/WebView |
| **`KHR_texture_basisu`** — KTX2 **ETC1S** (`gltfpack -tc`) | Tekstur GPU supercompressed Basis Universal [21] | Sangat hemat (~35–65 KB per 512px + mipmap) [21] | **VRAM 6–8× lebih hemat** (~170 KB per 512px dalam format native GPU ETC2/ASTC/BC1 + mipmap) [15][21] | Dapat muncul artefak blok 4×4 pada garis tipis tajam (kurang ideal untuk mata/wajah) |
| **`KHR_texture_basisu`** — KTX2 **UASTC + Zstd** (`gltfpack -tc -tu`) | Tekstur GPU kualitas tinggi Basis Universal [11][21] | Sedang (~110–180 KB per 512px + mipmap) | **VRAM 4× lebih hemat** dibanding WebP/PNG (~340 KB per 512px, ASTC 4×4 / BC7 + mipmap) | **Ideal untuk atlas wajah & detail garis tajam** tanpa artefak blok ETC1S [15][21] |

### 3.2 Matriks Kompatibilitas Runtime Kandidat (Sinkron dengan Tiket 01)

| Ekstensi glTF 2.0 | Google Filament `gltfio` (`thermion_flutter`) | Three.js `GLTFLoader` / `<model-viewer>` (`model_viewer_plus` / `flutter_3d_controller`) | `flutter_scene` (`flutter_scene_importer`) |
| :--- | :--- | :--- | :--- |
| **`EXT_meshopt_compression`** | **Didukung** (sejak Filament 1.28.2) [22] | **Didukung** (`setMeshoptDecoder`; `<model-viewer>` mendukung bawaan) [23][24] | **Tidak dipakai di runtime** — aset `.glb` sumber dikompilasi *build-time* menjadi `.fsceneb` [25] |
| **`KHR_draco_mesh_compression`** | **Didukung** [22] | **Didukung**, **CAVEAT OFFLINE:** default `<model-viewer>` mengambil decoder dari CDN; wajib bundle lokal via `draco-decoder-location` [24] | Sama (kompilasi *build-time* dari `.glb` tak terkompresi) [25] |
| **`KHR_texture_basisu` (KTX2)** | **Didukung** (aktif default di `thermion_dart` via flag `ktx: true`) [22][26] | **Didukung**, **CAVEAT OFFLINE:** wajib bundle transcoder Basis lokal via `ktx2-transcoder-location` + `detectSupport(renderer)` [23][24] | **Didukung** (KTX2 + mipmap + ETC1S/Basis) [25] |
| **`EXT_texture_webp`** | **Didukung di Filament** (`libwebp` / `createWebpProvider` di `gltfio`) [20]; **perlu verifikasi** apakah provider ini sudah aktif di wrapper `thermion_flutter` pada prototipe Tiket 06 | **Didukung native** oleh Chromium WebView Android API 26+ & browser modern (0 KB WASM tambahan) [23][24] | Impor gambar standar saat *build-time* [25] |
| **`KHR_materials_variants`** | **Didukung** (sejak Filament 1.21.0) [22] | **Didukung** (`availableVariants` / `variantName` di `<model-viewer>`) [24] | Tidak diperlukan jika pakai swap material scene-graph native |
| **`KHR_texture_transform`** | **Didukung** [22] | **Didukung** [24] | **Didukung** (`UV0`/`UV1` + `KHR_animation_pointer`) [25] |
| **`KHR_animation_pointer`** | **Tidak didukung** (`Animator` hanya TRS, morph weights, skinning) [14] | Terbatas / butuh ekstensi khusus | **Didukung** [25] |

**Peringatan Arsitektur Penting (Terkait Tiket 01):**
- Karena `flutter_scene` memproses `.glb` saat *build-time* ke `.fsceneb` sedangkan `thermion_flutter` dan `<model-viewer>` membaca `.glb` terkompresi saat *runtime*, **repositori aset wajib menyimpan 2 tahap terpisah**:
  1. **Master Authoring (`art-src/`):** `.blend` + tekstur sumber PNG 1024px/512px → ekspor **uncompressed `.glb`** (sumber kebenaran tunggal).
  2. **Build Output (`app/assets/models/`):** dihasilkan otomatis oleh skrip CLI (`gltfpack` / `gltf-transform` atau `flutter_scene_importer`) sesuai runtime final dari Tiket 01. **Jangan pernah** mengimpor kembali `.glb` yang sudah melewati Draco/meshopt/KTX2/WebP ke Blender karena sifatnya *lossy* [15].

### 3.3 Resep CLI Reproducible (`gltfpack` / `gltf-transform`)

```bash
# 1. Base Numi (Filament / thermion_flutter — KTX2 Hybrid: meshopt + preservasi socket & material)
# Catatan: gunakan -tu (UASTC) khusus untuk file/atlas wajah agar garis mata tetap tajam,
# dan -tc (ETC1S) untuk pakaian & aksesori guna meminimalkan ukuran APK + VRAM.
gltfpack -i build/numi_base_raw.glb -o app/assets/models/numi_base.glb \
  -cc -kn -km -ke -af 24 -ar 12 -tc -tu

# 2. Alternatif Profil WebP (jika runtime memakai WebP / WebView <model-viewer> offline)
gltfpack -i build/numi_base_raw.glb -o app/assets/models/numi_base.glb \
  -cc -kn -km -ke -af 24 -ar 12 -tw

# 3. Batch Aksesoris Pulau (18 file rigid .glb, tekstur 256x256)
for f in build/accessories/*.glb; do
  name=$(basename "$f")
  gltfpack -i "$f" -o "app/assets/models/accessories/$name" -cc -kn -km -tc
done
```
*(Untuk kontrol campuran ETC1S + UASTC per-slot tekstur dalam 1 file yang sama, gunakan **`@gltf-transform/cli`** / skrip Node `gltf-transform` yang dapat menerapkan `etc1s` pada albedo pakaian dan `uastc` khusus pada `mat_numi_face` sebelum menjalankan `meshopt` [15].)*

### 3.4 Estimasi Realistis Anggaran Ukuran File & GPU VRAM (Katalog Penuh 12 `Pulau`)

**Asumsi kuantitatif terukur:**
- **1 Base Mesh `Numi`:** ~2.200 tris + 3 siluet mesh baju tambahan (~1.800 tris total) = ~4.000 tris (~2.500 vertex), 24 *deform bones*.
- **7 Klip Animasi:** `idle` + 6 `EkspresiMaskot`, rata-rata 2,0 detik @ 24–30 fps (~420 frame total).
- **1 Atlas Wajah:** 512×512 (2×4 sel).
- **12 `Set Pakaian`:** 1 default (di base) + 11 tekstur albedo eksternal 512×512 *painterly paper-grain* (tanpa normal/ORM map).
- **18 `Aksesoris Pulau`:** 6 per socket (`head`, `back`, `waist`), rata-rata ~250 tris + 1 tekstur 256×256 per item.

| Komponen Aset | Mentah (Raw GLB + PNG) | Profil A: `meshopt -cc` + `EXT_texture_webp` (q82) | Profil B (Rekomendasi RAM 2 GB): `meshopt -cc` + KTX2 Hibrida (ETC1S + UASTC Wajah) | Profil C (Fallback): `Draco` + `WebP` |
| :--- | :---: | :---: | :---: | :---: |
| Geometri Base + 3 Siluet Baju (~4.000 tris, skinned) | ~155 KB | ~35–50 KB | ~35–50 KB | ~30–45 KB |
| 7 Klip Animasi (24 tulang, ~420 frame) | ~200–350 KB | ~40–70 KB | ~40–70 KB | ~200–350 KB *(tidak terkompresi)* |
| Base Body/Hair + Default Outfit Texture (1× 512px) | ~280 KB | ~45 KB | ~50 KB *(ETC1S)* | ~45 KB |
| Atlas Wajah 8 Ekspresi (1× 512px) | ~240 KB | ~35 KB | ~115 KB *(UASTC+Zstd)* | ~35 KB |
| **Subtotal `numi_base.glb`** | **~0,88–1,03 MB** | **~155–200 KB** | **~240–285 KB** | **~310–475 KB** |
| 11 Tekstur `Set Pakaian` Eksternal (11× 512px) | ~3,08 MB | ~0,48–0,58 MB | ~0,55–0,68 MB *(ETC1S)* | ~0,48–0,58 MB |
| 18 `Aksesoris Pulau` `.glb` (18× ~250 tris + 256px) | ~1,85 MB | ~0,38–0,48 MB | ~0,45–0,58 MB *(ETC1S)* | ~0,42–0,55 MB |
| Decoder WASM Offline (jika WebView / `<model-viewer>`) | 0 KB | ~25 KB *(meshopt)* | ~180 KB *(meshopt + Basis)* | ~280 KB *(Draco)* |
| **TOTAL UKURAN DI APK (12 `Pulau` Penuh)** | **~5,8–6,0 MB** | **~1,05–1,30 MB** | **~1,25–1,65 MB** *(native Filament: 0 KB WASM)* | **~1,50–1,90 MB** |
| **Estimasi VRAM GPU Aktif** *(base + wajah + 1 baju + 3 aksesori)* | **~5,0 MB** *(RGBA8 + mipmap)* | **~5,0 MB** *(RGBA8 + mipmap)* | **~0,82 MB** *(ETC2/ASTC + mipmap — **6× lebih rendah**)* | **~5,0 MB** *(RGBA8 + mipmap)* |

> **Makna bagi Target APK 80–100 MB:** Dengan Profil A maupun Profil B, **seluruh katalog 3D `Numi` + 12 `Set Pakaian` + 18 `Aksesoris Pulau` hanya memakan ~1,1–1,7 MB (< 2% anggaran APK)** — menyisakan ruang lega untuk latar 2.5D 12 `Pulau` (WebP) dan audio narasi/SFX (OGG). Namun pada target **Android API 26 RAM 2 GB**, **Profil B (`meshopt` + KTX2 Hibrida)** memberi margin stabilitas memori GPU paling aman (~0,82 MB VRAM vs ~5,0 MB pada WebP, atau vs ~16+ MB jika 12 tekstur pakaian ikut tertanam di 1 `.glb`).

---

## 4. Risiko & Checklist Verifikasi Sebelum Masuk Produksi (Terkait Tiket 06)

1. **Verifikasi `WebpTextureProvider` vs KTX2 pada runtime terpilih (Tiket 01 & 06):** Jika Tiket 01 mengunci `thermion_flutter`, uji langsung apakah `numi_base.glb` dengan `-cc -tc` (KTX2) dan `-cc -tw` (WebP) keduanya ter-decode mulus di Android API 26 tanpa tekstur putih kosong.
2. **Validasi `gltfpack -kn -km` pada 3 socket:** Setelah kompresi, inspeksi JSON `.glb` hasil build untuk memastikan node `head_socket`, `back_socket`, `waist_socket` tetap ada sebagai *child* dari `DEF_Head`, `DEF_Chest`, `DEF_Hips` dengan nama utuh.
3. **Pengujian visual ETC1S vs UASTC pada tekstur *paper-grain*:** Karena gaya *Numi* memiliki serat kertas halus dan garis mata gelap, uji A/B pada perangkat fisik Android 2 GB apakah `paper-grain` pakaian cukup bersih dengan ETC1S (`-tc`) atau butuh sedikit naik kualitas / UASTC (`-tu`).
4. **Pembuatan *Back-View Sketch* sebelum modeling/blockout:** Sebelum pemodelan Blender dimulai, tambahkan sketsa singkat tampak belakang `Numi` (jatuhnya rambut belakang, tali rompi, dan posisi ransel peta) agar siluet punggung konsisten di 360°.

---

## Sumber Primer

1. **Tripo3D Official API Documentation (Multiview-to-Model, `smart_low_poly`, `quad`, Rigging/Animation):** https://platform.tripo3d.ai/docs/generation
2. **Meshy Official API Documentation (Image-to-3D & Multi-Image-to-3D):** https://docs.meshy.ai/en/api/image-to-3d
3. **Meshy Official API Documentation (Remesh API — `topology: quad`, `target_polycount`):** https://docs.meshy.ai/en/api/remesh
4. **Hyper3D Rodin Official Developer Documentation (`mesh_mode`, `polygon_count`, Multi-Image, GLB):** https://docs.hyper3d.ai/
5. **Blender Official Manual — glTF 2.0 Importer/Exporter (`scene_gltf2`, `export_def_bones`, NLA Animations, WebP, `KHR_materials_unlit`, `KHR_texture_transform`, `KHR_materials_variants`):** https://docs.blender.org/manual/en/latest/addons/import_export/scene_gltf2.html
6. **KhronosGroup `glTF-Blender-IO` Official Repository (Armature Deformation Bones, Bone Parenting, Extensions):** https://github.com/KhronosGroup/glTF-Blender-IO
7. **Reallusion ActorCore AccuRIG Official Manual (Stylized/Non-Standard Characters, 0–5 Fingers, Blender/FBX Export):** https://manual.reallusion.com/ActorCore/ENU/Default.htm
8. **Adobe HelpX — Mixamo Auto-Rigging & Character Requirements (Humanoid Proportion & Hand Constraints):** https://helpx.adobe.com/creative-cloud/help/mixamo-rigging-animation.html
9. **Meshy Official API Documentation (Rigging & Animation APIs, Polycount Limit):** https://docs.meshy.ai/en/api/rigging-and-animation
10. **Khronos Group — glTF 2.0 Specification (Nodes, Skins, Morph Targets ≥ 8 morphed attributes, Animation Channel Target `path` & `matrix` restriction):** https://registry.khronos.org/glTF/specs/2.0/glTF-2.0.html
11. **meshoptimizer / `gltfpack` Official Documentation (`-cc`, `-kn`, `-km`, `-ke`, `-af`, `-ar`, `-tc`, `-tu`, `-tw`, DEFLATE/Gzip synergy):** https://meshoptimizer.org/gltf/ (dan sumber: https://github.com/zeux/meshoptimizer/tree/master/gltf)
12. **Khronos Group — `KHR_materials_unlit` Extension Specification:** https://github.com/KhronosGroup/glTF/tree/main/extensions/2.0/Khronos/KHR_materials_unlit
13. **Khronos Group — `KHR_texture_transform` Extension Specification:** https://github.com/KhronosGroup/glTF/tree/main/extensions/2.0/Khronos/KHR_texture_transform
14. **Google Filament (`libs/gltfio`) Official Repository & `Animator` / Extension Support (`KHR_animation_pointer` unsupported):** https://github.com/google/filament/tree/main/libs/gltfio
15. **glTF-Transform Official Documentation (Draco vs Meshopt Compression, Animation Compression, KTX2 ETC1S/UASTC vs WebP VRAM):** https://gltf-transform.dev/modules/functions
16. **Google `<model-viewer>` Official Scene Graph & Materials Documentation (`createTexture`, `setTexture`, `pbrMetallicRoughness`):** https://modelviewer.dev/examples/scenegraph/
17. **Khronos Group — `KHR_materials_variants` Extension Specification (Global Root Variants & Primitive Mappings):** https://github.com/KhronosGroup/glTF/tree/main/extensions/2.0/Khronos/KHR_materials_variants
18. **Khronos Group — `EXT_meshopt_compression` Extension Specification:** https://github.com/KhronosGroup/glTF/tree/main/extensions/2.0/Vendor/EXT_meshopt_compression
19. **Khronos Group — `EXT_texture_webp` Extension Specification:** https://github.com/KhronosGroup/glTF/tree/main/extensions/2.0/Vendor/EXT_texture_webp
20. **Google Filament `gltfio` `TextureProvider.h` (`isWebpSupported` / `createWebpProvider` & `libwebp`):** https://github.com/google/filament/blob/main/libs/gltfio/include/gltfio/TextureProvider.h
21. **Khronos Group — `KHR_texture_basisu` Extension Specification & KTX 2.0 / Basis Universal:** https://github.com/KhronosGroup/glTF/tree/main/extensions/2.0/Khronos/KHR_texture_basisu (dan https://www.khronos.org/ktx/)
22. **Google Filament Official Repository (`README.md` / Releases — `EXT_meshopt_compression`, `KHR_draco_mesh_compression`, `KHR_texture_basisu`, `KHR_materials_variants`):** https://github.com/google/filament
23. **Three.js Official `GLTFLoader` Documentation (`setMeshoptDecoder`, `setDRACOLoader`, `setKTX2Loader`):** https://threejs.org/docs/#examples/en/loaders/GLTFLoader
24. **Google `<model-viewer>` Official Documentation (`draco-decoder-location`, `ktx2-transcoder-location`, `variantName`, Extensions):** https://modelviewer.dev/docs/index.html
25. **`flutter_scene` Official Package & Importer (`bdero/flutter_scene` — `.fsceneb` build-time pipeline, KTX2, `KHR_texture_transform`, `KHR_animation_pointer`, Morph Targets):** https://pub.dev/packages/flutter_scene
26. **`thermion` Official Repository (`nmfisher/thermion` — `thermion_dart` feature flags `gltf`, `ktx`, `image_decoding`, Filament entity API):** https://github.com/nmfisher/thermion
