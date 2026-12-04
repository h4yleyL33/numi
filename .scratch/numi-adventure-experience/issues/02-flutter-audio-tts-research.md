# Evaluasi Paket Audio Offline (SFX, BGM) & Suara Narasi/Pembaca Soal di Flutter 3.47

Type: research
Status: resolved

## Question

Kombinasi paket audio dan suara pembaca teks mana di ekosistem Flutter 3.47 / Dart 3.13 yang paling tepat untuk 3 lapisan audio *Numi Adventure Experience* (SFX interaksi/perayaan, BGM tenang loop, dan suara narasi `Intro Pulau` + pembaca soal)?

Fokus investigasi terhadap sumber primer (dokumentasi resmi, `pub.dev`, repo sumber):
1. Paket audio SFX + BGM (`flutter_soloud`, `audioplayers`, `just_audio`, `flame_audio`): latensi SFX rendah (instan saat jawaban benar), dukungan loop mulus BGM, pemutaran simultan + *audio ducking* / kontrol volume terpisah, kompatibilitas Android API 26 + Web, serta overhead ukuran binary APK.
2. Pembaca soal & narasi Bahasa Indonesia (`flutter_tts` vs pre-generated OGG/Opus offline vs hybrid): apakah `flutter_tts` mendukung suara `id-ID` secara offline di Android API 26 dan Web, kendala umum suara TTS robotik/tidak terpasang di HP Android murah, serta estimasi ukuran file untuk 12 `Intro Pulau` (10–15 detik × 12) dalam format Opus/OGG/MP3 mono 32–48 kbps.
3. Penanganan *audio focus* dan lifecycle aplikasi (pause otomatis saat app ke background / force-stop / mute).

## Answer

Laporan lengkap dengan tabel perbandingan, kalkulasi anggaran APK, dan sitasi sumber primer tersedia di [02-flutter-audio-tts.md](../research/02-flutter-audio-tts.md).

### Rekomendasi Utama untuk Tiket 07
1. **Engine SFX + BGM + Narasi `Intro Pulau`:** Gunakan **`flutter_soloud` (`^5.4.3`)** (dengan pustaka Xiph bawaan tetap aktif untuk Ogg Opus) dipasangkan dengan **`audio_session` (`^0.2.4`)** dan **`AppLifecycleListener`** bawaan Flutter.
   - Satu engine native (`dart:ffi` + WASM) memberi latensi SFX instan (`LoadMode.memory`), streaming BGM/narasi hemat RAM di perangkat 2 GB (`LoadMode.disk`), *sample-accurate gapless loop*, 3 *mixing bus* terpisah (`bgm`, `sfx`, `voice`), `fadeVolume()` native untuk *audio ducking* halus, dan pemutaran Ogg Opus seragam di Android API 26 maupun semua browser Web (termasuk Safari < 18.4).
   - `audioplayers` terkendala celah loop Android `MediaPlayer` dan tidak mendukung `lowLatency` di Web; `just_audio` (Media3/ExoPlayer) kurang cocok untuk SFX bertumpuk cepat dan lebih berat di RAM saat multi-instance; `flame_audio` menarik dependensi `flame` yang berada di luar ruang lingkup.
2. **Strategi Suara Narasi & Pembaca Soal (Hybrid Offline-First):**
   - **12 `Intro Pulau`:** **Pre-generated Ogg Opus mono 32 kbps** (atau 48 kbps bila disisipi *ambience*) — total hanya **~0,5–1,1 MB**, 100% offline, hangat, ekspresif, dan bebas risiko HP tanpa paket suara `id-ID`.
   - **Pembaca soal dinamis (`GeneratorSoal`):** **`flutter_tts` (`^4.2.5`) sebagai fitur bantu opsional** dengan verifikasi ketat suara lokal `id-ID` (`isLanguageInstalled("id-ID")` + `getVoices` `network_required == false` di Android; `<queries> TTS_SERVICE` di `AndroidManifest.xml`), normalizer teks matematika, dan *graceful degradation* senyap (tanpa error/tautan keluar di layar anak) bila suara offline `id-ID` tidak tersedia.
3. **Anggaran Ukuran & Catatan Kritis:**
   - Total aset Ogg Opus (12 `Intro Pulau` + 15–20 SFX + 2–4 BGM loop 75 dtk) hanya **~2,25–3,87 MB**; ditambah overhead binary plugin (`~0,8–3,0 MB`) menjadi **~3,1–6,9 MB** (~4–8% dari pagu APK 80–100 MB). Tetapkan pagu **≤ 5 MB** khusus aset audio pada Tiket 07.
   - **Caveat:** Wajib uji fallback OpenSL ES vs AAudio `flutter_soloud` di perangkat fisik Android 8.0 (API 26), dan di Flutter Web biarkan `flutter_soloud` menggunakan fallback single-thread bawaan `init_soloud.js` agar `Cross-Origin-Opener-Policy: same-origin-allow-popups` tetap kompatibel dengan popup `google_sign_in`.
