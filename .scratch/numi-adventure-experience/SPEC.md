# Numi Adventure Experience — Spesifikasi Implementasi (`SPEC.md`)

> Disintesis dari seluruh 13 tiket Wayfinder (`01`–`13`, 100% *resolved*) pada [map.md](map.md) dan selaras dengan kosakata kanonik [GLOSSARY.md](../../GLOSSARY.md).

## 1. Visi Produk & Batas Keras
- **Pengalaman Inti:** Mengubah aplikasi belajar numerasi SD `Numi` menjadi petualangan hidup di `Samudra Angka` melintasi 3 `Wilayah` (*Teluk Pagi* `T01`–`T05`, *Selat Ramai* `T06`–`T09`, *Lautan Bintang* `T10`–`T12`) dan 12 `Pulau`, ditemani karakter **Numi** (gaya **Bell-Chibi Dinamis** terkunci) + kunang-kunang **Pijar** di atas latar 2.5D ber-animasi loop, narasi `Intro Pulau`, `Penjelasan Interaktif`, audio 3 lapisan, serta `Lemari Petualang` gratis berbasis progres belajar.
- **Hard Constraints:** 100% offline-first saat bermain (`NFR-006`, termasuk Web WASM lokal); mulus di Android API 26+ RAM 2 GB (`NFR-004`) & Web; VFX perayaan ≤ 1,5 dtk non-blocking (tombol `Lanjut` aktif detik ke-0; jawaban salah tidak dihukum); tanpa iklan/toko bayar; `DataBelajar` `versi: 5`, `sidikDataBelajar`, dan `firebase/firestore.rules` tetap 100% kompatibel mundur tanpa *breaking change*.

## 2. Arsitektur 6 *Deep-Module Seams* di `app/lib/`

| # | Seam / Modul | Lokasi Target di `app/lib/` | Tanggung Jawab Inti |
|---|---|---|---|
| 1 | **`NumiMascotStage`** | `features/mascot/numi_mascot_stage.dart` + `numi_interactive_25d_rig.dart` + `numi_mascot_contract.dart` | Satu *seam* tunggal menggantikan/membungkus `numi_mascot.dart` & `mascot_bubble.dart`. Menjalankan rig **Bell-Chibi Dinamis** (2-Bone IK + spring-damper, 7 ekspresi, kedip, bicara `sedangBicara`, ketuk/lompat gravitasi, tarik elastis, *swap* `Set Pakaian` & `Aksesoris Pulau`) dan siap menerima *drop-in* `assets/rive/numi_mascot.riv` (`rive ^0.14.11`, `Factory.flutter` default) tanpa mengubah layar fitur. |
| 2 | **`LatarSamudraHidup` & `LapisanVfxNumi`** | `core/widgets/latar_samudra_hidup.dart` + `core/widgets/lapisan_vfx_numi.dart` | Menggantikan `latar_numi.dart` & `latar_malam.dart`. 4 lapisan ringan (3 paket langit+laut per `Wilayah`, 12 siluet `Pulau` WebP `≤1080px`, ombak/awan/`Pijar` via `CustomPainter`, scrim WCAG AA di layar soal) + overlay VFX jawaban benar non-blocking ≤ 1,5 dtk (`Pijar` + konfeti + `+10 XP` melayang). Hapus `app/assets/images/` (`−4,28 MB`) & konversi `krayon/` ke WebP (`~−11 MB`). |
| 3 | **`LayananAudioNumi`** | `core/audio/layanan_audio_numi.dart` + `normalisasi_teks_numerasi.dart` | Audio 3 bus (`bgmBus` 4 track Ogg Opus, `sfxBus` 12 klip non-hukuman, `voiceBus` 24 klip `Intro Pulau` + 15 klip `Kenalan` `Fase A`; `flutter_soloud` + `audio_session` + `AppLifecycleListener`) + *ducking* BGM 20% + `flutter_tts` opsional ber-guard offline `id-ID` + `ValueListenable<bool> sedangBicara` + mute cepat anak & 3 slider Ruang Wali di `SharedPreferences`. |
| 4 | **`PanggungPenjelasanInteraktif`** | `features/interactive/panggung_penjelasan_interaktif.dart` + 5 widget manipulatif | 5 pola manipulatif *tap-first* (*Meja Benda*, *Papan Nilai Tempat & Susun Kolom* berkulit Rupiah, *Jalur Lompat*, *Papan Kelompok & Bagi Rata*, *Papan Potong Pecahan*) berprofil `Fase A` vs `Fase B–C`. Terpasang di `Kenalan` (`lesson_screen.dart`, 2–3 langkah) dan pembahasan salah (`pemutar_soal.dart` / `tampilan_soal.dart`, *In-Place Stage Swap*, `Lanjut` selalu aktif, maks. 1–2 ketukan ≤ 1,5 dtk). Kontrak deklaratif opsional pada `Lesson` (`daftar_lesson.dart`) & `Soal` (`generator_soal.dart`, 48/48 templat terpetakan). |
| 5 | **`PanggungIntroPulau` & `PerayaanPetaTertunda`** | `features/adventure/panggung_intro_pulau.dart`, `perayaan_peta_tertunda.dart`, `daftar_intro_pulau.dart` | `Intro Pulau` 2 ketukan (~10–15 dtk, `{nama}` di teks layar ketukan 1, audio Ogg netral-nama, auto 1× + `Lewati` detik ke-0 + putar ulang di `topik_sheet.dart`); refactor `home_shell.dart` & `skill_map_screen.dart` menghapus 2 tab bawah → 1 tombol `MAIN` (via `LearningPathService.rekomendasi`) + 2 tombol atas (`Progres` berisi gerbang wali tahan 3 dtk, `Lemari Petualang`) + sekuens peta `Kabut Lupa`→`Mercusuar`→perahu 2.5D ≤ 1,5 dtk non-blocking. |
| 6 | **`KatalogLemariPetualang` & `PreferensiPetualanganRepository`** | `domain/katalog_lemari_petualang.dart`, `data/repositories/preferensi_petualangan_repository.dart`, `features/wardrobe/lemari_petualang_screen.dart` | Unlock deterministik dari `DataBelajar` (1 `Aksesoris Pulau` saat selesai Lesson pertama di `Pulau` + 1 `Set Pakaian` saat lulus Mastery Test). Pilihan kostum aktif, `introPulauDitonton`, & `koleksiDilihat` disimpan di store Sembast lokal `preferensi-petualangan` per `profilId` (fallback `SharedPreferences` Web) — `DataBelajar` `versi: 5`, `sidikDataBelajar`, & `firebase/firestore.rules` 100% utuh. |

## 3. Rencana Eksekusi Bertahap (Vertical Slice → 12 Pulau)

1. **Fase 1 — Fondasi Visual & Aset (`NumiMascotStage` + `LatarSamudraHidup` + Optimasi Aset):**
   - Port rig Bell-Chibi Dinamis terkunci ke `app/lib/features/mascot/` di balik `NumiMascotStage` dan hubungkan ke `numi_mascot.dart` / `mascot_bubble.dart`.
   - Bangun `LatarSamudraHidup` + `LapisanVfxNumi` (≤ 1,5 dtk non-blocking), hapus `app/assets/images/` (`−4,28 MB`), dan konversi 6 PNG besar `app/assets/krayon/` ke WebP.
   - Uji `flutter analyze` & seluruh `app/test/` eksisting tetap hijau.
2. **Fase 2 — `Lemari Petualang` & Persistensi Lokal Aman-Sync:**
   - Implementasi `KatalogLemariPetualang` (unlock deterministik dari `DataBelajar`), `PreferensiPetualanganRepository` (Sembast store `preferensi-petualangan` per `profilId`), layar `LemariPetualangScreen`, serta indikator pijar hadiah baru.
   - Uji unit deterministik unlock + verifikasi `sidikDataBelajar` & test cloud sync eksisting 100% tidak berubah.
3. **Fase 3 — Reformasi `Samudra Angka`, Tombol `MAIN`, `Intro Pulau`, & `PerayaanPetaTertunda`:**
   - Sederhanakan `home_shell.dart` (hapus 2 tab bawah → 1 tombol `MAIN` + 2 tombol atas `Progres` & `Lemari Petualang`), tambahkan `LearningPathService.rekomendasi`.
   - Bangun `PanggungIntroPulau` (12 `IntroPulauSpec` dari Tiket 11), `PerayaanPetaTertunda` (`Kabut Lupa`→`Mercusuar`→perahu 2.5D ≤ 1,5 dtk), dan tombol putar ulang di `topik_sheet.dart`.
4. **Fase 4 — 5 Pola `Penjelasan Interaktif` (Gelombang 1: `T01`, `T02`, `T05` → Penuh 12 `Pulau`):**
   - Tambahkan kontrak deklaratif `LangkahPenjelasan` & `PenjelasanInteraktifSpec` pada `Lesson` & `Soal`.
   - Bangun ke-5 widget manipulatif *tap-first* + *In-Place Stage Swap* pada `lesson_screen.dart` (`Kenalan`) dan `pemutar_soal.dart` (pembahasan salah) untuk `T01`, `T02`, `T05` dulu (memverifikasi semua 5 pola ujung-ke-ujung), lalu lengkapi pemetaan seluruh `T03`, `T04`, `T06`–`T12` (48/48 templat).
5. **Fase 5 — `LayananAudioNumi` (3 Bus Audio + TTS Offline Guard + Ruang Wali):**
   - Pasang `flutter_soloud`, `audio_session`, `flutter_tts` + `normalisasiTeksNumerasi` + tombol mute anak & 3 slider volume di `progres_wali_screen.dart` + hubungkan `sedangBicara` ke mulut `NumiMascotStage` + bundel klip SFX/BGM/suara Ogg Opus (dimulai Gelombang 1 → 12 `Pulau`).
6. **Fase 6 — Verifikasi Akhir & Uji Perangkat:**
   - Jalankan `flutter analyze`, seluruh suite `flutter test` (unit + widget + integrasi alur penuh), `flutter build web --release`, serta `flutter build apk --release --split-per-abi` (saat JDK 17+ tersedia) & audit anggaran ukuran APK.
