# Keputusan Arsitektur Audio 3 Lapisan (SFX, BGM, dan Strategi Suara Narasi/Soal)

Type: grilling
Status: resolved
Blocked by: 02, 05

## Question

Berdasarkan hasil riset paket audio/TTS (Tiket 02) dan kebutuhan 12 `Intro Pulau` (Tiket 05), bagaimana arsitektur final 3 lapisan audio Numi?

Keputusan yang perlu dikunci dalam tiket ini:
1. Paket audio terpilih untuk SFX + BGM (termasuk 3 `Wilayah` *Teluk Pagi*, *Selat Ramai*, *Lautan Bintang* dari Tiket 05) dan strategi suara untuk `Intro Pulau` (2 klip Ogg Opus pendek per `Pulau` = 24 klip netral-nama sesuai kontrak `IntroPulauSpec` Tiket 05), pembaca soal dinamis, serta panduan langkah `Penjelasan Interaktif` (`LangkahPenjelasan.teksSuara`/`kunciAudio` dari Tiket 04 — auto-baca pada `Fase A` `T01`–`T05`, tombol opsional pada `Fase B–C` `T06`–`T12`): TTS murni vs pre-generated audio OGG/Opus vs hybrid.
2. Kebijakan *audio ducking* & prioritas (mis. BGM mengecil otomatis saat `Intro Pulau`/pembaca soal berbicara; tidak ada buzzer keras saat salah — hanya nada lembut penyemangat).
3. Kontrol mute/volume yang ramah anak (1 ikon speaker/suara mudah dijangkau) + pengaturan terpisah SFX/BGM/Suara di Ruang Wali terkonsolidasi (diakses lewat tahan 3 detik pada layar `Progres` sesuai Tiket 05), serta alokasi maksimal MB audio di APK.

## Answer

### 1. Stack Engine & Topologi 3 Bus Audio (`flutter_soloud`)
- **Dependensi yang dikunci:** `flutter_soloud: ^5.4.3` (mempertahankan Xiph Ogg/Opus bawaan), `audio_session: ^0.2.4`, `flutter_tts: ^4.2.5`, `AppLifecycleListener` bawaan Flutter, dan `shared_preferences` (sudah terpasang di `app/pubspec.yaml`).
- **Topologi 3 bus independen di `flutter_soloud`:**
  1. **`bgmBus` (`LoadMode.disk`, *gapless loop*, `setProtectVoice(true)`):** **4 track BGM loop** (~75 dtk/track, Ogg Opus 64 kbps stereo, total ~2,5 MB) — 1 BGM tenang `Samudra Angka` (Peta) + 3 BGM suasana khas 3 `Wilayah` (*Teluk Pagi* hangat-ceria, *Selat Ramai* petualangan ringan, *Lautan Bintang* tenang-magis) dengan *crossfade* halus.
  2. **`sfxBus` (`LoadMode.memory`, preloaded instan):** **12 klip SFX inti** (Ogg Opus 48 kbps mono, total ~0,2 MB): `tombol_ketuk`, `pilihan_pilih`, `jawaban_benar` (lonceng/kilau `Pijar` ≤ 1,2 dtk), `jawaban_salah_lembut` (2 nada marimba/kayu lembut — **tanpa buzzer keras**), `combo_pijar`, `langkah_manipulatif`, `kenalan_selesai`, `sesi_lulus`, `mercusuar_nyala` (*fanfare* hangat ≤ 1,5 dtk), `perahu_berlayar`, `numi_ketuk`, dan `lemari_pasang`.
  3. **`voiceBus` (`LoadMode.disk`, `setProtectVoice(true)`, `disposeSource()` pasca-putar):** seluruh klip narasi pra-rekam (Ogg Opus 32 kbps mono, 48 kHz).
- **Standar Produksi & Pagu Ukuran APK:** 1 karakter vokal hangat & konsisten (rekaman pengisi suara atau AI voiceover *build-time* — nol panggilan API runtime), seluruh aset dinormalisasi seragam di **-16 LUFS** dalam container Ogg Opus 48 kHz. Batas keras seluruh aset audio **≤ 5 MB** (estimasi nyata ~3,45–4,05 MB) sehingga total bersama binary plugin tetap **≤ 8 MB**.

### 2. Strategi Suara Hybrid Ramah `Fase A` & Pembaca Soal (`flutter_tts`)
- **Pra-rekam Ogg Opus 100% Offline (dijamin bersuara di semua perangkat):**
  - **24 klip `Intro Pulau`** (2 ketukan netral-nama per `Pulau` `T01`–`T12`, ~0,5–1,1 MB, dipasangkan dengan `{nama}` pada teks layar dari Tiket 05).
  - **~12–15 klip panduan tetap `Kenalan` khusus `Fase A` (`T01`–`T05`)** (~0,25 MB) agar siswa kelas 1–2 SD yang baru belajar membaca selalu mendengar panduan hangat meski HP Android murah tidak memiliki paket TTS lokal.
- **Pembaca Soal & Panduan Dinamis (`flutter_tts ^4.2.5`, *progressive enhancement*):**
  - Wajib *feature detection* ketat: cek `isLanguageInstalled("id-ID")` + filter `getVoices` (`locale` `id` & `network_required == false`) di Android (tambahkan `<queries><intent><action android:name="android.intent.action.TTS_SERVICE" /></intent></queries>` di `AndroidManifest.xml`); di Web dengarkan `voiceschanged` dengan preferensi `localService == true`.
  - Bila paket suara offline `id-ID` tidak tersedia: tombol *"Bacakan Soal"* disembunyikan diam-diam tanpa dialog error atau tautan keluar di layar anak (`NFR-006`).
  - **Aturan pemicu baca:**
    - `Lesson` & `Mastery` **`Fase A` (`T01`–`T05`) di Android** (bila `id-ID` offline tersedia): auto-baca sekali tiap soal baru dengan kecepatan baca lembut (~0,45) + tombol speaker kecil untuk ulang/henti.
    - **`Fase B–C` (`T06`–`T12`) & `Diagnostic`:** tidak auto-baca, hanya tombol speaker 1-ketuk opsional.
    - **Flutter Web:** selalu manual 1-ketuk (tidak pernah auto-baca demi kebijakan *autoplay* browser).
  - **Anti-tumpang-tindih (*instant cancel*):** setiap kali siswa memilih jawaban, mengetuk `Lanjut`, atau menekan `Kembali`, panggil henti seketika pada `flutter_tts` dan `voiceBus` agar audio tidak pernah bocor ke soal/layar berikutnya.

### 3. Kebijakan *Audio Ducking*, Interupsi & App Lifecycle
- **Ducking internal:** setiap kali `voiceBus` (`Intro Pulau` / `Kenalan` `Fase A`) atau `flutter_tts` mulai berbicara, turunkan `bgmBus` mulus ke **20%** (`fadeVolume` 250 ms) dan pulihkan ke level tersimpan (`fadeVolume` 400 ms) saat selesai/dibatalkan/error.
- **AudioFocus & Interupsi:** `audio_session` menangani telepon/notifikasi (`AudioInterruptionType.duck` / `pause`) dan headphone dicabut (`becomingNoisyEventStream` → jeda BGM & hentikan narasi).
- **App Lifecycle & Web Autoplay:** `AppLifecycleListener` menjeda BGM dan menghentikan narasi/TTS pada `onPause`/`onHide`, serta memulihkan BGM di `onResume` hanya jika tidak dalam kondisi mute. Di Flutter Web, inisialisasi `flutter_soloud` baru dipicu setelah gestur pengguna pertama (*tap/click*).

### 4. Kontrol Anak vs Ruang Wali & Preferensi Lokal
- **Area Anak:** 1 tombol mute/unmute cepat (`🔊`/`🔇`) di pojok atas layar sesi (`Intro Pulau`, `Kenalan`, `Lesson`, `Mastery`, `Diagnostic`) — menjaga batas maks. 2 ikon pojok bersama tombol kembali — serta 1 tombol mute cepat di dalam layar `Progres` (agar Peta `Samudra Angka` tetap bersih hanya `Progres` + `Lemari Petualang`). Tombol mute anak adalah ***master toggle* non-destruktif**: langsung membisukan seluruh 3 kanal (`setGlobalVolume(0.0)` + `flutterTts.stop()`) tanpa menghapus setelan 3 slider Ruang Wali; begitu dibuka kembali, komposisi volume Ruang Wali langsung pulih.
- **Ruang Wali (`ProgresWaliScreen`, gerbang tahan 3 detik dari `Progres`):** menyediakan **3 kanal terpisah (`Musik Latar`, `Efek Suara`, `Suara Narasi & Baca Soal`)** berupa tombol *on/off* + slider, serta indikator status ketersediaan paket suara offline `id-ID` perangkat (beserta panduan teks singkat bagi wali).
- **Default & Penyimpanan:** Default pemasangan awal **BGM 50%, SFX 100%, Suara 100%**, disimpan lokal per perangkat di `shared_preferences` (tidak disinkronkan ke Firestore).

### 5. Kontrak *Seam* Modul Dalam & Sinkronisasi Rive `Numi`
- **`LayananAudioNumi`** (satu *seam* tunggal yang membungkus `flutter_soloud`, `audio_session`, `flutter_tts`, `AppLifecycleListener`, dan `shared_preferences` — layar fitur tidak pernah mengimpor plugin audio langsung):
  - Menyediakan API tingkat domain: `putarBgmWilayah(Wilayah? wilayah)`, `putarSfx(SfxNumi sfx)`, `putarNarasiOgg(String kunciAudio)`, `bacakanTeks(String teks, {required Fase fase, bool paksaManual})`, `hentikanSuara()`, `toggleMuteAnak()`, dan `aturVolumeWali(...)`.
  - Mengekspor **`ValueListenable<bool> sedangBicara`** (otomatis `true` saat `voiceBus` atau `flutter_tts` aktif berbicara, `false` saat selesai/batal/mute) yang langsung dibaca oleh `NumiMascotStage` untuk menggerakkan mulut `Numi` pada Rive `Layer_Interaction.sedangBicara`.
- **`normalisasiTeksNumerasi(String)`:** fungsi murni tanpa dependensi plugin yang mengubah simbol numerasi (`+`, `−`, `×`, `÷`, `=`, `<`, `>`, pecahan `a/b`, format `Rp`, kotak kosong `...` / `?`) menjadi frasa Bahasa Indonesia alami yang mudah di-unit-test.
