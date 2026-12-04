# Arsitektur Latar 2.5D Ber-animasi Loop untuk 12 Pulau & Sistem VFX Jawaban Benar

Type: grilling
Status: resolved
Blocked by: 13

## Question

Bagaimana arsitektur komposisi latar 2.5D ber-animasi loop untuk 12 `Pulau` dan sistem VFX perayaan jawaban benar dirancang agar visualnya menyatu dengan karakter Rive/Bell-Chibi `Numi`, tetap ringan di RAM 2 GB, dan tidak melebihi batas ukuran APK?

## Decisions

### 1. Struktur Layer Latar 2.5D (`LatarSamudraHidup` / `AnimatedBackdrop25D`)
- **4 Lapisan Ringan + Scrim Kontras WCAG AA:**
  1. **Lapisan Langit & Atmosfer per `Wilayah` (3 paket bersama):** *Teluk Pagi* (`T01`–`T05`: langit pagi hangat + awan berarak lembut), *Selat Ramai* (`T06`–`T09`: langit siang cerah pelangi + burung/awan), *Lautan Bintang* (`T10`–`T12`: senja menuju malam berbintang + kilau konstelasi). Dirender sebagai gradien + `CustomPainter` ringan (`RepaintBoundary` terpisah).
  2. **Lapisan Siluet `Pulau` Unik (12 aset WebP):** Masing-masing `Pulau` memiliki siluet/ilustrasi utama berformat **WebP (`≤ 1080px`, `q82`)** dengan paralaks halus (`±8px` mengikuti gerbang/sentuhan) dan titik posisi `Mercusuar`.
  3. **Lapisan Laut & Elemen Depan Ber-animasi (`CustomPainter`):** 3 lapis ombak sinus lembut, riak air saat disentuh, sorot cahaya `Mercusuar` ketika `Pulau` tuntas, serta kunang-kunang `Pijar` mengorbit halus.
  4. **Scrim Keterbacaan (WCAG AA):** Saat layar `Lesson` / `Diagnostic` / `Mastery` menampilkan teks soal, lapisan scrim semi-transparan lembut dipasang tepat di belakang kartu soal agar kontras teks selalu ≥ 4.5:1 tanpa mematikan animasi ombak/langit.

### 2. Anggaran Aset & Pembersihan Aset Mati (Hemat ~15,5 MB APK)
- **Hapus aset mati:** Menghapus `app/assets/images/numi-landscape.png` (`1,64 MB`) dan `app/assets/images/numi-portrait.png` (`2,64 MB`) = **−4,28 MB** segera, serta mengganti widget latar usang (`latar_numi.dart` / `latar_malam.dart`) dengan satu *seam* `LatarSamudraHidup`.
- **Konversi `app/assets/krayon/` ke WebP (`q82`, maks `1080px`):** 6 PNG besar saat ini (`atlas.png`, `jeruk-setengah.png`, `progres.png`, `pulau-pecahan.png`, `pulau-pelangi.png`, `samudra.png` total **12,98 MB**) dikonversi ke WebP sehingga turun ke **~1,5–2,0 MB** (**−11 MB**).
- **Anggaran 12 siluet `Pulau` WebP:** Target `~120–180 KB` per `Pulau` (`≤ 2,2 MB` total untuk seluruh 12 `Pulau`), menjaga ukuran APK jauh di bawah pagu `80–100 MB` dan memori tekstur aman di Android API 26 RAM 2 GB.

### 3. Kontrak Sistem VFX Jawaban Benar & Momen Peta (`LapisanVfxNumi` + `PerayaanPetaTertunda`)
- **VFX Jawaban Benar (`≤ 1,5 detik`, Non-Blocking):**
  - Satu overlay tunggal `LapisanVfxNumi` (`IgnorePointer` penuh!) memicu **percikan cahaya dari `Pijar` + konfeti ringan (≤ 24 partikel) + lencana `+10 XP` melayang ke penghitung XP**.
  - **Tombol `Lanjut` aktif sejak detik ke-0** — anak tidak pernah dipaksa menunggu animasi selesai; jika anak langsung mengetuk `Lanjut`, animasi dibersihkan mulus.
  - **Jawaban salah: NOL efek negatif** (tanpa silang merah, tanpa getar layar, tanpa suara buzzer); langsung memicu `PanggungPenjelasanInteraktif` (*In-Place Stage Swap*) dengan ekspresi `Numi` `berpikir` / menyemangati.
- **Sekuens Peta (`PerayaanPetaTertunda`, `≤ 1,5 detik`, Non-Blocking):**
  - Saat kembali ke `Samudra Angka` setelah menuntaskan `Pulau`, dijalankan satu antrean pendek non-blocking: `Kabut Lupa` menyibak → `Mercusuar` menyala → perahu 2.5D berlayar mulus ke `Pulau` berikutnya (tombol `MAIN` dan kartu `Pulau` tetap responsif).
