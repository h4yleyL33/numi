# Unduh dan pasang Numi di HP Android

Rilis terbaru: **Numi 0.2.2 QA Android** (`0.2.2+3`), tag `v0.2.2-qa.20261205`.

[Buka halaman Release terbaru (`v0.2.2-qa.20261205`)](https://github.com/h4yleyL33/numi/releases/tag/v0.2.2-qa.20261205) · [Arsip (`v0.2.1-qa.20261205`)](https://github.com/h4yleyL33/numi/releases/tag/v0.2.1-qa.20261205) · [Arsip (`v0.1.0-qa.20261119`)](https://github.com/h4yleyL33/numi/releases/tag/v0.1.0-qa.20261119)

## Mengunduh APK

1. Buka tautan Release di Chrome pada HP.
2. Masuk ke akun GitHub yang memiliki akses ke repositori `h4yleyL33/numi`. Repositori ini privat; jika muncul 404, pastikan akun yang dipakai memiliki akses.
3. Buka bagian **Assets**.
4. Ketuk **numi-0.2.2-qa-20261205.apk** dan tunggu unduhan selesai. Ukurannya sekitar **69,2 MB** (`72.544.394` byte, jauh lebih ringan dibanding prarilis `v0.1.0` 205 MB karena kompilasi AOT `--release` dan tree-shaking ikon 99,7%). Berkas Source code ZIP/TAR bukan aplikasi yang dapat dipasang di Android.

## Memasang dan membuka

1. Buka APK dari notifikasi unduhan atau folder Downloads/Unduhan.
2. Jika Android meminta izin pemasangan dari Chrome atau Files, pilih **Setelan**, lalu aktifkan **Izinkan dari sumber ini** untuk aplikasi pengunduh tersebut. Kembali ke pemasang dan pilih **Instal**. Nama menu dapat berbeda antar merek HP. [Panduan Google](https://support.google.com/pixelphone/answer/7391672?hl=en).
3. Setelah selesai, pilih **Buka**. APK ini memerlukan Android **8.0/API 26 atau lebih baru**.
4. Masuk ke Numi dengan akun Google wali. Login Google di Numi terpisah dari login GitHub untuk mengunduh APK.
5. Untuk mengambil profil dari pengujian sebelumnya, gunakan akun Google wali yang sama, lalu pilih **Sinkronisasi → Setujui/Sinkronkan sekarang** di layar pemilih profil. Setelah profil muncul, pilih profil tersebut. Akun Google lain memiliki daftar profilnya sendiri.

Jika Numi dengan penandatanganan yang sama sudah terpasang, Android dapat menawarkan pembaruan. Bila muncul konflik paket/tanda tangan, simpan pesan kesalahannya dan pastikan progres dicadangkan sebelum menghapus aplikasi lama.

## Jika Android menyebut developer belum diverifikasi

Pada perangkat yang menerapkan verifikasi developer Android, izin sumber unduhan saja mungkin belum cukup. Jika pesan ini muncul, gunakan [alur resmi Google untuk aplikasi developer yang belum diverifikasi](https://support.google.com/android/answer/17588095?hl=en). Proses tambahan tersebut dapat mencakup penundaan keamanan **24 jam**; kondisi ini bergantung pada perangkat dan kebijakan yang diterapkan.

## Pembaruan build lokal siap Demo UAS (5 Desember 2026)

Setelah penyelesaian seluruh tiket Peta 1 (13/13), Peta 2 (6/6), perbaikan kontras WCAG AA lintas 7 `JenisSoal` + layar fallback/hasil, ringkasan diagnostic & status retensi wali, dan pembersihan prototipe *throwaway*, tersedia dua artefak APK lokal terbaru:

1. **APK Demo UAS Offline (direkomendasikan untuk demo langsung di HP Android tanpa internet/Firebase):**
   - Perintah: `flutter build apk --profile --no-pub --build-name=0.2.2 --build-number=3 --dart-define=NUMI_LOCAL_DEMO=true`
   - Berkas lokal: `app/build/app/outputs/flutter-apk/app-profile.apk`
   - Ukuran: `96.531.090` byte (`92,06 MB`, kompilasi AOT 60 fps, versi `0.2.2+3`)
   - SHA-256: `0e0720418269628ee87c17b6f88f02839df5ef91f01587d4f4627a0fb6aacfd2`
   - Langsung membuka aplikasi penuh secara offline di Android 8.0/API 26+ tanpa memerlukan `google-services.json` atau login Google.
2. **APK Release QA Resmi (`v0.2.2-qa.20261205` — versi `0.2.2+3`, Login Google & Firestore `numi-imun` aktif):**
   - Perintah: `flutter build apk --release --no-pub --build-name=0.2.2 --build-number=3` *(dengan `app/android/app/google-services.json` proyek `numi-imun` lokal & sidik jari SHA-1 `d8:9d:b5:...` + SHA-256 `e9:61:ed:...` terdaftar pada Firebase Console `Numi Android`)*
   - Berkas lokal: `app/build/app/outputs/flutter-apk/numi-0.2.2-qa-20261205.apk` (salinan identik `app-release.apk`)
   - Ukuran: `72.544.394` byte (`69,18 MB`, kompilasi AOT release, tree-shaking ikon 99,7%)
   - SHA-256: `0b693f4f4780d3d0aa6e185bd8f43a34346bdc2f595b58b13a7d38e650b318b4`
   - Verifikasi APK (`aapt2` + `apksigner`): `versionCode=3`, `versionName=0.2.2`, `project_id = numi-imun`, `google_app_id = 1:262282560966:android:45eaa8dfe92a15af4cdec7`, dan `default_web_client_id` OAuth Google terverifikasi tertanam di dalam APK; penandatanganan debug valid (`SHA-1: d8:9d:b5:ea:fe:06:55:0a:66:fb:46:a1:77:fa:bd:97:82:86:ca:98`).
   - Perbaikan QA perangkat fisik pada `v0.2.1`–`v0.2.2`: memperbaiki layout kotak kosong (`KotakKosong`) dan kartu seret (`_KartuSeret`) agar selalu sejajar horizontal satu baris (deret angka `7, 8, [?], 10`, perbandingan `4 [<] 8`, dll.), membatasi plafon tinggi lompatan fisika Numi di `Lemari Petualang`, serta mengganti overscroll peta `Samudra Angka` menjadi `ClampingScrollPhysics` + lapisan penyambung tepi laut (`#1A345D`/`#5CCAD1`) agar latar global tidak pernah bocor saat mentok atas/bawah.
   - Catatan upgrade: pengguna `v0.2.0` / `v0.2.1` dapat langsung **Update** tanpa uninstall; pengguna `v0.1.0-qa.20261119` perlu uninstall versi lama terlebih dahulu karena tanda tangan mesin build berbeda.
3. **Web Release dengan Firebase `numi-imun`:**
   - Perintah: `flutter build web --release --no-pub --dart-define-from-file=firebase-web.local.json`
   - Status: lulus (`exit 0`, 61,1 detik, tree-shaking ikon 99,3%; `firebase-web.local.json` gitignored).
- Suite sebelum build: **201/201 tes lulus (39 berkas)**, `flutter analyze --no-pub` bersih, dan `dart run tool/verifikasi_checkpoint_proses.dart` **3/3 LULUS**.

## Status pengujian (prarilis QA `v0.1.0-qa.20261119`)

Ini **prarilis QA dengan penandatanganan debug**, untuk pengujian terbatas. Konten masih menunggu validasi pendidik dan APK distribusi produksi belum disiapkan.

- Source UI dan aset aplikasi: commit `558a097` beserta commit dokumentasi rilis sesudahnya.
- Suite lengkap sebelum rilis: **154 tes lulus**, analyzer bersih.
- APK yang sama sudah dipasang pada AVD Android 35: dua lesson, mastery 5/5, pemulihan sesudah force-stop dan pembukaan hasil ulang tanpa reward ganda lulus. UI dan Firestore memuat 230 XP dan satu hasil mastery.
- Perangkat fisik, API 26/RAM 2–4 GB serta target waktu startup belum diverifikasi.
- SHA-256 APK: `a8d6897c8c8698ca8a16f5d1bdc5bc977aae38047209b44be05e5d36f84b6ebf`.

[Bukti pengujian Android](../04-pengujian/VERIFIKASI-RILIS.md#verifikasi-android-apk-terbaru).
