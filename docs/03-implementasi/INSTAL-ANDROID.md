# Unduh dan pasang Numi di HP Android

Rilis terbaru: **Numi 0.3.0 QA Android** (`0.3.0+4`), tag `v0.3.0-qa.20261206`.

[Buka halaman Release terbaru (`v0.3.0-qa.20261206`)](https://github.com/h4yleyL33/numi/releases/tag/v0.3.0-qa.20261206) · [Arsip (`v0.2.2-qa.20261205`)](https://github.com/h4yleyL33/numi/releases/tag/v0.2.2-qa.20261205) · [Arsip (`v0.1.0-qa.20261119`)](https://github.com/h4yleyL33/numi/releases/tag/v0.1.0-qa.20261119)

## Mengunduh APK

1. Buka tautan Release di Chrome pada HP.
2. Masuk ke akun GitHub yang memiliki akses ke repositori `h4yleyL33/numi`. Repositori ini privat; jika muncul 404, pastikan akun yang dipakai memiliki akses.
3. Buka bagian **Assets**.
4. Ketuk **numi-0.3.0-qa-20261206.apk** dan tunggu unduhan selesai. Ukurannya sekitar **69,2 MB** (`72.544.394` byte, jauh lebih ringan dibanding prarilis `v0.1.0` 205 MB karena kompilasi AOT `--release` dan tree-shaking ikon 99,7%). Berkas Source code ZIP/TAR bukan aplikasi yang dapat dipasang di Android.

## Memasang dan membuka

1. Buka APK dari notifikasi unduhan atau folder Downloads/Unduhan.
2. Jika Android meminta izin pemasangan dari Chrome atau Files, pilih **Setelan**, lalu aktifkan **Izinkan dari sumber ini** untuk aplikasi pengunduh tersebut. Kembali ke pemasang dan pilih **Instal**. Nama menu dapat berbeda antar merek HP. [Panduan Google](https://support.google.com/pixelphone/answer/7391672?hl=en).
3. Setelah selesai, pilih **Buka**. APK ini memerlukan Android **8.0/API 26 atau lebih baru**.
4. Masuk ke Numi dengan akun Google wali. Login Google di Numi terpisah dari login GitHub untuk mengunduh APK.
5. Untuk mengambil profil dari pengujian sebelumnya, gunakan akun Google wali yang sama, lalu pilih **Sinkronisasi → Setujui/Sinkronkan sekarang** di layar pemilih profil. Setelah profil muncul, pilih profil tersebut. Akun Google lain memiliki daftar profilnya sendiri.

Jika Numi dengan penandatanganan yang sama sudah terpasang, Android dapat menawarkan pembaruan. Bila muncul konflik paket/tanda tangan, simpan pesan kesalahannya dan pastikan progres dicadangkan sebelum menghapus aplikasi lama.

## Jika Android menyebut developer belum diverifikasi

Pada perangkat yang menerapkan verifikasi developer Android, izin sumber unduhan saja mungkin belum cukup. Jika pesan ini muncul, gunakan [alur resmi Google untuk aplikasi developer yang belum diverifikasi](https://support.google.com/android/answer/17588095?hl=en). Proses tambahan tersebut dapat mencakup penundaan keamanan **24 jam**; kondisi ini bergantung pada perangkat dan kebijakan yang diterapkan.

## Pembaruan build lokal siap Demo UAS & QA (`v0.3.0-qa.20261206`, 6 Desember 2026)

Setelah penyelesaian seluruh tiket Peta 1 (13/13), Peta 2 (6/6), perbaikan kontras WCAG AA lintas 7 `JenisSoal` + layar fallback/hasil, ringkasan diagnostic & status retensi wali, perbaikan QA fisik `v0.2.1`–`v0.2.2`, serta penuntasan seluruh **19 temuan audit bug QA `v0.2.2`** pada `v0.3.0`, tersedia dua artefak APK lokal terbaru:

1. **APK Demo UAS Offline (direkomendasikan untuk demo langsung di HP Android tanpa internet/Firebase):**
   - Perintah: `flutter build apk --profile --no-pub --build-name=0.3.0 --build-number=4 --dart-define=NUMI_LOCAL_DEMO=true`
   - Berkas lokal: `app/build/app/outputs/flutter-apk/app-profile.apk`
   - Ukuran: `96.694.934` byte (`92,22 MB`, kompilasi AOT 60 fps, versi `0.3.0+4`)
   - SHA-256: `4267cc40577bcdc60e0df84f68f676c700fb1ded91e770a6626b071faf207f85`
   - Langsung membuka aplikasi penuh secara offline di Android 8.0/API 26+ tanpa memerlukan `google-services.json` atau login Google.
2. **APK Release QA Resmi (`v0.3.0-qa.20261206` — versi `0.3.0+4`, Login Google & Firestore `numi-imun` aktif):**
   - Perintah: `flutter build apk --release --no-pub --build-name=0.3.0 --build-number=4` *(dengan `app/android/app/google-services.json` proyek `numi-imun` lokal & sidik jari SHA-1 `d8:9d:b5:...` + SHA-256 `e9:61:ed:...` terdaftar pada Firebase Console `Numi Android`)*
   - Berkas lokal: `app/build/app/outputs/flutter-apk/numi-0.3.0-qa-20261206.apk` (salinan identik `app-release.apk`)
   - Ukuran: `72.544.394` byte (`69,18 MB`, kompilasi AOT release, tree-shaking ikon 99,7%)
   - SHA-256: `fcbf4ef7c2a7cf8e47a6935558e61c34a6de61248a153c8b2e64b10bf0322848`
   - Verifikasi APK (`aapt2` + `apksigner`): `versionCode=4`, `versionName=0.3.0`, `project_id = numi-imun`, `google_app_id = 1:262282560966:android:45eaa8dfe92a15af4cdec7`, dan `default_web_client_id` OAuth Google terverifikasi tertanam di dalam APK; penandatanganan debug valid (`SHA-1: d8:9d:b5:ea:fe:06:55:0a:66:fb:46:a1:77:fa:bd:97:82:86:ca:98`).
   - Perbaikan lengkap **19 bug audit QA** pada `v0.3.0`:
     - **Prioritas 1 (5 High):** menyegarkan `_sesi` setelah finalisasi Mastery sehingga *Pembahasan jawaban* langsung lengkap (#1); mengganti `SplashScreen` di bawah dialog aktif & mencegah tumpukan dialog *Ruang wali* (#2); mereset `PreferensiPetualangan` & membersihkan kostum/pin terkunci saat reset profil (#3); memperbaiki `becomingNoisy` agar BGM tidak mati permanen saat cabut earphone/Bluetooth (#4); menampilkan tombol *Selesaikan konflik* otomatis saat konflik sinkronisasi cloud terdeteksi pada startup (#5).
     - **Prioritas 2 (10 Medium/Medium-High):** menyelaraskan batas nama anak dengan 30 unit UTF-16 (`BatasUtf16Formatter`) agar nama ber-emoji tidak gagal simpan (#6); menunda konsumsi `perayaanPetaTertunda` sampai peta kembali aktif sehingga SFX mercusuar tidak gema ganda (#7); melonggarkan tinggi minimum `KotakKosong` agar pecahan tidak terpotong di skala font besar (#8); menghapus batas `.take(8)` pada jalur lompat KPK (#9); memakai KPK penyebut + `CustomPaint` + `FittedBox` pada pita perbandingan pecahan T09 (#10); memasang tombol Mute & narasi audio saat memutar ulang Intro Pulau dari ikon buku (#11); melarang tombol *MAIN* dan controller membuka topik terkunci walau ada checkpoint lama (#12); membersihkan konflik & menyembunyikan tombol konflik saat sinkronisasi cloud dimatikan (#13); mencegah BGM menyala terlambat saat aplikasi dijeda/mute di tengah pemuatan aset (#14); mengaktifkan `Semantics(onTap:)` + `GestureDetector.onTap` pada `TombolNumi` berwarna untuk TalkBack (#15).
     - **Prioritas 3 (4 Technical/Edge-Case):** memelihara & men-dispose `PageController` karosel lencana `ProgressScreen` (#16); mememoisasi inisialisasi audio, mencegah crash `ValueNotifier` setelah dispose, dan membebaskan buffer native SoLoud (#17); merotasi pulau pada mode *Jelajah Ulang* berdasarkan percobaan latihan ulang (#18); mereset future gagal inisialisasi Google Sign-In agar bisa dicoba ulang & memakai UTC kalender untuk `selisihHari()` anti-DST (#19).
   - Catatan upgrade: pengguna `v0.2.0` / `v0.2.1` / `v0.2.2` dapat langsung **Update** tanpa uninstall; pengguna `v0.1.0-qa.20261119` perlu uninstall versi lama terlebih dahulu karena tanda tangan mesin build berbeda.
3. **Web Release dengan Firebase `numi-imun`:**
   - Perintah: `flutter build web --release --no-pub --dart-define-from-file=firebase-web.local.json`
   - Status: lulus (`exit 0`, 61,1 detik, tree-shaking ikon 99,3%; `firebase-web.local.json` gitignored).
- Suite sebelum build: **221/221 tes lulus (40 berkas)**, `flutter analyze` bersih (`No issues found!`), dan `dart run tool/verifikasi_checkpoint_proses.dart` **3/3 LULUS**.

## Status pengujian (prarilis QA `v0.1.0-qa.20261119`)

Ini **prarilis QA dengan penandatanganan debug**, untuk pengujian terbatas. Konten masih menunggu validasi pendidik dan APK distribusi produksi belum disiapkan.

- Source UI dan aset aplikasi: commit `558a097` beserta commit dokumentasi rilis sesudahnya.
- Suite lengkap sebelum rilis: **154 tes lulus**, analyzer bersih.
- APK yang sama sudah dipasang pada AVD Android 35: dua lesson, mastery 5/5, pemulihan sesudah force-stop dan pembukaan hasil ulang tanpa reward ganda lulus. UI dan Firestore memuat 230 XP dan satu hasil mastery.
- Perangkat fisik, API 26/RAM 2–4 GB serta target waktu startup belum diverifikasi.
- SHA-256 APK: `a8d6897c8c8698ca8a16f5d1bdc5bc977aae38047209b44be05e5d36f84b6ebf`.

[Bukti pengujian Android](../04-pengujian/VERIFIKASI-RILIS.md#verifikasi-android-apk-terbaru).
