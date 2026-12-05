# Pengujian Numi — hasil lokal

Pembaruan final 6 Desember 2026 (`v0.3.0-qa.20261206`): seluruh 40 berkas pengujian Flutter (**221 kasus uji individu**) lulus penuh pasca-penyelesaian seluruh 12 latar `Pulau` 4 lapis, poles `Intro Pulau`, perbaikan kontras WCAG AA lintas 7 `JenisSoal` + bilah kuis + layar fallback/hasil, ringkasan diagnostic & status retensi wali (`ProgresWaliScreen`), perbaikan QA fisik `v0.2.1`–`v0.2.2`, serta penuntasan seluruh **19 temuan audit bug QA** pada `v0.3.0` (pembahasan Mastery langsung terisi, SplashScreen bebas freeze & dialog Ruang Wali anti-tumpuk, reset Lemari & Intro saat reset profil, pemulihan BGM pasca-earphone/Bluetooth & anti-playback latar belakang, konflik cloud muncul otomatis saat startup & bersih saat dimatikan, batas nama anak 30 unit UTF-16 ramah emoji, anti-gema SFX perayaan peta, `KotakKosong` fleksibel untuk pecahan, jalur lompat KPK penuh hingga titik temu, pita pecahan T09 berbasis KPK & `CustomPaint`, tombol Mute + narasi pada putar ulang Intro Pulau, blokir pulau terkunci meski ada checkpoint lama, aksesibilitas TalkBack pada `TombolNumi`, preservasi karosel lencana `ProgressScreen`, pembersihan resource audio/SoLoud, rotasi pulau *Jelajah Ulang*, pemulihan error Google Sign-In, serta perhitungan streak aman DST). Detail rilis sebelumnya (17–19 November 2026) tersedia di [Verifikasi rilis Numi](VERIFIKASI-RILIS.md).

## Rekap eksekusi final (6 Desember 2026)

| Pemeriksaan | Perintah | Hasil |
|---|---|---|
| Analisis statis | `flutter analyze` | Exit 0 (`No issues found!`) |
| Suite uji Flutter lengkap | `flutter test --no-pub` | Exit 0 (`+221: All tests passed!`, 40 berkas: 22 berkas workbook 92 TC + 18 berkas lanjutan termasuk 60 fps, E2E 12 `Pulau`, kontras WCAG AA, retensi wali, regresi layout/lemari/overscroll, serta 20 tes regresi 19 bug audit QA `v0.3.0`) |
| Probe proses CLI Dart VM | `dart run tool/verifikasi_checkpoint_proses.dart` | Exit 0 (**3/3 LULUS**: `diagnostic`, `lesson`, `mastery` — writer dihentikan tanpa `close()`, snapshot, respons pertama, posisi, versi, dan urutan pulih identik) |
| Build Web Release (Demo & Firebase `numi-imun`) | `flutter build web --release --no-pub --dart-define-from-file=firebase-web.local.json` | Exit 0 (`√ Built build\web` dalam 61,1 detik, tree-shake ikon 99,3%; mode demo lokal + live Chrome E2E `0` console error) |
| Build APK Demo UAS Offline (AOT) | `flutter build apk --profile --no-pub --build-name=0.3.0 --build-number=4 --dart-define=NUMI_LOCAL_DEMO=true` | Exit 0 (`app-profile.apk`, `96.694.934` byte / `92,22 MB`, `0.3.0+4`, SHA-256 `4267cc40577bcdc60e0df84f68f676c700fb1ded91e770a6626b071faf207f85`) |
| Build APK Release QA (`v0.3.0-qa.20261206`) | `flutter build apk --release --no-pub --build-name=0.3.0 --build-number=4` (dengan `google-services.json` `numi-imun`) | Exit 0 (`numi-0.3.0-qa-20261206.apk` / `app-release.apk`, `72.544.394` byte / `69,18 MB`, `versionCode=4` / `0.3.0`, SHA-256 `fcbf4ef7c2a7cf8e47a6935558e61c34a6de61248a153c8b2e64b10bf0322848`, `default_web_client_id` & `apksigner` SHA-1 `d8:9d:b5:...` terverifikasi dan terdaftar di Firebase `numi-imun`) |

---

## Catatan historis baseline (11–12 November 2026)

Tanggal eksekusi ulang baseline: 2026-11-11. Branch workspace terverifikasi `codex/init-development`; workbook dan bukti masih lokal, belum dikomit. Catatan lama yang menyebut `rebuild/numi-mvp` sudah usang untuk branch saat ini.

## Ringkasan uji Flutter

| Ukuran | Hasil |
|---|---:|
| File test Flutter | 22 |
| Test case/deklarasi dipetakan di workbook | 92 |
| Test individual lulus menurut log | 138 |
| Fail | 0 |
| Status workbook untuk kasus Flutter dengan log | 92 Pass |
| Not Executed | 4 butir backlog |
| Suspended | 1 butir backlog |

Jalankan secara bertahap per file dengan `flutter test --no-pub --reporter expanded <file>`; seluruh 22 file mengakhiri log dengan `All tests passed!`. Rincian per-file, nama skenario dan bukti ada pada workbook serta `log/ringkasan-jalan.tsv` dan `log/*.log`.

Dua percobaan historis menjalankan suite penuh `flutter test --no-pub --reporter expanded` berhenti karena timeout tool pada 420 detik. Tidak diperlakukan sebagai kegagalan kasus; eksekusi per file menyelesaikan 138/138 tes.

## Verifikasi tambahan

- Rerun terbaru mencakup seluruh suite: `flutter test --no-pub --reporter expanded` exit 0, `00:29 +138: All tests passed!`; log `log/suite-full-retry-2026-11-11.log`. Ada dua proses suite penuh yang sama-sama lulus (00:24 dan 00:29), satu file log menyimpan hasil terakhir.
- Rerun per-file: 44 log PASS dalam `log/rerun-index.txt`; semuanya berisi `All tests passed!`. Termasuk unit/domain, state/controller, widget, dan data. Tidak dihitung sebagai tambahan ke 138 suite tests karena rerun mencakup kasus yang sama.
- `flutter analyze --no-pub`: exit 0, `No issues found! (ran in 12.9s)`; `log/verifikasi-analyze-rerun.log`.
- `flutter build web --no-pub`: exit 0; `Built build\\web`; runner statis terbaru menyimpan build 62 detik.
- `dart run tool/verifikasi_checkpoint_proses.dart`: exit 0; probe host menghentikan writer tanpa close lalu memulihkan diagnostic, lesson, mastery: 3/3 LULUS. Bukan verifikasi Android fisik.
- Hasil runner gabungan: `log/verifikasi-rerun-console.log`; analyze 13.7s, build web 62s, probe 4s, seluruhnya exit 0.
- Catatan historis 138 tes lulus di `docs/03-implementasi/VERIFIKASI.md`; juga memuat 114/103/93/72/59 sebagai hasil pada tahap terdahulu. Hasil pengulangan sekarang dibuktikan oleh log tanggal eksekusi di `log/`.

## Pengelompokan dan batas cakupan

Workbook membagi kasus ke 22 sheet `TC-*` dan indeks. Kasus model/repository/domain/state/controller/widget diberi FR/NFR, level unit/integrasi/komponen/regresi, black-box/white-box, serta tipe skenario positif/negatif. Backlog menandai validasi guru, pilot siswa, Firebase nyata dan perangkat Android fisik sebagai Not Executed; pemeriksaan proses pada host lulus tetapi validasi perangkat nyata masih Suspended. Reviewer dan tanggal review dibiarkan kosong karena tidak diketahui.

`docs/04-pengujian/README.md` dan `docs/PROJECT-STATUS.md` tidak ditemukan saat inventarisasi; pemetaan FR/NFR mengacu pada `prd/README.md` dan temuan test aktual.

## Bukti screenshot per langkah di workbook (2026-11-12)

Workbook `Numi-Test-Case-Workbook-v1.xlsx` memuat 4 kartu bukti untuk setiap dari 92 test case
(368 kartu, semua disisipkan langsung di sheet `Test Case N`, bukan tautan luar), plus 1 lampiran
screenshot demo alur web di `Test Case 1`.

| Langkah | Isi kartu | Sumber nyata |
|---|---|---|
| L1 | Berkas/baris kode test yang diuji + data uji | sumber `app/test/**.dart` apa adanya |
| L2 | Perintah + keluaran runner | `docs/04-pengujian/log/step-*.log` |
| L3 | Render layar nyata widget hasil eksekusi (golden) untuk test widget; jumlah assertion + baris hasil runner untuk test unit/data | `app/test/widget/goldens/*.png`; `log/step-*.log` |
| L4 | Rekap status, log, dan SHA-256 (32 nibble) log | manifest eksekusi |

Cara menghasilkan ulang:

1. `bash docs/04-pengujian/scripts/jalankan-test-per-file.sh` — menjalankan 22 file test satu per satu (`flutter test --no-pub --reporter expanded <file>`) dan menulis `log/*.log` + `log/ringkasan-jalan.tsv`. Hasil terakhir: 22/22 file exit 0, 138/138 test lulus, 0 gagal.
2. `bash docs/04-pengujian/scripts/perbarui-bukti-langkah.sh` — menghasilkan kartu bukti langkah dari sumber test/log/golden, mengoptimalkan PNG, melengkapi sel status langkah 4 yang kosong, membuat cadangan workbook, lalu menyisipkan kartu. Jalur Python 3.12 pada skrip perlu disesuaikan bila pindah mesin.

Catatan jujur soal metode:

- Kartu L3 untuk test widget dibuat dengan hook perekam sementara (`_g`) yang hanya menambah
  `matchesGoldenFile`; isi assertion test tidak diubah, dan setelah perekaman berkas test
  dikembalikan ke versi aslinya (`git status` bersih untuk `app/test/widget/*.dart`).
- Render golden tidak bit-stabil antar-jalankan karena aplikasi memakai `Random()` tanpa seed
  (konfeti, generator soal, companion, maskot), sehingga perekaman memakai mode
  `flutter test --update-goldens`. Yang ditampilkan adalah render nyata pada saat eksekusi.
- Kartu L1/L2/L4 selalu berasal dari berkas test dan log eksekusi apa adanya; tidak ada
  gambar mockup, dummy, atau bukti yang direkayasa.
- `app/test/flutter_test_config.dart` memuat font Roboto/MaterialIcons agar render golden berisi
  teks asli, bukan kotak placeholder; berkas ini tidak mengubah assertion test.
