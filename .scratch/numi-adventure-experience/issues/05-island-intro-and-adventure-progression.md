# Struktur Narasi 12 Intro Pulau, Perahu Berlayar, Mercusuar & Navigasi Tombol MAIN

Type: grilling
Status: resolved

## Question

Bagaimana alur pengalaman petualangan di peta `Samudra Angka` dirancang agar anak benar-benar merasa "ikut berlayar" bersama `Numi` tanpa melanggar prinsip kesederhanaan `prd/kajian-ui-anak.md` dan `prd/redesign-ui.md`?

Keputusan yang perlu dikunci dalam tiket ini:
1. **Struktur `Intro Pulau` (12 Pulau):** Panjang adegan (1–2 ketukan, ~10–15 detik), kapan diputar otomatis (pertama kali mendarat di Pulau), opsi putar ulang & lewati cepat, serta cara personalisasi nama siswa.
2. **Alur Navigasi Peta:** Apakah navigasi bawah 2 tab di `home_shell.dart` dihapus sepenuhnya sesuai `prd/redesign-ui.md` dan diganti **1 tombol utama `MAIN`** + tombol ikon Progres/`Lemari Petualang` di pojok atas (sambil tetap membolehkan mengetuk `Pulau` di peta)?
3. **Momen Petualangan Kunci:** Bagaimana animasi perahu berlayar antar `Pulau`, transisi kabut → `Mercusuar` menyala saat lulus Mastery, dan perilaku `Numi` + `Pijar` saat menyapa atau bereaksi di peta.

## Answer

### 1. Struktur, Durasi, Kontrol, & Personalisasi Nama `Intro Pulau`
- **Format 2 ketukan singkat (~10–15 detik total):** menjaga tempo tetap cepat sebelum masuk ke `Kenalan` interaktif (~20–40 detik, Tiket 04):
  1. *Ketukan 1 — Mendarat & Masalah `Kabut Lupa`* (~5–7 detik): latar 2.5D `Pulau` + 1 viewport 3D `Numi` (`bicara` UV-swap) memperkenalkan `Pulau` dan `Kabut Lupa` yang memadamkan `Mercusuar`.
  2. *Ketukan 2 — Ajakan Misi* (~5–7 detik): 1 ketukan (`Lanjut` / ketuk layar) → `Numi` `semangat` + `Pijar` berpendar terang, ditutup 1 tombol utama **`Mulai!`** yang langsung masuk ke sesi pertama `Pulau`.
- **Personalisasi nama siswa (offline-first):** `siswa.namaPanggilan` (kata pertama `Siswa.nama`) ditampilkan secara visual di teks/balon layar lewat template `{nama}` (mis. *"Halo Raka! Kita tiba di Pulau Kerikil..."*), sedangkan audio pra-rekam Ogg Opus memakai sapaan orang kedua alami tanpa nama siswa — menghindari kualitas TTS lokal yang patah/robotik di Android API 26 & Web (selaras Tiket 02).
- **Audio terpecah per ketukan:** 2 klip Ogg Opus mono pendek per `Pulau` (`beat 1` & `beat 2`, total 24 klip kecil dalam anggaran ~0,5–1,1 MB) sehingga ketukan cepat langsung menghentikan klip 1 dan memutar klip 2 mulus tanpa *seek* paksa.
- **Panjang teks layar mengikuti `Fase`:** `Fase A` (`T01`–`T05`) ≤ 8–10 kata/ketukan; `Fase B–C` (`T06`–`T12`) ≤ 16 kata/ketukan (maks. 2 kalimat singkat).
- **Pemicu, `Lewati`, & Putar Ulang:**
  - Diputar otomatis **hanya sekali** saat siswa pertama kali masuk ke sebuah `Pulau` (per profil siswa, dicatat di `introPulauDitonton`). Tidak langsung memotong tampilan peta saat baru selesai Diagnostik awal.
  - Tombol **`Lewati`** (ikon kecil pojok kanan atas) aktif sejak detik ke-0 (non-blocking).
  - Dapat **diputar ulang kapan saja** dari tombol kecil cerita di dalam kartu `Pulau` (`TopikSheet`).

### 2. Arsitektur Navigasi Peta `Samudra Angka`, Kartu `Pulau`, & Konsolidasi Gerbang Wali
- **Hapus navigasi bawah 2 tab (`Peta` / `Progres`):** hapus `NavigationBar` & `NavigationRail` di `home_shell.dart` sesuai `prd/redesign-ui.md` — peta `Samudra Angka` menjadi layar beranda tunggal.
- **1 Tombol Utama `MAIN` + Tepat 2 Kontrol Sudut Atas** (memenuhi batas `prd/kajian-ui-anak.md`):
  - **Bawah — Tombol utama `MAIN`** (72 dp pada `Fase A`, 56 dp pada `Fase B–C`) ber-sublabel misi berikutnya (mis. `Pulau Pelangi · Kenalan` / `Pulau Kerikil · Mercusuar`), langsung masuk ke sesi berikutnya tanpa mampir kartu `Pulau`.
  - **Kiri atas — Pil Progres (`🔥 streak · ⭐ Lv`)**: 1 ketukan membuka layar `Progres` anak (XP, streak, 8 lencana).
  - **Kanan atas — Tombol `Lemari Petualang`**: ikon lemari/ransel + titik bercahaya non-interuptif saat ada `Set Pakaian` / `Aksesoris Pulau` baru; 1 ketukan membuka `Lemari Petualang`.
- **Konsolidasi Pintu Wali:** hapus bilah global `"Ruang wali"` (`_BilahWali` di `akun_app.dart`) yang menempel di atas semua layar. Satukan **satu pintu Gerbang Wali** (`🔒 Untuk orang tua`) di bagian bawah layar `Progres`:
  - Dibuka lewat **tahan 3 detik** (*long-press 3s*, sesuai `prd/redesign-ui.md` & pengecualian *long-press* `prd/kajian-ui-anak.md`) agar aman dari ketukan tak sengaja anak kecil namun cepat untuk ganti profil antar saudara.
  - Di dalam **Ruang Wali** tersedia: laporan per-topik (`ProgresWaliScreen`), **Ganti Profil Anak** (kembali ke `ProfilScreen`), pengaturan audio wali, serta **Hapus Data** yang tetap dilindungi dialog hitung 2 digit (`gerbang_wali.dart`) khusus aksi destruktif. *(Saat aplikasi belum memilih profil anak, wali tetap langsung berada di `ProfilScreen`.)*
- **Kartu `Pulau` (`TopikSheet`) disederhanakan:** mengetuk `Pulau` di peta tetap membuka kartu `Pulau` berisi 3 titik progres (`Kenalan · Latihan · Mercusuar`) + **1 tombol utama `MAIN` khusus `Pulau` itu** + tombol kecil putar ulang `Intro Pulau`.
  - Titik tahap yang sudah terbuka tetap bisa diketuk langsung untuk mengulang tahap tersebut (termasuk mengulang `Kenalan` dengan pintasan `"Langsung latihan"` dari Tiket 04).
  - Bila `Mercusuar` sudah menyala (`mastered`), `MAIN` kartu `Pulau` menjalankan `Latihan Ulang` tanpa pernah memadamkan `Mercusuar`.
  - Metadata teknis `BuktiSkill` (`versiKebijakan`, `versiButir`, `bantuan`) dipindahkan khusus ke `ProgresWaliScreen`.

### 3. Tiga `Wilayah` `Samudra Angka` & Aturan Target Tombol `MAIN`
- **Resmikan 3 `Wilayah` di [GLOSSARY.md](../../../GLOSSARY.md) & model `Topik`:** dalam **satu peta `Samudra Angka` yang menyambung** (bukan 3 peta terpisah agar siswa kelas besar yang mengulang topik awal tidak merasa diasingkan), dengan transisi atmosfer & penanda wilayah halus saat menggulir:
  - **Teluk Pagi** (`Fase A`, Kelas 1–2): `T01`–`T05`
  - **Selat Ramai** (`Fase B`, Kelas 3–4): `T06`–`T09`
  - **Lautan Bintang** (`Fase C`, Kelas 5–6): `T10`–`T12`
- **Perbaikan prioritas rekomendasi `MAIN` (`LearningPathService.rekomendasi`):**
  1. Lanjutkan `sesiLesson` / `sesiMastery` yang belum selesai.
  2. Topik berstatus `perluLatihan` ber-`urutan` terendah.
  3. **Baru (perbaikan *edge case* siswa kelas atas):** `Pulau` terbuka (`belumDiuji` / `siapLanjut`) mulai dari **jangkar `PaketKelas.untuk(siswa.kelas)` ke atas** terlebih dahulu (mis. Kelas 5 → `T10` → `T11` → `T12`), dan baru menyisir `Pulau` terbuka di bawah jangkar kelas setelah semua `Pulau` di kelasnya ke atas punya `Mercusuar` menyala (siswa tetap bebas mengetuk `Pulau` mana pun secara manual).
  4. **Kondisi 12/12 `Mercusuar` menyala:** tombol `MAIN` berubah menjadi **`Jelajah Ulang`** (memilih 1 `Pulau` secara rotasi untuk `Periksa ulang` retensi atau latihan bebas).

### 4. Momen Petualangan di Peta & Transisi Antar-Layar
- **Pemisahan 1 Viewport 3D `Numi` + `Pijar` vs Perahu 2.5D (aman RAM 2 GB):**
  - **1 Viewport 3D `Numi` + `Pijar` menetap (*docked*, non-scroll)** di sudut/dermaga bawah peta (dekat tombol `MAIN`, lebih ringkas pada `Fase B–C` dibanding `Fase A`) agar `Set Pakaian`, `Aksesoris Pulau`, ekspresi, dan pendaran `Pijar` terlihat jelas tanpa meletakkan renderer 3D di dalam *scroll view*.
  - **Perahu layar 2.5D ringan** berlabuh di `Pulau` aktif pada kanvas peta yang digulir dan berlayar mulus menyusuri jalur kurva (`_PelukisJalur`) saat berpindah `Pulau`.
- **Pemetaan visual status `Pulau` (menggantikan `'⭐'`):**
  - Terkunci: `Kabut Lupa` pekat + ikon gembok + `Mercusuar` padam.
  - Terbuka (belum Mastery): kabut menipis, `Mercusuar` padam; target `MAIN` berpendar cincin kompas emas + tempat berlabuh perahu.
  - Lulus Mastery (`mastered`): `Kabut Lupa` tersingkap penuh + **`Mercusuar` menyala terang** dengan sorot cahaya lembut.
- **Sekuens perayaan kembali ke peta pasca-lulus Mastery (≤ 1,5 detik, *non-blocking*):** memusatkan `Pulau` yang baru lulus → `Kabut Lupa` menyibak → `Mercusuar` menyala → jalur ke `Pulau` berikutnya menyala emas → perahu 2.5D berlayar ke target baru. Jika anak langsung mengetuk apa pun, animasi langsung meloncat ke kondisi akhir. Pada `Mercusuar` ke-12, seluruh `Kabut Lupa` sirna disertai animasi `Numi` `bangga` + pendaran penuh `Pijar`.
- **Perilaku `Numi` & `Pijar` di peta:**
  - `Pijar` berpendar terang saat aktif, meredup hangat saat `streak terancam` (`mengantuk`), lembut saat >3 hari absen (`sedih`).
  - Mengetuk `Numi` 3D di peta memicu reaksi instan (`anim_senang`/`anim_semangat` + kilau `Pijar` + sapaan singkat, tanpa modal paksa).
  - Keramaian adaptif fase: `Fase A` mendapat sapaan hangat (auto-hilang 7 dtk); `Fase B–C` lebih hemat (hanya momen penting seperti `streak terancam` atau pasca-lulus `Pulau`).
- **Transisi `HasilSesiView` berfokus 1 tombol utama** (+ ikon kecil kembali ke peta di pojok atas):
  - Pasca-Diagnostik: tiba di peta dengan perahu sudah di `Pulau` rekomendasi pertama; `Intro Pulau` tidak memotong tampilan peta sebelum siswa menekan `MAIN`.
  - Lesson lulus (`≥ 3/5`): tombol **`Lanjut`** kembali ke peta (`MAIN` otomatis maju ke `Latihan` / `Nyalakan Mercusuar`).
  - Lesson gagal (`< 3/5`): tombol **`Coba lagi`** langsung 5 soal baru (melewati `Kenalan`, sesuai Tiket 04).
  - Mastery gagal (`< 5/5` atau `bantuan > 0`): tanpa hukuman, perahu tetap di `Pulau` yang sama, tombol **`Latihan lagi`** menuju remedial `L2`.
  - Mastery lulus (`5/5`, `bantuan == 0`): tombol **`Kembali ke Peta`** memicu sekuens perayaan ≤ 1,5 dtk; bila ada hadiah `Lemari Petualang`, tampilkan pratinjau ringkas di layar hasil + titik bercahaya di tombol `Lemari Petualang` peta tanpa pop-up paksa.

### 5. Kontrak Data & 3 *Seam* Modul Dalam (*Deep Modules*)
- **Katalog & Model Domain:**
  - `enum Wilayah { telukPagi, selatRamai, lautanBintang }` pada `Topik` (1:1 dengan `Fase.a/b/c`).
  - `IntroPulauSpec(topikId, langkah: [LangkahIntro, LangkahIntro])` dengan `(teksLayarTemplate, kunciAudioOgg, ekspresiNumi, intensitasPijar)` — dipasok naskahnya secara terpisah oleh Tiket 11 dan format audionya oleh Tiket 07.
  - `Set<String> introPulauDitonton` (default `{}` aman untuk profil JSON versi 5 lama; detail skema & sinkronisasi cloud dikunci di Tiket 09).
- **3 *Seam* Modul Dalam Flutter:**
  1. **`PanggungIntroPulau(spec, namaPanggilan, fase, onSelesai)`**: satu pintu pemutar `Intro Pulau` (latar 2.5D, 1 viewport 3D `NumiMascot`, 2 klip Ogg + *ducking* BGM, `Lewati` detik ke-0).
  2. **`PerayaanPetaTertunda`** (*one-shot event* pada state `NumiController`): membawa `{topikLulusId, topikTujuanBaruId, gantiWilayah}` dari kelulusan Mastery ke `SkillMapScreen` secara deterministik dan mudah diuji unit tanpa bergantung pada return value `Navigator.pop`.
  3. **`LearningPathService.rekomendasi`**: satu sumber kebenaran tunggal untuk target tombol `MAIN` peta, posisi berlabuh perahu, tombol `MAIN` kartu `Pulau`, dan mode `Jelajah Ulang` 12/12.
