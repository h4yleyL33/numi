# Unduh dan pasang Numi di HP Android

Rilis: **Numi 0.1.0 QA Android**, tag `v0.1.0-qa.20261119`.

[Buka halaman Release](https://github.com/h4yleyL33/numi/releases/tag/v0.1.0-qa.20261119)

## Mengunduh APK

1. Buka tautan Release di Chrome pada HP.
2. Masuk ke akun GitHub yang memiliki akses ke repositori `h4yleyL33/numi`. Repositori ini privat; jika muncul 404, pastikan akun yang dipakai memiliki akses.
3. Buka bagian **Assets**.
4. Ketuk **numi-0.1.0-qa-20261119.apk** dan tunggu unduhan selesai. Ukurannya sekitar **205 MB**. Berkas Source code ZIP/TAR bukan aplikasi yang dapat dipasang di Android.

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
   - Perintah: `flutter build apk --profile --no-pub --dart-define=NUMI_LOCAL_DEMO=true`
   - Berkas lokal: `app/build/app/outputs/flutter-apk/app-profile.apk`
   - Ukuran: `96.610.038` byte (`92,1 MB`, kompilasi AOT 60 fps)
   - SHA-256: `78ab85693cba5571462ab17c4d5810a410459b80f4fe45150228d17a5bbbaaa8`
   - Langsung membuka aplikasi penuh secara offline di Android 8.0/API 26+ tanpa memerlukan `google-services.json` atau login Google.
2. **APK Release lokal:**
   - Perintah: `flutter build apk --release --no-pub`
   - Berkas lokal: `app/build/app/outputs/flutter-apk/app-release.apk`
   - Ukuran: `72.541.122` byte (`69,2 MB`)
   - SHA-256: `8d2bf23e54b64e9138a2468e9ccdc78203cb0bcf15b45d2b0c89c0ce7bbfeb69`
   - Catatan: build release tetap memberlakukan autentikasi Firebase Auth wajib (`!demo || kReleaseMode`) dan menggunakan `signingConfigs.getByName("debug")` tanpa `android/app/google-services.json` lokal. Untuk distribusi resmi di GitHub Releases dengan login Google & Firestore aktif, tambahkan SHA-1/SHA-256 mesin build ke Firebase Console (`numi-imun` → `id.ac.unpad.numi.numi`) lalu tempatkan berkas `google-services.json` terbaru sebelum membangun ulang.
3. **Web Release dengan Firebase `numi-imun`:**
   - Perintah: `flutter build web --release --no-pub --dart-define-from-file=firebase-web.local.json`
   - Status: lulus (`exit 0`, 61,1 detik, tree-shaking ikon 99,3%; `firebase-web.local.json` gitignored).
- Suite sebelum build: **197/197 tes lulus (38 berkas)**, `flutter analyze --no-pub` bersih, dan `dart run tool/verifikasi_checkpoint_proses.dart` **3/3 LULUS**.

## Status pengujian (prarilis QA `v0.1.0-qa.20261119`)

Ini **prarilis QA dengan penandatanganan debug**, untuk pengujian terbatas. Konten masih menunggu validasi pendidik dan APK distribusi produksi belum disiapkan.

- Source UI dan aset aplikasi: commit `558a097` beserta commit dokumentasi rilis sesudahnya.
- Suite lengkap sebelum rilis: **154 tes lulus**, analyzer bersih.
- APK yang sama sudah dipasang pada AVD Android 35: dua lesson, mastery 5/5, pemulihan sesudah force-stop dan pembukaan hasil ulang tanpa reward ganda lulus. UI dan Firestore memuat 230 XP dan satu hasil mastery.
- Perangkat fisik, API 26/RAM 2–4 GB serta target waktu startup belum diverifikasi.
- SHA-256 APK: `a8d6897c8c8698ca8a16f5d1bdc5bc977aae38047209b44be05e5d36f84b6ebf`.

[Bukti pengujian Android](../04-pengujian/VERIFIKASI-RILIS.md#verifikasi-android-apk-terbaru).
