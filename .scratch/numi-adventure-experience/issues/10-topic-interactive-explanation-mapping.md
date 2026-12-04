# Pemetaan Detail 12 Pulau (`T01`–`T12`) ke 5 Pola Manipulatif `Penjelasan Interaktif`

Type: grilling
Status: resolved
Blocked by: 04

## Question

Dengan 5 pola manipulatif generik (`Meja Benda`, `Papan Nilai Tempat & Susun Kolom`, `Jalur Lompat`, `Papan Kelompok & Bagi Rata`, `Papan Potong Pecahan`) dan kontrak `LangkahPenjelasan` / `PenjelasanInteraktifSpec` yang sudah terkunci di Tiket 04, bagaimana pemetaan konkret per `Pulau` (`T01`–`T12`) agar siap diturunkan menjadi spesifikasi dan data `daftar_lesson.dart` + `generator_soal.dart`?

Keputusan yang perlu dikunci dalam tiket ini:
1. **Rancangan 2–3 Langkah `Kenalan` per `Pulau` (`T01`–`T12`):** Untuk tiap topik, pola manipulatif apa yang dipakai, apa aksi 1–2 ketukan ringan di langkah 1→2→3 (*konsep → coba → simbol*), serta contoh kalimat pendek sesuai batas `Fase A` (≤ 8 kata) vs `Fase B–C` (≤ 16 kata).
2. **Pemetaan 48 Template `GeneratorSoal` ke `SpecManipulatif`:** *(catatan audit kode: `app/lib/data/content/generator_soal.dart` memiliki tepat **48 templat** aktif di `_templatUntuk`, bukan 47).* Memastikan setiap templat di `T01`–`T12` (termasuk variasi kotak kosong, perbandingan, soal cerita uang `T10`, pecahan senilai/beda penyebut `T09`/`T11`, dan KPK/FPB `T12`) punya pasangan pola + anggaran maks. 1–2 ketukan pembahasan salah tanpa celah.
3. **Prioritas Pembangunan Bertahap:** Pola dan `Pulau` mana yang dibangun penuh pada *vertical slice* pertama (3 `Pulau` awal) vs gelombang berikutnya agar seluruh 5 pola cepat teruji ujung-ke-ujung.

## Decisions (Terkunci & Disetujui Pengguna)

> Disusun langsung terhadap kode sumber [daftar_topik.dart](../../../app/lib/data/content/daftar_topik.dart), [daftar_lesson.dart](../../../app/lib/data/content/daftar_lesson.dart), dan seluruh **48 templat** pada [generator_soal.dart](../../../app/lib/data/content/generator_soal.dart). Seluruh kalimat `Fase A` (`T01`–`T05`) patuh **≤ 8 kata/langkah** + memetakan tepat **15 klip audio pra-rekam `Kenalan` `Fase A`** (`kenalan_t01_1`..`kenalan_t05_3`) sesuai kontrak Tiket 07; seluruh kalimat `Fase B–C` (`T06`–`T12`) patuh **≤ 16 kata/langkah** dengan tombol suara opsional (`flutter_tts`).

---

### 1. Rancangan 3 Langkah `Kenalan` per `Pulau` (`T01`–`T12`)

Format universal 3 langkah (*1. Konsep → 2. Coba aksi inti → 3. Hubungkan ke simbol*), 1–2 ketukan *tap-first* per langkah (~20–40 detik total).

#### Wilayah *Teluk Pagi* — `Fase A` (`T01`–`T05`, ≤ 8 kata/langkah, auto-baca Ogg Opus, target sentuh ≥ 64 dp)

| Pulau | Judul `Kenalan` | Langkah 1 (Konsep) | Langkah 2 (Coba Aksi Inti) | Langkah 3 (Simbol) |
| :--- | :--- | :--- | :--- | :--- |
| **`T01` Pulau Kerikil** *(Bilangan s.d. 20)* | `Ayo membilang` | **Pola:** `MejaBenda` (hitung 1-1)<br>**Aksi:** Ketuk 3 kerikil satu per satu (`1, 2, 3`).<br>**Teks (6 kata):** *"Ketuk kerikil satu per satu yuk!"*<br>**Audio:** `kenalan_t01_1` | **Pola:** `MejaBenda` (banding 2 kumpulan)<br>**Aksi:** Ketuk sisi kerikil yang lebih banyak (`7` vs `9`).<br>**Teks (6 kata):** *"Mana kerikil yang lebih banyak?"*<br>**Audio:** `kenalan_t01_2` | **Pola:** `JalurLompat` (urutan `6, 7, 8, 9`)<br>**Aksi:** Ketuk tanda `7 < 9` menyala di jalur.<br>**Teks (7 kata):** *"Tujuh lebih sedikit, ditulis 7 < 9."*<br>**Audio:** `kenalan_t01_3` |
| **`T02` Pulau Kelapa** *(Nilai tempat s.d. 100)* | `Puluhan dan satuan` | **Pola:** `PapanNilaiTempat` (ikat 10 satuan)<br>**Aksi:** Ketuk tombol ikat 10 kelapa → 1 batang puluhan.<br>**Teks (7 kata):** *"Sepuluh satuan jadi satu batang puluhan!"*<br>**Audio:** `kenalan_t02_1` | **Pola:** `PapanNilaiTempat` (`47` = 4 batang + 7 biji)<br>**Aksi:** Ketuk kolom puluhan (`40`) lalu satuan (`7`).<br>**Teks (7 kata):** *"Empat batang jadi 40, tambah 7 satuan."*<br>**Audio:** `kenalan_t02_2` | **Pola:** `PapanNilaiTempat` (urai angka)<br>**Aksi:** Ketuk chip `7` untuk melengkapi `47 = 40 + 7`.<br>**Teks (6 kata):** *"Jadi 47 sama dengan 40 + 7."*<br>**Audio:** `kenalan_t02_3` |
| **`T03` Pulau Pelangi** *(Penjumlahan s.d. 20)* | `Menggabungkan benda` | **Pola:** `MejaBenda` (2 keranjang: `5` & `3`)<br>**Aksi:** Ketuk kedua keranjang untuk melihat `5` dan `3`.<br>**Teks (6 kata):** *"Ada 5 bintang dan 3 bintang."*<br>**Audio:** `kenalan_t03_1` | **Pola:** `MejaBenda` (gabung)<br>**Aksi:** Ketuk tombol *"Gabung"* → benda menyatu jadi `8`.<br>**Teks (6 kata):** *"Ketuk gabung, hitung semuanya jadi 8!"*<br>**Audio:** `kenalan_t03_2` | **Pola:** `MejaBenda` + strip simbol<br>**Aksi:** Ketuk simbol `5 + 3 = 8` menyala.<br>**Teks (6 kata):** *"Kita tulis 5 + 3 = 8."*<br>**Audio:** `kenalan_t03_3` |
| **`T04` Pulau Kabut** *(Pengurangan s.d. 20)* | `Mengambil benda` | **Pola:** `MejaBenda` (`9` ikan utuh)<br>**Aksi:** Ketuk kelompok `9` ikan di meja.<br>**Teks (6 kata):** *"Mulai dari 9 ikan di meja."*<br>**Audio:** `kenalan_t04_1` | **Pola:** `MejaBenda` (coret/ambil `4`)<br>**Aksi:** Ketuk tombol *"Ambil 4"* → 4 ikan tercoret lembut.<br>**Teks (7 kata):** *"Ambil 4 ikan, hitung yang tersisa yuk!"*<br>**Audio:** `kenalan_t04_2` | **Pola:** `MejaBenda` + strip simbol<br>**Aksi:** Ketuk 5 ikan tersisa → `9 - 4 = 5`.<br>**Teks (6 kata):** *"Sisanya 5, ditulis 9 - 4 = 5."*<br>**Audio:** `kenalan_t04_3` |
| **`T05` Pulau Semangka** *(Pecahan `1/2` & `1/4`)* | `Membagi sama besar` | **Pola:** `PapanPecahan` (lingkaran semangka utuh)<br>**Aksi:** Ketuk garis potong tengah → belah 2 sama besar.<br>**Teks (7 kata):** *"Potong dua sama besar, ini setengah (1/2)!"*<br>**Audio:** `kenalan_t05_1` | **Pola:** `PapanPecahan` (potong jadi 4)<br>**Aksi:** Ketuk potong lagi → 4 potong sama besar (`1/4`).<br>**Teks (7 kata):** *"Potong empat sama besar, satu bagian 1/4!"*<br>**Audio:** `kenalan_t05_2` | **Pola:** `PapanPecahan` (banding `1/2` vs `1/4`)<br>**Aksi:** Ketuk potongan yang lebih besar (`1/2 > 1/4`).<br>**Teks (7 kata):** *"Setengah lebih besar dari seperempat: 1/2 > 1/4."*<br>**Audio:** `kenalan_t05_3` |

#### Wilayah *Selat Ramai* — `Fase B` (`T06`–`T09`, ≤ 16 kata/langkah, tombol suara opsional, target sentuh ≥ 48 dp)

| Pulau | Judul `Kenalan` | Langkah 1 (Konsep) | Langkah 2 (Coba Aksi Inti) | Langkah 3 (Simbol) |
| :--- | :--- | :--- | :--- | :--- |
| **`T06` Pulau Karang** *(Tambah & kurang s.d. 1.000)* | `Menjumlah bilangan besar` | **Pola:** `PapanNilaiTempat` (susun 3 kolom R–P–S)<br>**Aksi:** Ketuk kolom Satuan, Puluhan, Ratusan pada `245 + 132`.<br>**Teks (11 kata):** *"Susun rapi per kolom: ratusan, puluhan, dan satuan dari kanan dulu."* | **Pola:** `PapanNilaiTempat` (demo simpan 1 puluhan: `158 + 126`)<br>**Aksi:** Ketuk `8 + 6 = 14` → 1 puluhan melompat ke kolom kiri.<br>**Teks (13 kata):** *"Kalau jumlah satuan lebih dari 9, ketuk untuk simpan 1 ke kolom puluhan!"* | **Pola:** `PapanNilaiTempat` (hasil akhir)<br>**Aksi:** Ketuk kolom pengurangan contoh singkat (`377 - 132 = 245`).<br>**Teks (12 kata):** *"Pengurangan juga dari kolom kanan; kalau kurang, pinjam 1 dari kolom kiri."* |
| **`T07` Pulau Kupu-kupu** *(Perkalian s.d. 100)* | `Penjumlahan berulang` | **Pola:** `PapanKelompok` (`4` kotak berisi `3` kupu-kupu)<br>**Aksi:** Ketuk 4 wadah yang masing-masing terisi 3.<br>**Teks (11 kata):** *"Perkalian adalah penjumlahan berulang: ada 4 kelompok, setiap kelompok berisi 3."* | **Pola:** `PapanKelompok` (gabung array `4 × 3`)<br>**Aksi:** Ketuk tombol *"Susun baris"* → `3 + 3 + 3 + 3` menyala = `12`.<br>**Teks (11 kata):** *"Ketuk untuk menjumlahkan berulang: 3 + 3 + 3 + 3 = 12."* | **Pola:** `PapanKelompok` + simbol<br>**Aksi:** Ketuk kartu `4 × 3 = 12`.<br>**Teks (10 kata):** *"Empat kelompok berisi 3 kita tulis singkat: 4 × 3 = 12."* |
| **`T08` Pulau Pasar Apung** *(Pembagian s.d. 100)* | `Membagi rata` | **Pola:** `PapanKelompok` (`12` kue & `3` piring kosong)<br>**Aksi:** Ketuk tombol *"Bagi rata"* → kue meluncur sama banyak ke 3 piring.<br>**Teks (12 kata):** *"Pembagian artinya membagi rata: 12 kue dibagi rata ke dalam 3 piring."* | **Pola:** `PapanKelompok` (hitung isi 1 piring)<br>**Aksi:** Ketuk 1 piring → menyorot isi `4` kue.<br>**Teks (10 kata):** *"Setiap piring mendapat 4 kue sama banyak, jadi 12 : 3 = 4."* | **Pola:** `PapanKelompok` (kebalikan perkalian)<br>**Aksi:** Ketuk balik `3 × 4 = 12 ↔ 12 : 3 = 4`.<br>**Teks (12 kata):** *"Pembagian kebalikan perkalian: karena 3 × 4 = 12, maka 12 : 3 = 4."* |
| **`T09` Pulau Kue** *(Pecahan senilai & banding)* | `Pecahan yang sama besar` | **Pola:** `PapanPecahan` (pita `1/2`)<br>**Aksi:** Ketuk *"Belah ×2"* → `1/2` terbelah halus menjadi `2/4` dengan panjang arsir sama.<br>**Teks (13 kata):** *"Ketuk untuk membelah pita 1/2 menjadi 2/4. Panjang bagiannya tetap sama besar!"* | **Pola:** `PapanPecahan` (2 pita sejajar `1/2` vs `2/3`)<br>**Aksi:** Ketuk *"Samakan penyebut"* → keduanya terbelah ke `/6` (`3/6` vs `4/6`).<br>**Teks (13 kata):** *"Agar mudah membandingkan pecahan, ketuk untuk menyamakan ukuran potongannya ke penyebut sama."* | **Pola:** `PapanPecahan` + simbol<br>**Aksi:** Ketuk perbandingan `3/6 < 4/6` → `1/2 < 2/3`.<br>**Teks (11 kata):** *"Kalikan pembilang dan penyebut dengan angka sama untuk mencari pecahan senilai."* |

#### Wilayah *Lautan Bintang* — `Fase C` (`T10`–`T12`, ≤ 16 kata/langkah, tombol suara opsional, target sentuh ≥ 48 dp)

| Pulau | Judul `Kenalan` | Langkah 1 (Konsep) | Langkah 2 (Coba Aksi Inti) | Langkah 3 (Simbol) |
| :--- | :--- | :--- | :--- | :--- |
| **`T10` Pulau Pelabuhan** *(Operasi s.d. 100.000 & uang)* | `Soal cerita` | **Pola:** `PapanKelompok` berkulit Rupiah (`3 × Rp12.500`)<br>**Aksi:** Ketuk 3 label harga `Rp12.500` untuk melihat total belanja.<br>**Teks (13 kata):** *"Pada soal cerita uang, temukan dulu jumlah barang, harga satuan, dan uang dibayar."* | **Pola:** `PapanNilaiTempat` (`modeUang: true`, `Rp50.000 - Rp37.500`)<br>**Aksi:** Ketuk kolom ribuan yang meminjam → muncul kembalian `Rp12.500`.<br>**Teks (13 kata):** *"Hitung belanja dengan perkalian, lalu hitung kembalian dengan susun kolom pengurangan Rupiah."* | **Pola:** `PapanNilaiTempat` (cek kewajaran)<br>**Aksi:** Ketuk verifikasi `Rp37.500 + Rp12.500 = Rp50.000`.<br>**Teks (11 kata):** *"Selalu cek kewajaran: total belanja ditambah kembalian harus sama dengan uang bayar."* |
| **`T11` Pulau Roti** *(Tambah & kurang pecahan)* | `Menjumlah pecahan` | **Pola:** `PapanPecahan` (pita `1/4 + 2/4`)<br>**Aksi:** Ketuk *"Gabung"* → arsiran `1/4` dan `2/4` menyatu jadi `3/4`.<br>**Teks (13 kata):** *"Jika penyebut sudah sama, cukup jumlahkan atau kurangkan pembilangnya: 1/4 + 2/4 = 3/4."* | **Pola:** `PapanPecahan` (penyebut beda `1/2 + 1/4`)<br>**Aksi:** Ketuk 1: belah `1/2` jadi `2/4`; Ketuk 2: gabung jadi `3/4`.<br>**Teks (14 kata):** *"Jika penyebut berbeda, ketuk untuk menyamakan potongan dulu, lalu gabungkan bagian yang diarsir."* | **Pola:** `PapanPecahan` + simbol<br>**Aksi:** Ketuk rumus ringkas `2/4 + 1/4 = 3/4`.<br>**Teks (12 kata):** *"Ingat: penyebut tidak ikut dijumlahkan, hanya pembilangnya setelah potongan berukuran sama."* |
| **`T12` Pulau Mercusuar** *(KPK & FPB)* | `Kelipatan dan faktor` | **Pola:** `JalurLompat` (2 penanda: lompat `+4` dan `+6`)<br>**Aksi:** Ketuk *"Lompat!"* → kedua penanda bertemu pertama kali di `12` (≤ 1,5 dtk).<br>**Teks (14 kata):** *"Ketuk untuk melihat dua penanda melompat 4 dan 6 hingga bertemu pertama di 12 (KPK)."* | **Pola:** `PapanKelompok` (12 apel & 18 jeruk → keranjang sama rata)<br>**Aksi:** Ketuk *"Bagi rata"* → terbentuk tepat `6` keranjang maksimal (`FPB = 6`).<br>**Teks (14 kata):** *"Ketuk untuk membagi apel dan jeruk sama rata ke keranjang terbanyak: itulah FPB!"* | **Pola:** Ringkasan 2 kartu (`KPK` vs `FPB`)<br>**Aksi:** Ketuk kartu pasangan kata kunci (*bersama lagi* → KPK, *bagi sama rata* → FPB).<br>**Teks (13 kata):** *"KPK mencari waktu bertemu lagi; FPB mencari jumlah kelompok sama rata terbanyak."* |

---

### 2. Pemetaan Lengkap Seluruh 48 Templat `GeneratorSoal` ke `SpecManipulatif`

Setiap templat di [generator_soal.dart](../../../app/lib/data/content/generator_soal.dart) mengisi `Soal.penjelasanInteraktif` langsung dari operand numeriknya (nol *regex* / parsing string). Pada pembahasan jawaban salah, visual jawaban benar langsung terbuka dengan **maks. 1–2 ketukan sukarela** dan tombol `Lanjut` selalu aktif sejak detik ke-0.

| Topik | Templat (`generator_soal.dart`) | `JenisSoal` | Pola `SpecManipulatif` | Aksi Ketuk Pembahasan Salah (Maks. 1–2 Ketukan) |
| :--- | :--- | :--- | :--- | :--- |
| **T01** | `_t01Hitung` | `hitungBenda` | `MejaBenda` (`hitungUrut`) | Ketuk 1: sapuan sorot `1..n` berurutan (≤ 1,2 dtk) menandai total `n`. |
| **T01** | `_t01Banding` | `bandingkan` | `MejaBenda` (`bandingDuaKumpulan`) | Ketuk 1: sejajarkan 2 baris benda `a` vs `b` + nyalakan tanda `< / = / >`. |
| **T01** | `_t01Urutan` | `seretKeKotak` | `JalurLompat` (`lompatSatu`) | Ketuk 1: penanda lompat `+1` dari `s → s+1 → s+2 → s+3` mengisi kotak `s+2`. |
| **T01** | `_t01Pasang` | `pasangkan` | `MejaBenda` (`fokusSatuPasangan`) | Fokus **1 pasangan keliru pertama** (hitung 1-1 benda → angka); 2 pasangan lain tampil sebagai chip ringkas. |
| **T01** | `_t01Sesudah` | `pilihanGanda` | `JalurLompat` (`lompatSatu`) | Ketuk 1: 1 lompatan `+1` dari `n` mendarat di `n+1`. |
| **T02** | `_t02NilaiTempat` | `pilihanGanda` | `PapanNilaiTempat` (`balokPuluhanSatuan`) | Ketuk 1: sorot kolom puluhan (`puluhan` batang = `puluhan × 10`). |
| **T02** | `_t02Urai` | `seretKeKotak` | `PapanNilaiTempat` (`uraiPuluhanSatuan`) | Ketuk 1: pecah `n` menjadi `puluh` batang + `satuan` kubus lepas. |
| **T02** | `_t02Banding` | `bandingkan` | `PapanNilaiTempat` (`bandingPuluhan`) | Ketuk 1: sorot perbandingan kolom puluhan dulu (bila sama, sorot satuan) → nyalakan tanda. |
| **T02** | `_t02Terbesar` | `pilihanGanda` | `PapanNilaiTempat` (`bandingEmpatBar`) | Ketuk 1: urutkan 4 batang puluhan dari terkecil ke terbesar, menyorot `terbesar`. |
| **T03** | `_t03Hitung` | `hitungBenda` | `MejaBenda` (`gabungDuaKelompok`) | Ketuk 1: geser `b` benda menyatu ke `a` → hitung lanjut sampai `a+b`. |
| **T03** | `_t03Kotak` | `seretKeKotak` | `JalurLompat` (`lompatMaju` / `cariSelisih`) | Jika `$a + ☐ = a+b`, ketuk 1: lompat dari `a` sampai `a+b` menyorot `+b` langkah; jika `a + b = ☐`, lompat `+b`. |
| **T03** | `_t03Pasang` | `pasangkan` | `MejaBenda` (`fokusSatuPasanganGabung`) | Fokus **1 pasangan keliru pertama** (`a + b` menyatu) + 2 pasangan lain berupa chip ringkas. |
| **T03** | `_t03Pilih` | `pilihanGanda` | `MejaBenda` (`gabungDuaKelompok`) | Ketuk 1: gabungkan 2 kelompok `a` dan `b` membentuk `a+b`. |
| **T04** | `_t04Hitung` | `hitungBenda` | `MejaBenda` (`ambilCoret`) | Ketuk 1: animasi coret `b` benda lalu sorot `a-b` sisa yang masih menyala. |
| **T04** | `_t04Kotak` | `seretKeKotak` | `JalurLompat` (`lompatMundur`) | Jika `a - ☐ = a-b`, ketuk 1: lompat mundur dari `a` ke `a-b` menghitung `b` lompatan; jika `a - b = ☐`, mundur `b` langkah. |
| **T04** | `_t04Pasang` | `pasangkan` | `MejaBenda` (`fokusSatuPasanganAmbil`) | Fokus **1 pasangan keliru pertama** (`a` dicoret `b`) + 2 pasangan lain berupa chip ringkas. |
| **T04** | `_t04Banding` | `bandingkan` | `MejaBenda` (`ambilLaluBanding`) | Ketuk 1: coret `b` dari `a` (tampil sisa `a-b`), sejajarkan dengan `c` + nyalakan tanda. |
| **T05** | `_t05Gambar` | `pecahanGambar` | `PapanPecahan` (`lingkaranArsir`) | Ketuk 1: sorot seluruh `penyebut` potongan sama besar lalu kilaukan `1` potongan terarsir (`1/penyebut`). |
| **T05** | `_t05Nama` | `pilihanGanda` | `PapanPecahan` (`potongNama`) | Ketuk 1: belah benda (`semangka`/`roti`/`kue`/`pizza`) jadi `2` (`setengah`) atau `4` (`seperempat`). |
| **T05** | `_t05Setengah` | `hitungBenda` | `PapanKelompok` (`bagiRataWadah`) | Ketuk 1: bagi `n` benda rata ke `2` atau `4` piring lalu sorot isi 1 piring (`hasil`). |
| **T05** | `_t05Banding` | `bandingkan` | `PapanPecahan` (`bandingDuaPita`) | Ketuk 1: sejajarkan potongan `1/2` di atas `1/4` sehingga terlihat `1/2` dua kali lebih lebar. |
| **T06** | `_t06Pilih` | `pilihanGanda` | `PapanNilaiTempat` (`susunKolom3Digit`) | Kolom mudah otomatis terisi; ketuk 1 menyorot **1 kolom kritis** (simpan/pinjam atau satuan) hingga hasil penuh tampil. |
| **T06** | `_t06Kotak` | `seretKeKotak` | `PapanNilaiTempat` (`susunKolomBalik`) | Tampilkan `total - a = b` susun kolom; ketuk 1 selesaikan kolom kritis. |
| **T06** | `_t06Banding` | `bandingkan` | `PapanNilaiTempat` (`susunLaluBanding`) | Ketuk 1: jumlahkan `a + b` di papan kolom, lalu sejajarkan dengan `c` + nyalakan tanda. |
| **T06** | `_t06Cerita` | `soalCerita` | `PapanNilaiTempat` (`susunKolom3Digit`) | Strip ikon buku (`a` + `b`) langsung terisi ke susun kolom; ketuk 1 selesaikan kolom simpan/akhir. |
| **T07** | `_t07Pilih` | `pilihanGanda` | `PapanKelompok` (`arrayWadah`) | Ketuk 1: sorot `a` baris × `b` isi menyala berurutan menunjukkan total `a × b`. |
| **T07** | `_t07Kotak` | `seretKeKotak` | `PapanKelompok` (`isiWadahHilang`) | Tampilkan `a` wadah kosong menuju total `a×b`; ketuk 1 mengisi rata `b` tiap wadah. |
| **T07** | `_t07Cerita` | `soalCerita` | `PapanKelompok` (`arrayWadah`) | Wadah sesuai cerita (`kotak`/`keranjang`/`piring`) × `b` benda; ketuk 1 menghitung total `a×b`. |
| **T07** | `_t07Berulang` | `pilihanGanda` | `PapanKelompok` (`tautanBerulang`) | Ketuk 1: kelompokkan `kali` suku `isi + isi + ...` menjadi label `kali × isi`. |
| **T08** | `_t08Pilih` | `pilihanGanda` | `PapanKelompok` (`bagiRataWadah`) | Ketuk 1: bagikan `c` benda rata ke `a` wadah → sorot `b` benda pada 1 wadah. |
| **T08** | `_t08Kotak` | `seretKeKotak` | `PapanKelompok` (`kelompokPerIsi`) | Ketuk 1: bungkus `c` benda per kelompok isi `b` → muncul tepat `a` kelompok. |
| **T08** | `_t08Cerita` | `soalCerita` | `PapanKelompok` (`bagiRataWadah`) | Ketuk 1: luncurkan `c` kue rata ke `a` piring → sorot `b` kue per piring. |
| **T08** | `_t08Kebalikan` | `pilihanGanda` | `PapanKelompok` (`arrayBolakBalik`) | Ketuk 1: putar kartu array `a × b = c` → bagi per `a` baris menjadi `b`. |
| **T09** | `_t09Senilai` | `pilihanGanda` | `PapanPecahan` (`belahSenilai`) | Ketuk 1: belah tiap potong pita `p/q` menjadi `k` sub-potongan → tampil `(p×k)/(q×k)` identik panjangnya. |
| **T09** | `_t09Banding` | `bandingkan` | `PapanPecahan` (`samakanLaluBanding`) | Ketuk 1 (≤ 0,8 dtk): belah kedua pita ke penyebut sama `b×d`; Ketuk 2: sorot panjang lebih besar + tanda. |
| **T09** | `_t09Gambar` | `pecahanGambar` | `PapanPecahan` (`lingkaranArsir`) | Ketuk 1: hitung total `penyebut` potongan lalu nyalakan `pembilang` bagian terarsir. |
| **T10** | `_t10Belanja` | `soalCerita` | `PapanKelompok` (`belanjaRupiah`) | Ketuk 1: gabungkan `n` kartu barang berlabel `Rp(harga)` menjadi total `Rp(harga×n)`. |
| **T10** | `_t10Hitung` | `pilihanGanda` | `PapanNilaiTempat` (`susunKolom5Digit`) | Kolom mudah otomatis terisi; ketuk 1 selesaikan 1 kolom kritis simpan/pinjam 5 digit. |
| **T10** | `_t10Kembalian` | `soalCerita` | `PapanNilaiTempat` (`susunKolomRupiah`, `modeUang: true`) | Lembar uang `bayar` ditukar/disusun di atas `harga`; ketuk 1 munculkan selisih kembalian `Rp(bayar-harga)`. |
| **T10** | `_t10Kali` | `seretKeKotak` | `PapanNilaiTempat` (`susunKaliRibuan`) | Susun `a × b` dengan kolom mudah otomatis terisi; ketuk 1 sorot langkah simpan/hasil ribuan. |
| **T11** | `_t11Tambah` | `pilihanGanda` | `PapanPecahan` (`gabungPenyebutSama`) | Ketuk 1: geser arsiran `b/d` menyambung ke `a/d` pada 1 pita berpotong `d` → `(a+b)/d`. |
| **T11** | `_t11Kurang` | `seretKeKotak` | `PapanPecahan` (`ambilPenyebutSama`) | Ketuk 1: pudarkan `b/d` bagian dari `a/d` → sorot sisa `(a-b)/d`. |
| **T11** | `_t11Beda` | `pilihanGanda` | `PapanPecahan` (`samakanLaluGabung`) | Ketuk 1 (≤ 0,8 dtk): belah pita `a/d1` menjadi `(a×k)/d2`; Ketuk 2: gabungkan dengan `b/d2` → `benar`. |
| **T11** | `_t11Cerita` | `soalCerita` | `PapanPecahan` (`ambilPenyebutSama`) | Ikon gula/kue pada pita `d` bagian; ketuk 1 kurangkan `b/d` dari `a/d` → sisa `(a-b)/d`. |
| **T12** | `_t12Kpk` | `pilihanGanda` | `JalurLompat` (`duaPenandaKpk`) | Ketuk 1 (≤ 1,5 dtk): 2 penanda lompat `+a` dan `+b` bersamaan hingga berpendar di titik temu `kpk`. |
| **T12** | `_t12Fpb` | `pilihanGanda` | `PapanKelompok` (`paketFpb`) | Ketuk 1: bagikan `a` dan `b` blok sama rata ke tepat `f` kelompok maksimal (`x` dan `y` per kelompok). |
| **T12** | `_t12CeritaKpk` | `soalCerita` | `JalurLompat` (`duaPenandaKpk`) | 2 ikon perenang (`n1` tiap `a` hari, `n2` tiap `b` hari); ketuk 1 meluncur bersamaan bertemu di hari ke-`kpk`. |
| **T12** | `_t12CeritaFpb` | `soalCerita` | `PapanKelompok` (`paketFpb`) | Ikon `apel` & `jeruk`; ketuk 1 membagi sama rata ke `f` keranjang maksimal (`x` apel + `y` jeruk/keranjang). |

**Cakupan Audit:** **48 / 48 templat (100%)** terpetakan ke tepat 5 pola generik tanpa satu pun kasus *orphan* maupun `switch (topikId)` di UI.

---

### 3. Prioritas Pembangunan Bertahap (*Vertical Slice* → 12 `Pulau`)

1. **Gelombang 1 — *Vertical Slice* Penguji 5/5 Pola (3 `Pulau` `Fase A`):**
   - **`T01` Pulau Kerikil** → menguji **Pola 1 (`MejaBenda`)** & **Pola 3 (`JalurLompat`)** + profil `Fase A` + audio `Kenalan` Ogg Opus.
   - **`T02` Pulau Kelapa** → menguji **Pola 2 (`PapanNilaiTempat`)** (balok puluhan/satuan & urai).
   - **`T05` Pulau Semangka** → menguji **Pola 5 (`PapanPecahan`)** & **Pola 4 (`PapanKelompok`)** (`_t05Setengah`).
   - *Keunggulan:* Hanya dengan 3 `Pulau` awal, **seluruh 5 mesin pola manipulatif di balik `PanggungPenjelasanInteraktif` sudah terbangun & teruji ujung-ke-ujung!**
2. **Gelombang 2 — Penutup *Teluk Pagi* & Seluruh *Selat Ramai* (`T03`, `T04`, `T06`–`T09`):**
   - Lengkapi `T03` & `T04` (memanfaatkan Pola 1 & 3 yang sudah jadi, tinggal tambah variasi gabung/coret & fokus 1 pasangan).
   - Aktifkan profil `Fase B` pada `T06`–`T09` (susun kolom 3 digit simpan/pinjam, array perkalian/pembagian, dan belah pita pecahan senilai).
3. **Gelombang 3 — Penutup *Lautan Bintang* (`T10`–`T12`):**
   - Aktifkan kulit Rupiah (`modeUang: true`) + susun kolom 5 digit (`T10`), penjumlahan pecahan beda penyebut 2-ketuk (`T11`), serta animasi 2-penanda KPK & paket FPB (`T12`).
