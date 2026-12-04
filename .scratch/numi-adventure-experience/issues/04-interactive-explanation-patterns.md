# Rancangan Pola Penjelasan Interaktif (Kenalan & Pembahasan Salah) Lintas 12 Pulau

Type: grilling
Status: resolved

## Question

Pola manipulatif visual generik apa saja yang perlu kita bangun agar **Penjelasan Interaktif** (baik tahap *Kenalan* 2–3 langkah mini-eksperimen bersama `Numi` maupun *Pembahasan Jawaban Salah* visual langkah-demi-langkah) bisa mencakup seluruh 12 `Pulau` (`T01`–`T12`) tanpa membuat puluhan widget sekali pakai?

Keputusan yang perlu dikunci dalam tiket ini:
1. Daftar pola manipulatif generik yang dapat dipakai ulang lintas topik (mis. Penghitung Benda Ketuk/Kelompok, Blok Nilai Tempat Puluhan/Ratusan, Garis Bilangan Lompat, Pemotong Pecahan Visual, Papan Bagi Rata / Array Perkalian, Penyelaras Ritme KPK/FPB).
2. Struktur kontrak data langkah interaktif di `Lesson` & `Soal` (tetap kompatibel dengan `GeneratorSoal` dinamis dan aturan `kajian-ui-anak.md`: kalimat ≤ 8 kata untuk kelas kecil, alternatif ketuk untuk semua aksi seret).
3. Batas waktu dan cara keluar/lanjut agar `Penjelasan Interaktif` di pembahasan salah tidak terasa membosankan atau menahan anak yang sudah paham.

## Answer

Keputusan final untuk **Penjelasan Interaktif** lintas 12 `Pulau` (`T01`–`T12`) dikunci sebagai berikut:

### 1. Lokasi & Peran (Memenangkan Definisi `GLOSSARY.md`)
- **`Kenalan` (`LessonScreen`)**: Aktif penuh berbasis sentuhan — menggantikan 3 kartu teks statis `"Lalu?"` dan menggugurkan rancangan pasif otomatis lama di `prd/redesign-ui.md`. Berisi **2–3 mini-eksperimen singkat** berurutan (*1. kenalkan benda/konsep → 2. coba aksi inti → 3. hubungkan ke simbol angka*), 1–2 ketukan ringan per langkah (total ±20–40 detik), lalu menyalakan tombol `"Ayo latihan!"`.
- **Pembahasan jawaban salah di `Lesson` (`PemutarSoal` + `BannerUmpanBalik`)**: Aktif penuh berbasis sentuhan melalui ***In-Place Stage Swap*** — area soal di atas layar berganti halus (≤ 300 ms) menjadi panggung manipulatif (dengan strip ringkas 1 baris soal & kunci jawaban benar), **satu** viewport 3D `Numi` yang sudah ada di layar berubah ekspresi ke `semangat` (tidak membuat viewport 3D kedua di memori RAM 2 GB), dan bilah koral lembut (`#FFE1E1`) di bawah tetap tipis berisi kalimat penyemangat singkat + tombol `Lanjut` yang tersemat tetap (*pinned*) tanpa scroll.
- **`PembahasanSesi` di akhir `Mastery` & `Diagnostic`**: Menampilkan **ringkasan visual ringkas** (statis atau 1-ketuk buka langkah) menggunakan mesin pola yang sama tanpa memaksa interaksi di layar hasil.

### 2. Kunci 5 Pola Manipulatif Generik (Menutup 100% dari 47 Template `T01`–`T12`)
1. **Meja Benda** — ketuk hitung, gabung 2 kelompok, coret/ambil, banding 2 kumpulan (`T01`, `T03`, `T04`).
2. **Papan Nilai Tempat & Susun Kolom** — balok puluhan/satuan, urai bilangan, susun 3–5 digit dengan simpan/pinjam, serta variasi kulit nominal/lembar Rupiah untuk uang & kembalian (`T02`, `T06`, `T10`).
3. **Jalur Lompat (Garis Bilangan & Ritme)** — urutan bilangan, lompat maju/mundur, dan dua penanda melompat berirama sampai bertemu di titik KPK (`T01` urutan, `T03`/`T04` alternatif hitung lompat, `T12` KPK).
4. **Papan Kelompok & Bagi Rata (Array/Wadah)** — wadah × isi / array perkalian, bagi rata ke piring, setengah/seperempat dari kumpulan benda, belanja `n × harga`, serta paket buah sama rata untuk FPB (`T05` himpunan, `T07`, `T08`, `T10` belanja, `T12` FPB).
5. **Papan Potong Pecahan (Pita & Lingkaran)** — potong `1/2` & `1/4`, belah menjadi pecahan senilai, bandingkan 2 pita sejajar, samakan potongan lalu gabung/ambil (`T05`, `T09`, `T11`).

### 3. Interaksi *Tap-First* & Profil Penyajian Berbasis `Fase`
- **Universal *tap-first***: Setiap aksi seret (*drag*) wajib memiliki alternatif ketuk (*tap*), *snap tolerance* ≥ 40 dp, serta melarang gestur dua jari dan tekan lama.
- **Ikatan ke `Fase` topik** (menggantikan `KelompokBelajar` lama untuk penyajian UI, sehingga `T06` otomatis mendapat profil `Fase B`):
  - **`Fase A` (`T01`–`T05`)**: kalimat panduan ≤ 8 kata/langkah, auto-baca suara + tombol ulang suara, target sentuh ≥ 64 dp, visual benda konkret besar.
  - **`Fase B–C` (`T06`–`T12`)**: maksimal 2 kalimat singkat (≤ 16 kata/langkah), tombol suara opsional, target sentuh ≥ 48 dp, visual lebih skematis dengan kehadiran `Numi` lebih ringkas.

### 4. Batas Waktu, Anti-Menahan, Kasus Sulit & Batas Perilaku
- **Tombol `Lanjut` pada pembahasan salah selalu langsung aktif sejak detik pertama** (patuh aturan keras `kajian-ui-anak.md`), dengan visual jawaban benar langsung tampil terbuka (1 langkah inti yang langsung dipahami + maks. **1–2 ketukan sukarela**, tiap transisi animasi **≤ 1,5 detik**).
- **Anggaran ketukan kasus sulit pada pembahasan salah**:
  - `pasangkan` (3 pasang): fokuskan visual pada **1 pasangan keliru pertama** + tampilkan 2 pasangan lain sebagai chip ringkas.
  - Susun 3–5 digit (`T06`, `T10`): kolom mudah otomatis terisi; hanya kolom kritis (*simpan/pinjam* atau hasil nominal Rupiah) yang disorot/diketuk.
  - Pecahan beda penyebut (`T09`, `T11`): ketuk 1 membelah pita agar penyebut sama (≤ 0,8 dtk), ketuk 2 menggabung/mengambil arsiran.
  - KPK & FPB (`T12`): 1 ketuk meluncurkan 2 penanda lompat berirama hingga bertemu di KPK (≤ 1,5 dtk), atau 1 ketuk membagi buah rata ke keranjang FPB.
- **Perilaku ulang `Kenalan`**: Gagal `Lesson` (`< 3/5`) lalu menekan `"Coba lagi"` tetap langsung ke 5 soal baru tanpa memaksa ulang `Kenalan`. Bila anak membuka ulang `Kenalan` dari `Pulau` (`TopikSheet`), mini-eksperimen bisa dimainkan lagi dengan jalan pintas `"Langsung latihan"` di pojok atas bagi yang sudah pernah menyelesaikannya.
- **Pemisahan dari `bantuan`/Petunjuk**: `Penjelasan Interaktif` tidak merangkap sebagai tombol *Petunjuk* (`Jawaban.bantuan`) di tengah menjawab soal — menjaga batas maksimal 2 ikon pojok (`kembali` + `suara`) dan aturan `Mastery` (`bantuan == 0`).

### 5. Kontrak Data & Satu *Seam* Modul Dalam (*Deep Module*)
- **Model deklaratif ber-tipe**: `SpecManipulatif` (*sealed class* dengan 5 varian pola) dibungkus dalam `LangkahPenjelasan` (`teksPendek`, `teksSuara?`/`kunciAudio?`, `spec`, `aksiKetuk?`).
- **`Lesson`**: Menambahkan `List<LangkahPenjelasan> langkahKenalan` statis (2–3 langkah per topik) dengan tetap menyimpan `penjelasan` ringkas untuk fallback/aksesibilitas.
- **`Soal` & `GeneratorSoal`**: Menambahkan field opsional/nullable `PenjelasanInteraktifSpec? penjelasanInteraktif` yang diisi langsung oleh `GeneratorSoal` dari operand numerik asli (nol *regex* / parsing string), diabaikan pada deduplikasi soal, dan diserialisasi secara opsional di `Soal.toJson`/`fromJson` sehingga snapshot `SesiSoal` lama (`versiKebijakan: 'numi-pilot-v1'`) tetap terbaca aman dengan fallback ke teks `soal.penjelasan`.
- **Satu *seam* UI**: `PanggungPenjelasanInteraktif(spec, fase, mode, onSelesai)` (`mode`: `kenalan` | `pembahasanSalah` | `ringkasanSesi`) — seluruh layar (`LessonScreen`, `PemutarSoal`, `PembahasanSesi`) hanya berbicara dengan satu antarmuka ini dan tidak pernah melakukan `switch (topikId)`.
