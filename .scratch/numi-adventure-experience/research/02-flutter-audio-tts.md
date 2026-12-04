# Riset Paket Audio Offline (SFX, BGM) & Suara Narasi/Pembaca Soal di Flutter 3.47

- **Tiket:** [02-flutter-audio-tts-research.md](../issues/02-flutter-audio-tts-research.md)
- **Target proyek:** Numi (`app/pubspec.yaml`: Dart `^3.13.4` / Flutter 3.47; `app/android/app/build.gradle.kts`: Android `minSdk = 26`, RAM 2 GB; Web dengan `google_sign_in: ^7.2.0`; 100% *offline-first*; target APK release ~80–100 MB; tanpa migrasi ke Flame).
- **Lapisan audio yang dievaluasi:**
  1. **SFX interaksi & perayaan** (instan tanpa jeda terasa saat jawaban benar/confetti ≤ 1,5 dtk, nada lembut saat jawaban salah, interaksi `Numi`/`Pijar`, buka `Lemari Petualang`).
  2. **BGM tenang loopable** (`Samudra Angka` & suasana wilayah `Pulau`).
  3. **Suara narasi `Intro Pulau` (12 Pulau) & pembaca soal dinamis** (Bahasa Indonesia `id-ID`, ramah siswa SD kelas 1–6).

---

## Ringkasan Rekomendasi (Untuk Tiket 07)

1. **Engine SFX + BGM + Narasi `Intro Pulau`:** **`flutter_soloud` (`^5.4.3`)** + **`audio_session` (`^0.2.4`)** + `AppLifecycleListener` bawaan Flutter.
   - Satu engine native (`dart:ffi` + WASM) dengan latensi SFX instan (`LoadMode.memory`), streaming BGM/narasi hemat RAM (`LoadMode.disk`), *sample-accurate gapless loop*, *mixing bus* terpisah (`bgm`, `sfx`, `narasi`), `fadeVolume()` native untuk *audio ducking* halus, serta decoder Xiph Ogg/Opus bawaan sehingga aset `.ogg` (Opus) berjalan seragam di Android API 26 dan seluruh browser Web.
2. **Strategi Suara Narasi & Pembaca Soal:** **Hybrid Offline-First**:
   - **12 `Intro Pulau` (narasi cerita):** **Pre-generated audio offline dalam format Ogg Opus mono 32 kbps** (atau 48 kbps bila disisipi *ambience* halus), diputar lewat `flutter_soloud` (`LoadMode.disk`). Total ukuran hanya **~0,5–1,1 MB** untuk seluruh 12 Pulau, 100% konsisten, hangat, ekspresif, dan bebas ketergantungan paket TTS perangkat.
   - **Pembaca soal dinamis (`GeneratorSoal`) & panduan singkat `Penjelasan Interaktif`:** **`flutter_tts` (`^4.2.5`) sebagai fitur bantu opsional (*progressive enhancement*)** dengan deteksi ketat ketersediaan suara lokal `id-ID` — wajib menyertakan *graceful degradation* (teks soal selalu terbaca jelas + tombol "Bacakan Soal" dinonaktifkan/menyediakan petunjuk ke wali bila paket offline `id-ID` tidak terpasang).
3. **Anggaran Total Audio (Aset + Binary):** **~3,1–6,9 MB** (sekitar 4–8% dari pagu APK 80–100 MB).

---

## 1. Perbandingan Paket Audio Flutter (SFX, BGM, & Narasi Pre-generated)

### Tabel Perbandingan

| Kriteria | `flutter_soloud` (`^5.4.3`) | `audioplayers` (`^6.8.1`) | `just_audio` (`^0.10.6`) | `flame_audio` (`^2.12.2`) |
|---|---|---|---|---|
| **Arsitektur & Backend** | C++ SoLoud + `miniaudio` via `dart:ffi` (Android/desktop) & Emscripten WASM + `AudioWorklet` / fallback `ScriptProcessorNode` (Web). Tanpa overhead MethodChannel. ([pub.dev](https://pub.dev/packages/flutter_soloud), [docs.page](https://docs.page/alnitak/flutter_soloud)) | Platform channel ke Android `MediaPlayer` / `SoundPool` (`PlayerMode.lowLatency`) & Web HTML5 `<audio>`. ([pub.dev](https://pub.dev/packages/audioplayers)) | Platform channel ke AndroidX Media3 (`ExoPlayer`) & Web HTML5 `<audio>` (`just_audio_web`). ([pub.dev](https://pub.dev/packages/just_audio)) | Wrapper di atas `audioplayers` + menarik paket inti `flame`. ([pub.dev](https://pub.dev/packages/flame_audio), [GitHub](https://github.com/flame-engine/flame/tree/main/packages/flame_audio)) |
| **Latensi SFX (jawaban benar instan)** | **Instan (sangat rendah)** lewat FFI + `LoadMode.memory` (PCM terdekode di RAM). Android API 27+ memakai AAudio; API 26 otomatis fallback aman ke OpenSL ES (`miniaudio`, `alnitak/flutter_soloud` #397). ([Flutter Cookbook](https://docs.flutter.dev/cookbook/audio), [miniaudio](https://github.com/mackron/miniaudio), [flutter_soloud](https://github.com/alnitak/flutter_soloud)) | Rendah di Android via `PlayerMode.lowLatency` (`SoundPool`) + `AudioPool`, **namun tidak didukung di Web**, tidak mengirim event *completion/duration*, dan `SoundPool` dibatasi **< 1 MB PCM terdekode** (~5,9 dtk stereo / ~11,8 dtk mono @ 44,1 kHz 16-bit). ([pub.dev](https://pub.dev/packages/audioplayers), [GitHub](https://github.com/bluefireteam/audioplayers)) | **Kurang ideal untuk SFX bertumpuk cepat** — tiap `AudioPlayer` membuka pipeline ExoPlayer/HTML5 terpisah; butuh pre-instantiate banyak player untuk memangkas jeda. ([pub.dev](https://pub.dev/packages/just_audio)) | Sama dengan `audioplayers` (`AudioPool` membungkus `audioplayers`). ([pub.dev](https://pub.dev/packages/flame_audio)) |
| **Gapless BGM Looping** | **Ya, native & presisi sampel** via `play(..., looping: true, loopingStartAt: Duration)` (termasuk saat streaming `LoadMode.disk`). ([pub.dev API](https://pub.dev/documentation/flutter_soloud/latest/flutter_soloud/flutter_soloud-library.html), [Flutter Cookbook](https://docs.flutter.dev/cookbook/audio)) | **Ada celah hening di Android `MediaPlayer`** (`ReleaseMode.loop` sering berjeda di titik sambung); `SoundPool` tak bisa dipakai untuk BGM karena batas 1 MB. ([GitHub](https://github.com/bluefireteam/audioplayers)) | **Ya, native gapless** di Android via ExoPlayer `setLoopMode(LoopMode.one)`; di Web bergantung perilaku elemen `<audio>` browser. ([pub.dev](https://pub.dev/packages/just_audio)) | **Tidak gapless di Android** (`FlameAudio.bgm` tetap memakai `audioplayers` `MediaPlayer`). |
| **Multi-channel Mixing, Bus Volume & Ducking** | **Unggul (built-in mixer C++):** `createMixingBus()` (`Bus`) untuk kanal terpisah BGM/SFX/Narasi, `fadeVolume()` & `fadeGlobalVolume()` halus di native thread, `setProtectVoice()` melindungi BGM/narasi agar tak terpotong voice limit. ([Bus API](https://pub.dev/documentation/flutter_soloud/latest/flutter_soloud/Bus-class.html), [docs.page](https://docs.page/alnitak/flutter_soloud)) | Perlu mengelola banyak `AudioPlayer` secara manual; tidak ada `fadeVolume` native (harus polling `Timer` Dart yang rawan patah). | Mendukung `setVolume()` per instance, namun membuka banyak ExoPlayer boros RAM di perangkat 2 GB; tanpa `fadeVolume` native. | Hanya menyediakan `FlameAudio.bgm` + `AudioPool`; tanpa mixing bus maupun ducking fade native. |
| **Kompatibilitas Codec Ogg/Opus (API 26 + Web)** | **Seragam lintas platform:** membundel Xiph (`libogg`, `libvorbis`, `libopus`, `libflac`) + `dr_mp3` di native & WASM → file `.ogg` (Opus/Vorbis) berjalan identik di Android API 26 dan semua browser Web termasuk Safari < 18.4. ([pub.dev](https://pub.dev/packages/flutter_soloud), [docs.page](https://docs.page/alnitak/flutter_soloud)) | Bergantung decoder OS/browser: Android native mendukung Ogg Vorbis & MP3 di API 26, sedangkan dukungan container `.ogg` untuk Opus diperluas di Android 10 (API 29) dan Safari baru mendukung Ogg Opus di **Safari 18.4+** (macOS/iOS 18.4). ([Android Formats](https://developer.android.com/media/platform/supported-formats), [MDN](https://developer.mozilla.org/en-US/docs/Web/Media/Guides/Formats/Containers)) | Di Android, ExoPlayer/Media3 mengekstrak Ogg/Opus lebih konsisten daripada `MediaPlayer`, tetapi di Web tetap mewarisi batas HTML5 `<audio>` Safari < 18.4. | Sama dengan `audioplayers`. |
| **Android API 26 (RAM 2 GB) + Web + Dart 3.13 / Flutter 3.47** | `minSdk 21+`, Dart `>=3.11` (mendukung Native Build Hooks `hooks:` di Dart 3.13), Web JS & **WASM** (`init_soloud.js` otomatis fallback ke single-thread jika header COOP/COEP tidak dipasang). `LoadMode.disk` menjaga pemakaian RAM sangat rendah. ([pub.dev](https://pub.dev/packages/flutter_soloud), [docs.page](https://docs.page/alnitak/flutter_soloud)) | Dart `>=3.6.0`, mendukung Web & WASM sejak v6.0.0. Hemat RAM untuk sedikit player, tetapi Web kehilangan mode low-latency. ([pub.dev](https://pub.dev/packages/audioplayers)) | Dart `>=3.6`, AndroidX Media3 (mendukung AGP 9 di `0.10.6`), mendukung Web. Kurang efisien RAM jika banyak player paralel untuk SFX+BGM+Narasi di RAM 2 GB. ([pub.dev](https://pub.dev/packages/just_audio)) | **Diskualifikasi arsitektural:** menarik dependensi `flame`, bertentangan dengan batas ruang lingkup Numi (*tanpa migrasi ke Flame Engine*). ([GitHub](https://github.com/flame-engine/flame/tree/main/packages/flame_audio)) |
| **Overhead Ukuran Binary APK** | **~0,6 – 3,0 MB** untuk pustaka Xiph prebuilt + `libflutter_soloud_plugin.so` (tergantung ABI; split-per-ABI/AAB menjaga porsi per arsitektur tetap ringkas). Opsi `no_xiph_libs: true` tersedia bila memilih MP3/WAV saja. ([docs.page](https://docs.page/alnitak/flutter_soloud)) | **Sangat kecil (< 0,2 MB)** — hanya binding Kotlin/Java tipis ke API OS Android. | **Sedang (~1–3 MB DEX/resource)** — membundel AndroidX Media3 (`media3-exoplayer`), dan berisiko konflik versi Media3 jika dikombinasikan dengan plugin media lain. ([pub.dev](https://pub.dev/packages/just_audio), [GitHub](https://github.com/ryanheise/just_audio)) | **Tidak efisien** — menyertakan seluruh engine `flame` yang tidak terpakai. |
| **AudioFocus & Lifecycle** | Tidak mengelola Android AudioFocus secara internal → **dipasangkan dengan `audio_session` (`^0.2.4`)** + `AppLifecycleListener`. ([docs.page](https://docs.page/alnitak/flutter_soloud), [pub.dev](https://pub.dev/packages/audio_session)) | Built-in `AudioContextAndroid` untuk AudioFocus, tetap butuh `AppLifecycleListener` untuk pause background yang rapi. ([pub.dev](https://pub.dev/packages/audioplayers)) | Integrasi otomatis dengan `audio_session`. ([pub.dev](https://pub.dev/packages/just_audio)) | `FlameAudio.bgm` memiliki observer lifecycle sendiri, tetapi masih di atas `audioplayers`. |

### Temuan Kritis Spesifik Lingkungan Numi

1. **Rekomendasi resmi Flutter untuk audio interaktif:** Dokumentasi resmi [Flutter Audio Cookbook (`docs.flutter.dev/cookbook/audio`)](https://docs.flutter.dev/cookbook/audio) secara langsung merekomendasikan `flutter_soloud` untuk SFX latensi rendah, BGM *gapless loop*, dan kontrol volume halus.
2. **Stabilitas Android API 26 (`minSdk = 26` di Numi):** Android memperkenalkan AAudio pada API 26, namun implementasi awal AAudio di API 26 dikenal rawan bug vendor sehingga `miniaudio` (backend `flutter_soloud`) menaikkan ambang default AAudio ke API 27 dan melakukan pemeriksaan runtime untuk otomatis fallback ke **OpenSL ES** pada API 26 ([Android AAudio Docs](https://developer.android.com/ndk/guides/audio/aaudio/aaudio), [miniaudio](https://github.com/mackron/miniaudio), [flutter_soloud #397](https://github.com/alnitak/flutter_soloud)). Ini penting diverifikasi di perangkat fisik Android 8.0/8.1 saat fase kalibrasi.
3. **Kesesuaian `LoadMode` untuk perangkat RAM 2 GB:** Di `flutter_soloud`, SFX pendek dimuat dengan `LoadMode.memory` (25 detik total SFX mono 44,1 kHz 16-bit hanya memakan ~2,1 MB RAM), sedangkan BGM dan 12 `Intro Pulau` dimuat dengan `LoadMode.disk` (streaming dari file sementara tanpa menahan seluruh PCM di RAM, lalu di-`disposeSource()` setelah `Intro Pulau` selesai) ([docs.page](https://docs.page/alnitak/flutter_soloud)).
4. **Interaksi Web COOP/COEP dengan `google_sign_in: ^7.2.0`:** `flutter_soloud` v5 memakai `web/init_soloud.js` yang memilih `AudioWorklet` multi-thread *jika* server mengirim `Cross-Origin-Opener-Policy: same-origin` + `Cross-Origin-Embedder-Policy: require-corp`, dan **otomatis fallback ke mode single-thread (`ScriptProcessorNode`)** jika header tersebut tidak ada ([pub.dev](https://pub.dev/packages/flutter_soloud)). Karena Google Identity Services / popup `google_sign_in` di Web mensyaratkan `Cross-Origin-Opener-Policy: same-origin-allow-popups` (bukan `same-origin`, yang akan memblokir `window.postMessage`/`window.closed`) ([Google Identity Docs](https://developers.google.com/identity/gsi/web/guides/get-google-api-clientid)), mode fallback otomatis `flutter_soloud` v5 menjaga audio Web tetap jalan tanpa merusak alur login Google. Selain itu, inisialisasi/pemutaran pertama di Web tetap wajib dipicu setelah gestur pengguna (*tap/click*) demi kebijakan autoplay browser.

---

## 2. Evaluasi Suara Narasi `Intro Pulau` & Pembaca Soal Bahasa Indonesia (`id-ID`)

### A. Perilaku `flutter_tts` (`^4.2.5`) pada Android API 26 dan Web

`flutter_tts` membungkus `android.speech.tts.TextToSpeech` pada Android dan `window.speechSynthesis` (Web Speech API) pada Web; sejak v4.0.2 plugin ini juga sudah bermigrasi ke `js_interop` untuk kompatibilitas Flutter Web WASM ([pub.dev](https://pub.dev/packages/flutter_tts), [GitHub](https://github.com/dlutton/flutter_tts)).

**1. Apakah `flutter_tts` bekerja offline untuk `id-ID` di Android API 26?**
- **Ya, secara teknis bisa — TETAPI tidak dijamin tersedia di semua HP.** Mesin TTS Android (umumnya *Google Speech Services* / `com.google.android.tts` atau Samsung TTS) mendukung sintesis offline hanya jika paket data bahasa `id-ID` sudah terunduh di perangkat ([Android TextToSpeech Docs](https://developer.android.com/reference/android/speech/tts/TextToSpeech)).
- Pada Android API 21+ (termasuk API 26), setiap `Voice` memiliki properti `Voice.isNetworkConnectionRequired()` yang dikembalikan `flutter_tts.getVoices` lewat kunci `"network_required"` ([Android Voice Docs](https://developer.android.com/reference/android/speech/tts/Voice), [dlutton/flutter_tts](https://github.com/dlutton/flutter_tts)).
- `flutter_tts` juga menyediakan `isLanguageAvailable("id-ID")` dan metode khusus Android `isLanguageInstalled("id-ID")` untuk memverifikasi apakah data suara lokal benar-benar sudah terpasang ([pub.dev](https://pub.dev/packages/flutter_tts)).
- **Syarat Manifest Android 11+ (API 30+):** Meski `minSdk = 26`, target SDK modern menuntut blok `<queries>` untuk `android.intent.action.TTS_SERVICE` di `AndroidManifest.xml`; tanpa ini, Android 11+ gagal menemukan engine TTS sama sekali ([pub.dev](https://pub.dev/packages/flutter_tts)).

**2. Apa yang terjadi pada HP Android murah (RAM 2 GB / Android Go / OEM lokal) jika paket offline `id-ID` tidak terpasang?**
- `isLanguageAvailable("id-ID")` mengembalikan `LANG_MISSING_DATA` atau `LANG_NOT_SUPPORTED`, dan `isLanguageInstalled("id-ID")` mengembalikan `false` ([Android TextToSpeech Docs](https://developer.android.com/reference/android/speech/tts/TextToSpeech), [pub.dev](https://pub.dev/packages/flutter_tts)).
- Jika perangkat benar-benar **offline** (batasan keras Numi: 100% offline-first saat bermain):
  - `speak()` bisa **gagal senyap (tidak bersuara)**, melempar error sintesis, atau jatuh ke suara default perangkat (sering kali `en-US`) sehingga membaca kalimat Bahasa Indonesia dengan pelafalan Inggris yang membingungkan anak kelas 1–2 SD.
  - Suara TTS offline pada HP Android kelas entri juga kerap terdengar **datar/robotik**, kurang ekspresif untuk cerita petualangan, serta sering keliru melafalkan simbol matematika/pecahan jika teks tidak dinormalisasi (mis. `"3/4"`, `"×"`, `"−"` harus diubah ke `"tiga per empat"`, `"dikali"`, `"dikurangi"`).
  - Mengarahkan anak ke `ACTION_INSTALL_TTS_DATA` (Google Play / Pengaturan Sistem) **melanggar batas `NFR-006`** (*tanpa tautan keluar* di area bermain anak) dan tidak mungkin dilakukan dalam kondisi offline; karenanya instruksi unduh suara hanya boleh ada di ruang wali atau fallback diam-diam.

**3. Bagaimana perilaku `flutter_tts` untuk `id-ID` di Flutter Web?**
- Web Speech API (`window.speechSynthesis`) sepenuhnya bergantung pada daftar suara yang disediakan browser/OS ([MDN SpeechSynthesis](https://developer.mozilla.org/en-US/docs/Web/API/SpeechSynthesis)):
  - Daftar suara dimuat asinkron (`voiceschanged`), sehingga `getVoices()` sering mengembalikan array kosong pada pemanggilan awal ([MDN SpeechSynthesis](https://developer.mozilla.org/en-US/docs/Web/API/SpeechSynthesis)).
  - Properti `SpeechSynthesisVoice.localService` bernilai `false` untuk suara *remote/cloud* (seperti suara `"Google Bahasa Indonesia"` di Chrome desktop) — artinya suara tersebut **tidak berjalan offline** ([MDN SpeechSynthesisVoice](https://developer.mozilla.org/en-US/docs/Web/API/SpeechSynthesisVoice)).
  - Pada Firefox, Linux, Safari tertentu, atau perangkat tanpa paket suara OS `id-ID`, sering kali **tidak ada satu pun suara `id-ID` lokal**.
  - Metode `isLanguageInstalled()` adalah **Android-only** dan tidak berfungsi di Web ([pub.dev](https://pub.dev/packages/flutter_tts)).
  - Browser memblokir `speak()` dengan error `not-allowed` jika dipanggil otomatis tanpa interaksi tombol langsung dari pengguna.

### B. Perbandingan Strategi Suara: TTS Murni vs Pre-Generated vs Hybrid

| Dimensi | TTS Murni (`flutter_tts`) | Pre-Generated Penuh (OGG/Opus) | **Hybrid (Direkomendasikan)** |
|---|---|---|---|
| **12 `Intro Pulau` (narasi cerita)** | Robotik, rawan gagal/bisu saat offline di HP murah & Web. | Hangat, konsisten, 100% offline di Android API 26 & Web. | **Pre-generated Ogg Opus** untuk 12 `Intro Pulau` (dan frasa sapaan/pujian tetap `Numi`). |
| **Soal dinamis (`GeneratorSoal`)** | Bisa membaca kombinasi angka acak tanpa batas jika paket `id-ID` terpasang. | Mustahil merekam semua kombinasi angka acak (kecuali *concatenated speech* per kata yang kaku & rumit). | **`flutter_tts` opsional** + lapisan normalisasi teks matematika (`×` → `"dikali"`, pecahan → `"per"`) + deteksi suara offline `id-ID`. |
| **Kepatuhan 100% Offline-First** | **Gagal** untuk `Intro Pulau` jika HP belum mengunduh suara `id-ID`. | **100% patuh**, tetapi tidak bisa membacakan soal acak baru. | **Patuh:** seluruh cerita & pengalaman inti 100% offline; tombol "Bacakan Soal" muncul hanya saat suara `id-ID` terverifikasi (atau fallback visual tanpa mengganggu alur). |
| **Dampak Ukuran APK** | ~0,1 MB | ~0,5–1,1 MB untuk 12 `Intro Pulau` (sangat kecil). | **~0,5–1,1 MB** untuk 12 `Intro Pulau` + ~0,1 MB `flutter_tts`. |

---

## 3. Penanganan Android AudioFocus & App Lifecycle

1. **Android AudioFocus (API 26+):**
   - Mulai Android 8.0 (API 26), Android memperkenalkan `AudioFocusRequest` dengan **automatic ducking** saat aplikasi lain meminta `AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK`, kecuali jika `AudioAttributes` disetel ke `CONTENT_TYPE_SPEECH` atau `setWillPauseWhenDucked(true)` — dalam kasus itu sistem memanggil callback agar aplikasi melakukan *pause* alih-alih suara bicara saling tumpang tindih ([Android Audio Focus Docs](https://developer.android.com/media/optimize/audio-focus)).
   - Karena `flutter_soloud` tidak mengelola AudioFocus Android secara mandiri, gunakan **`audio_session` (`^0.2.4`)** untuk:
     - Konfigurasi `AndroidAudioAttributes(contentType: AndroidAudioContentType.music, usage: AndroidAudioUsage.game)` dan `AndroidAudioFocusGainType.gain`.
     - Mendengarkan `interruptionEventStream` → `AudioInterruptionType.duck` menurunkan volume bus BGM lewat `fadeVolume()` (mis. ke 25% dalam 200 ms); `AudioInterruptionType.pause` / `unknown` (telepon masuk, alarm, aplikasi lain) memanggil `setPause(handle, true)` / mute master sementara ([pub.dev audio_session](https://pub.dev/packages/audio_session)).
     - Mendengarkan `becomingNoisyEventStream` (headphone/Bluetooth tercabut) → pause BGM & narasi agar suara tidak tiba-tiba meledak di speaker kelas/rumah ([pub.dev audio_session](https://pub.dev/packages/audio_session)).
2. **Ducking Internal 3 Lapisan (BGM ↔ `Intro Pulau` / `flutter_tts`):**
   - **Saat `Intro Pulau` diputar (di dalam `flutter_soloud`):** turunkan volume `bgmBus` ke ~20–25% lewat `fadeVolume(..., Duration(milliseconds: 250))`, putar narasi di `voiceBus` (dengan `setProtectVoice(handle, true)`), lalu naikkan kembali `bgmBus` saat selesai/di-skip.
   - **Saat `flutter_tts` membacakan soal:** jangan hanya mengandalkan `speak(text, focus: true)` pada Android (karena permintaan AudioFocus di dalam proses yang sama bisa memicu callback pause pada `audio_session` aplikasi sendiri). Lebih aman dan deterministik mengendalikan ducking secara internal: turunkan `bgmBus` lewat `fadeVolume()` pada `startHandler`, lalu pulihkan pada `completionHandler`, `cancelHandler`, dan `errorHandler` ([dlutton/flutter_tts](https://github.com/dlutton/flutter_tts)).
3. **App Lifecycle (Background Pause, Force-Stop, & Mute):**
   - Gunakan **`AppLifecycleListener`** bawaan Flutter (`onPause`, `onHide`, `onInactive`, `onResume`, `onDetach`) di root controller audio ([Flutter AppLifecycleListener API](https://api.flutter.dev/flutter/widgets/AppLifecycleListener-class.html)):
     - **`onPause` / `onHide`:** segera pause seluruh suara aktif (`setPause` pada BGM/narasi + `flutterTts.stop()`) dan lepas sesi fokus (`session.setActive(false)`). Ini memastikan tidak ada audio "hantu" saat anak menekan tombol Home, berpindah aplikasi, atau layar dikunci.
     - **`onResume`:** aktifkan kembali `audio_session` dan lanjutkan BGM *hanya* jika status mute pengguna tidak aktif.
     - **`onDetach` / force-stop:** panggil `SoLoud.instance.deinit()` saat shutdown normal; saat force-stop OS langsung membunuh proses dan menutup handle audio native Android secara otomatis.
   - **Toggle Mute:** simpan preferensi mute/volume (master + 3 kanal BGM/SFX/Suara) di `shared_preferences` (sudah tersedia di `app/pubspec.yaml`), lalu terapkan instan via `SoLoud.instance.setGlobalVolume(0.0)` atau volume per `Bus` tanpa memutus posisi loop BGM.

---

## 4. Perhitungan Anggaran Ukuran APK (Audio Assets + Binary)

Rumus dasar: $\text{Ukuran (KB)} = \frac{\text{Bitrate (kbps)} \times \text{Durasi (detik)}}{8}$ (ditambah overhead container Ogg/MP3 ±3–5%).

Standar bitrate optimal **Opus (IETF RFC 6716)** untuk frame 20 ms ([RFC 6716](https://www.rfc-editor.org/rfc/rfc6716)):
- *Full-band speech* (mono): **28–40 kbps** (sweet spot: **32 kbps**).
- *Full-band mono music*: **48–64 kbps**; *full-band stereo music*: **64–128 kbps**.
- **Keunggulan gapless Ogg Opus (RFC 7845):** header `Pre-skip` dan `granule position` menandai jumlah sampel awal/akhir secara eksak di tingkat sampel 48 kHz sehingga loop BGM benar-benar *gapless* tanpa jeda padding frame seperti pada MP3 ([RFC 7845](https://www.rfc-editor.org/rfc/rfc7845)).

### Estimasi Rinci Ukuran File Audio

| Komponen Audio | Spesifikasi & Total Durasi | **Ogg Opus (Direkomendasikan)** | **MP3 (Pembanding Kualitas Setara)** |
|---|---|---|---|
| **12 `Intro Pulau`** (10–15 dtk × 12) | 120–180 dtk (2,0–3,0 menit), Mono | **32 kbps:** 480–720 KB → **~0,50–0,75 MB**<br>**48 kbps:** 720–1.080 KB → **~0,75–1,12 MB** | **48 kbps** (kualitas lebih kasar): ~0,75–1,12 MB<br>**64–96 kbps** (setara Opus 32 kbps): **~1,00–2,20 MB** |
| **UI & Celebration SFX Pack** (15–20 klip, 0,5–2 dtk) | ~20–30 dtk total, Mono | **48 kbps:** 120–180 KB + header → **~0,15–0,25 MB** | **64–96 kbps:** **~0,25–0,40 MB** |
| **BGM Tenang Loop — Skenario Hemat** (2 track × 75 dtk: Peta + Pulau) | 150 dtk (2,5 menit) | **48 kbps mono:** ~0,95 MB<br>**64 kbps stereo:** **~1,25 MB** | **96–128 kbps stereo:** **~1,85–2,50 MB** |
| **BGM Tenang Loop — Skenario Kaya** (4 track × 75 dtk: Peta + 3 wilayah *Teluk Pagi*, *Selat Ramai*, *Lautan Bintang*) | 300 dtk (5,0 menit) | **48 kbps mono:** ~1,85 MB<br>**64 kbps stereo:** **~2,50 MB** | **128 kbps stereo:** **~4,90 MB** |
| **Subtotal Aset Audio** | — | **~2,25 MB** (hemat) s.d. **~3,87 MB** (kaya) | **~3,10 MB** (hemat) s.d. **~7,50 MB** (kaya) |
| **Overhead Binary Plugin** | `flutter_soloud` (Xiph aktif) + `audio_session` + `flutter_tts` | **~0,8 – 3,0 MB** (split ABI di sisi bawah; fat APK di sisi atas) | Jika pakai `no_xiph_libs: true` + MP3: hemat ~0,6–3,0 MB binary, **tetapi aset MP3 membengkak +1–3,6 MB** (impas/lebih besar & kalah gapless). |
| **GRAND TOTAL AUDIO DI APK** | — | **~3,1 – 6,9 MB** (**~4–8%** dari pagu 80–100 MB) | **~3,6 – 8,5 MB** (bahkan dengan `no_xiph_libs: true`, tetap kalah gapless) |

> **Kesimpulan biaya-manfaat Xiph (`no_xiph_libs`):** Untuk Numi, **pertahankan pustaka Xiph bawaan `flutter_soloud`** (jangan aktifkan `no_xiph_libs: true`). Penghematan ukuran aset Ogg Opus dibandingkan MP3 kualitas setara menutupi overhead pustaka Xiph, sekaligus memberi *gapless looping* presisi sampel (RFC 7845) dan kompatibilitas penuh di Android API 26 serta seluruh browser Web (termasuk Safari < 18.4).

---

## 5. Rekomendasi Arsitektur Siap-Pakai untuk Tiket 07

1. **Dependensi yang dikunci:**
   - `flutter_soloud: ^5.4.3` — satu-satunya engine pemutar aset (SFX + BGM + 12 `Intro Pulau`).
   - `audio_session: ^0.2.4` — manajemen Android AudioFocus (`gain`, interupsi telepon/notifikasi, `becomingNoisy` saat headphone dicabut).
   - `flutter_tts: ^4.2.5` — khusus pembaca soal dinamis opsional (`id-ID`) dengan *feature detection* offline.
2. **Topologi 3 Bus di `flutter_soloud`:**
   - `bgmBus` (`LoadMode.disk`, `looping: true`, `setProtectVoice(true)`): menampung BGM `Samudra Angka` & wilayah `Pulau`.
   - `sfxBus` (`LoadMode.memory`, preloaded saat startup / masuk Pulau): menampung seluruh SFX interaksi & perayaan (≤ 1,5 dtk, nada lembut untuk jawaban salah — tanpa buzzer keras).
   - `voiceBus` (`LoadMode.disk`, `setProtectVoice(true)`): menampung audio `Intro Pulau` (di-`disposeSource()` setelah selesai) dan frasa pujian pre-generated bila ada.
3. **Kontrak Fallback Pembaca Soal (`flutter_tts`):**
   - Pada inisialisasi Android: cek `isLanguageInstalled("id-ID")` dan filter `getVoices` di mana `locale` mengandung `id` serta `network_required == "0"` / `false`. Tambahkan `<queries><intent><action android:name="android.intent.action.TTS_SERVICE" /></intent></queries>` di `AndroidManifest.xml`.
   - Pada Web: dengarkan `voiceschanged` dan cari suara `id-ID` (utamakan `localService == true`, atau izinkan hanya bila online & diminta eksplisit lewat klik tombol).
   - Jika suara `id-ID` offline tidak tersedia: sembunyikan/nonaktifkan tombol "Bacakan Soal" dengan elegan (tanpa dialog error atau tautan keluar di layar anak); sediakan indikator status + panduan singkat hanya di ruang wali.
   - Wajib memiliki **normalizer teks numerasi** sebelum `flutterTts.speak()` (mengubah simbol `+`, `−`, `×`, `÷`, `=`, pecahan `a/b`, dan satuan menjadi kata Bahasa Indonesia wajar).
4. **Pagu Ukuran Audio untuk Tiket 07:** tetapkan batas keras **≤ 5 MB untuk seluruh aset audio** (Ogg Opus: 32 kbps mono untuk 12 `Intro Pulau`, 48 kbps mono untuk SFX, 48 kbps mono atau 64 kbps stereo untuk 2–4 BGM loop) sehingga total bersama binary plugin tetap **≤ 8 MB**.
5. **Catatan Risiko untuk Prototipe / Kalibrasi Perangkat:**
   - Uji `flutter_soloud` pada perangkat fisik **Android API 26 (8.0) RAM 2 GB** (verifikasi fallback OpenSL ES vs AAudio, *cold-start init time*, dan tidak ada glitch saat ganti Pulau).
   - Uji **Flutter Web** dengan konfigurasi header `Cross-Origin-Opener-Policy: same-origin-allow-popups` untuk memastikan mode single-thread `init_soloud.js` berjalan mulus bersama `google_sign_in` tanpa console error atau blokir autoplay sebelum tap pertama.

---

## Sumber Primer

1. `flutter_soloud` package & versi (`5.4.3`): https://pub.dev/packages/flutter_soloud
2. `flutter_soloud` API Reference (`SoLoud`, `Bus`, `LoadMode`, `fadeVolume`): https://pub.dev/documentation/flutter_soloud/latest/flutter_soloud/flutter_soloud-library.html dan https://pub.dev/documentation/flutter_soloud/latest/flutter_soloud/Bus-class.html
3. `flutter_soloud` dokumentasi resmi (`no_xiph_libs`, `LoadMode`, Web `init_soloud.js` / fallback single-thread): https://docs.page/alnitak/flutter_soloud dan https://github.com/alnitak/flutter_soloud
4. Flutter Official Audio Cookbook (`flutter_soloud`): https://docs.flutter.dev/cookbook/audio
5. `miniaudio` (AAudio API 27+ & OpenSL ES fallback untuk API 26): https://github.com/mackron/miniaudio
6. Android NDK AAudio Guide: https://developer.android.com/ndk/guides/audio/aaudio/aaudio
7. `audioplayers` package & dokumentasi (`6.8.1`, `PlayerMode.lowLatency`, SoundPool/MediaPlayer): https://pub.dev/packages/audioplayers dan https://github.com/bluefireteam/audioplayers
8. `just_audio` package & repositori (`0.10.6`, AndroidX Media3/ExoPlayer, `LoopMode`): https://pub.dev/packages/just_audio dan https://github.com/ryanheise/just_audio
9. `flame_audio` package & `pubspec.yaml` (`2.12.2`): https://pub.dev/packages/flame_audio dan https://github.com/flame-engine/flame/tree/main/packages/flame_audio
10. `audio_session` package (`0.2.4`, `interruptionEventStream`, `becomingNoisyEventStream`): https://pub.dev/packages/audio_session
11. `flutter_tts` package & sumber (`4.2.5`, `isLanguageInstalled`, `network_required`, `focus`, `<queries> TTS_SERVICE`, Web `js_interop` WASM): https://pub.dev/packages/flutter_tts dan https://github.com/dlutton/flutter_tts
12. Android `TextToSpeech` & `Voice` API Reference (`LANG_MISSING_DATA`, `isNetworkConnectionRequired`): https://developer.android.com/reference/android/speech/tts/TextToSpeech dan https://developer.android.com/reference/android/speech/tts/Voice
13. Android Supported Media Formats (MP3, Vorbis, Opus, Ogg): https://developer.android.com/media/platform/supported-formats
14. Android Audio Focus & Automatic Ducking (API 26+): https://developer.android.com/media/optimize/audio-focus
15. Flutter `AppLifecycleListener` API Reference: https://api.flutter.dev/flutter/widgets/AppLifecycleListener-class.html
16. MDN Web Docs — Web Speech API (`SpeechSynthesis`, `SpeechSynthesisVoice.localService`, `voiceschanged`): https://developer.mozilla.org/en-US/docs/Web/API/SpeechSynthesis dan https://developer.mozilla.org/en-US/docs/Web/API/SpeechSynthesisVoice
17. MDN Web Docs — Media Container Formats (Ogg/Opus & Safari 18.4+): https://developer.mozilla.org/en-US/docs/Web/Media/Guides/Formats/Containers
18. IETF RFC 6716 (Definition of the Opus Audio Codec — speech/music bitrates): https://www.rfc-editor.org/rfc/rfc6716
19. IETF RFC 7845 (Ogg Encapsulation for the Opus Audio Codec — `Pre-skip` & `granule position` gapless): https://www.rfc-editor.org/rfc/rfc7845
20. Google Identity Services Web — COOP `same-origin-allow-popups`: https://developers.google.com/identity/gsi/web/guides/get-google-api-clientid
