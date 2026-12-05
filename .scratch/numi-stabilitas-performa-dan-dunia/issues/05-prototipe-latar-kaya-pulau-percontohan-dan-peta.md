# Prototipe Visual Latar Kaya Multi-Lapis Ter-Cache pada 3 Pulau Percontohan (T01, T07, T12) & Bioma Peta

Type: prototype
Status: resolved
Blocked by: 04

## Question

Berdasarkan katalog desain yang dikunci di [Rancangan Komposisi, Arsitektur Cache & Katalog Visual 12 Latar Pulau, Bioma Peta Samudra Angka, dan Polesan Intro Pulau](04-rancangan-komposisi-12-latar-pulau-dan-bioma-peta.md), apakah rancangan latar kaya multi-lapis ter-cache (rumah/bangunan, pohon/semak/perairan, fauna/serangga kecil, scrim tipis, dan bioma 3 `Wilayah` di peta `Samudra Angka`) benar-benar terlihat indah, tidak monoton, mudah dibaca saat mengerjakan soal, dan tetap mulus 60 fps di Chrome pada 3 `Pulau` percontohan dengan kontras suasana paling berbeda (*Pagi Cerah* `T01 Pulau Kerikil`, *Taman Siang Penuh Flora & Fauna* `T07 Pulau Kupu-kupu`, dan *Malam Berbintang* `T12 Pulau Mercusuar`) sebelum kita memproduksi 9 `Pulau` sisanya?

Lingkup prototipe:
1. Bangun *seam* modular latar kaya statis ter-cache + lapisan ambient tipis di balik `LatarSamudraHidup`.
2. Implementasikan 3 `Pulau` percontohan (`T01`, `T07`, `T12`) beserta pembaruan bioma 3 `Wilayah` pada `LatarLautPetaPainter`.
3. Tampilkan langsung di Chrome (`NUMI_LOCAL_DEMO=true`) untuk ditinjau bersama pengguna (kepadatan detail, keterbacaan soal, proporsi portrait & landscape, dan kelancaran frame) dan kumpulkan umpan balik penyesuaian sebelum menggandakan ke 9 `Pulau` lain.

## Answer

Prototipe visual 3 `Pulau` percontohan (`T01 Pulau Kerikil`, `T07 Pulau Kupu-kupu`, `T12 Pulau Mercusuar`) dan bioma 3 `Wilayah` di peta `Samudra Angka` telah diverifikasi langsung di Chrome (`Layar Penuh` dan Portrait `390×844`) bersama pengguna dan dinyatakan lolos:
- *Seam* 5 modul di `app/lib/core/widgets/latar/` (`elemen_latar_bersama.dart`, `latar_teluk_pagi.dart`, `latar_selat_ramai.dart`, `latar_lautan_bintang.dart`, `pelukis_latar_pulau.dart`) berjalan di balik `LatarSamudraHidup` tanpa mengubah layar pemanggil, nol `MaskFilter.blur`, dan lapisan statis terisolasi pada `RepaintBoundary` tersendiri.
- Temuan kontras dari tinjauan visual (`T12` malam & `T01` pagi saat scrim ditipiskan ke `24%`/`34%`) diselesaikan melalui *seam* `app/lib/core/widgets/permukaan_kontras.dart` (`PilKontras`, `TombolTutupKontras`, `KartuPertanyaanKontras`), status nonaktif solid pada `TombolNumi`, serta penyesuaian tinggi lentera kiri `T12` (`h * 0.78`).
- Setelah disetujui pengguna dan seluruh 12 `Pulau` tuntas di Tiket 06, berkas prototipe *throwaway* (`prototype_latar_preview.dart` dan hook `NUMI_PROTOTYPE_LATAR` di `main.dart`) dibersihkan dari kode produksi.
