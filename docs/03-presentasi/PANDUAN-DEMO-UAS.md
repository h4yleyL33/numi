# Panduan Demo UAS — Numi (*Samudra Angka*)

Dokumen ini disiapkan sebagai skenario **demo langsung 7–10 menit** di depan asisten praktikum/dosen penguji untuk menunjukkan implementasi nyata kebutuhan fungsional (`FR-001`–`FR-017`), arsitektur 60 fps, keamanan/kontras UI, serta bukti pengujian otomatis.

---

## 1. Persiapan Sebelum Demo (2 Menit)

### Opsi A — Demo di Laptop via Chrome (Paling Praktis & 100% Aman Offline)
Dari folder root `numi/`:
```powershell
.\demo-uas.ps1
```
- Aplikasi berjalan dengan `--dart-define=NUMI_LOCAL_DEMO=true` (penyimpanan lokal Sembast + SharedPreferences, **tidak bergantung Wi-Fi kampus**).
- Jika ingin memulai dari akun bersih (reset demo) di Chrome: buka DevTools → *Application* → *Clear site data*, lalu muat ulang.

### Opsi B — Demo di HP Android Fisik (APK Demo Offline AOT 60 FPS)
- Pasang berkas **`app/build/app/outputs/flutter-apk/app-profile.apk`** (kompilasi AOT `--profile` dengan `NUMI_LOCAL_DEMO=true`, langsung bisa didemokan offline di HP Android 8.0/API 26+ tanpa perlu login Google/internet).
- *(Catatan: `app-release.apk` menerapkan gerbang autentikasi Firebase Auth wajib pada mode rilis sesuai `NFR-006`, sehingga membutuhkan `google-services.json` proyek `numi-imun` dan koneksi internet saat login pertama.)*

---

## 2. Alur Demo Langsung (7 Menit)

| Menit | Fitur yang Didemokan | Poin Teknis & Kebutuhan yang Ditunjukkan |
| :---: | :--- | :--- |
| **0:00–1:00** | **Splash & Onboarding (`UC-008`)** | Cerita pembuka 3 adegan + form profil anak **Kelas 1–6** (menurunkan Fase A/B/C secara otomatis; menolak nama kosong / kelas di luar 1–6). Pilih mis. nama **Nadia**, **Kelas 1** *(atau Kelas 5–6 jika ingin langsung memperlihatkan topik lebih tinggi)*. |
| **1:00–2:00** | **Tes Penempatan / Diagnostic (`UC-001`)** | Jawab 1 blok soal adaptif — **tunjukkan tidak ada bocoran kunci/XP selama tes berlangsung** (`I03`). Pada layar hasil, tunjukkan bahwa **topik yang belum diuji tetap berstatus `Belum dicoba`** (tidak langsung diklaim dikuasai, `I07`), dan klik **Pembahasan jawaban** yang baru muncul setelah tes tersimpan. |
| **2:00–3:00** | **Peta `Samudra Angka` 2.5D & Navigasi `MAIN` (`UC-002`)** | Geser peta melintasi **3 `Wilayah`** (*Teluk Pagi* `T01`–`T05`, *Selat Ramai* `T06`–`T09`, *Lautan Bintang* `T10`–`T12`) dengan 12 `Pulau` isometrik unik dan bioma laut khas. Tunjukkan navigasi ramah anak: **1 tombol besar `MAIN`** (dari `LearningPathService.rekomendasi`) + 2 tombol atas (`Progres`, `Lemari`). |
| **3:00–4:30** | **`Intro Pulau` & `Penjelasan Interaktif` (`UC-003`, `UC-004`)** | Ketuk **`MAIN`** → **`Intro Pulau`** 2 ketukan singkat dengan rig vektor **`Numi`** (Bell-Chibi 2.5D + `Pijar`), header pil kontras, dan tombol **`Lewati`** aktif sejak detik ke-0. Lanjut ke tahap **`Kenalan`**: ketuk kerikil interaktif `1-2-3` lalu masuk latihan soal. **Coba 1 jawaban benar** (VFX konfeti + `+10 XP` non-blocking) dan **1 jawaban salah** (*In-Place Stage Swap* manipulatif visual, tanpa hukuman). |
| **4:30–5:30** | **Hadiah Progres & `Lemari Petualang` (`UC-007`)** | Selesaikan 1 lesson (5 soal) → tunjukkan `Aksesoris Pulau` terbuka deterministik di **`Lemari Petualang`** (100% gratis dari progres belajar, tanpa iklan/toko bayar sesuai `NFR-006`). Ganti kostum/aksesoris dan ketuk **`Numi`** (animasi lompat & ekspresi langsung bereaksi). |
| **5:30–6:30** | **Progres Anak & Ruang Wali (`UC-006`)** | Buka **`Progres`** (aktivitas XP, streak, lencana terpisah dari bukti mastery). Gulir ke bawah → ketuk **Untuk orang tua** → selesaikan **gerbang hitung orang tua** → tunjukkan **`Progres untuk wali`**: kemampuan per topik, status retensi/periksa ulang 5 hari, ringkasan diagnostic terstruktur, dan 3 slider volume audio + status TTS offline. |
| **6:30–7:30** | **Bukti Uji Otomatis & Crash-Recovery (Terminal)** | Jalankan `.\demo-uas.ps1 -Mode bukti` di terminal untuk memperlihatkan langsung **0 issue `flutter analyze`**, **197/197 tes lulus**, dan **probe crash-recovery 3/3 LULUS** (writer dimatikan paksa tanpa `close()`, snapshot `diagnostic`/`lesson`/`mastery` pulih identik). |

---

## 3. Jawaban Jujur & Siap Pakai untuk Pertanyaan Asisten Praktikum

1. **"Apakah bank soal sudah divalidasi guru SD?"**  
   *Jawaban jujur:* Belum — seluruh butir generator dan 6 paket pengantar saat ini secara eksplisit ditandai **`PENDING_EDUCATOR_REVIEW`** (`Soal.statusValidasi`) dan dicatat sebagai pekerjaan terbuka (`I06`/`I07`/`I10`) karena membutuhkan validator pendidik nyata. Dari sisi rekayasa perangkat lunak, kontrak versi butir (`versi`), kunci jawaban, pembahasan, dan pemetaan 48/48 templat `Penjelasan Interaktif` sudah lengkap dan teruji otomatis.
2. **"Kenapa saat demo tidak login Google? Bagaimana keamanan data antar akun?"**  
   *Jawaban:* Mode `NUMI_LOCAL_DEMO=true` hanya aktif pada build non-release (`!kReleaseMode`) khusus demo offline agar tidak terganggu jaringan. Pada build produksi/QA Android (`AkunApp` + `firebase/firestore.rules`), autentikasi Google wajib, cache Sembast dipisah per UID wali, dan aturan Firestore sudah teruji di Emulator + Firestore tim Jakarta (`asia-southeast2`) menolak akses lintas UID & anonim (`HTTP 403`).
3. **"Bagaimana membuktikan progres tidak hilang kalau HP mati di tengah soal?"**  
   *Jawaban:* Setiap respons disimpan transaksional di Sembast (`checkpoint`) dengan `commandId` idempoten (tidak menggandakan XP saat finalisasi ulang). Tunjukkan langsung hasil **`dart run tool/verifikasi_checkpoint_proses.dart`** (**3/3 LULUS**) dan dokumentasi uji force-stop AVD Android 35 di `docs/04-pengujian/VERIFIKASI-RILIS.md`.
4. **"Kenapa performa tetap ringan padahal 12 latar pulau penuh detail?"**  
   *Jawaban:* Seluruh ilustrasi vektor 4 lapis dipisah ke `RepaintBoundary` statis (`PelukisLatarStatisPulau`, `LatarLautStatisPetaPainter`, `PulauIsometrik25D` — 0 repaint/detik saat idle), nol `MaskFilter.blur` di karakter `Numi`, nol `computeMetrics()` per frame, dan dilindungi 6 tes arsitektur performa 60 fps (`app/test/widget/performa_60fps_arsitektur_test.dart`).
5. **"Di mana artefak perancangan & pengujian lengkapnya?"**  
   - **11 Diagram UML & ERD final:** `docs/02-perancangan/uml/final-2026-12-04/`
   - **Rekap pengujian & workbook QA 92 TC:** `docs/04-pengujian/RINGKASAN-HASIL.md`, `docs/04-pengujian/Numi-Test-Case-Workbook-v1.xlsx`, `docs/04-pengujian/VERIFIKASI-RILIS.md`
   - **Progres & daftar skill rekayasa:** `docs/03-implementasi/PROGRESS-SAAT-INI.md`
