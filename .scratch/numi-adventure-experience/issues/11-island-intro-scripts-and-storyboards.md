# Naskah Lengkap & Papan Cerita 12 Intro Pulau (`T01`–`T12`) di 3 Wilayah Samudra Angka

Type: grilling
Status: resolved
Blocked by: 05, 07

## Question

Dengan struktur `Intro Pulau` yang sudah terkunci di Tiket 05 (2 ketukan singkat ~5–7 detik per ketukan, 2 klip Ogg Opus netral-nama per `Pulau` + personalisasi `{nama}` pada teks layar, batas `Fase A` ≤ 8–10 kata/ketukan vs `Fase B–C` ≤ 16 kata/ketukan, terbagi dalam 3 `Wilayah`: *Teluk Pagi* `T01`–`T05`, *Selat Ramai* `T06`–`T09`, *Lautan Bintang* `T10`–`T12`) serta aturan nada/format audio dari Tiket 07, bagaimana isi konkret `IntroPulauSpec` untuk seluruh 12 `Pulau`?

Keputusan yang perlu dikunci dalam tiket ini:
1. **Busur Cerita 3 `Wilayah`:** Bagaimana benang merah narasi berkembang dari *Teluk Pagi* (awal pelayaran hangat bagi `Fase A`) → *Selat Ramai* (pelayaran aktif `Fase B`) → *Lautan Bintang* (menyalakan mercusuar agung `Fase C`) menuju penutup 12/12 `Mercusuar` menyala.
2. **Naskah 2 Ketukan × 12 `Pulau` (`T01`–`T12`):** Untuk setiap `Pulau`, tetapkan `teksLayarTemplate` (memakai `{nama}` di ketukan 1), naskah rekaman suara netral-nama untuk `kunciAudioOgg` ketukan 1 & 2, pasangan `ekspresiNumi` (dari 7 state emosi Rive Tiket 12), serta `intensitasPijar` — sekaligus memastikan tema cerita selaras dengan materi numerasi tiap `Pulau`.
3. **Kesiapan Produksi Bertahap:** Urutan rekaman/generasi 24 klip Ogg Opus (dimulai dari 3 `Pulau` *vertical slice* pertama sebelum penuh 12 `Pulau`) beserta daftar aset `kunciAudioOgg` baku.

## Decisions (Terkunci & Disetujui Pengguna)

> Disusun selaras dengan nama `Pulau` & capaian kurikulum pada [daftar_topik.dart](../../../app/lib/data/content/daftar_topik.dart), kontrak `IntroPulauSpec` (Tiket 05), standar audio Ogg Opus 32 kbps mono `-16 LUFS` (Tiket 07), serta 7 state emosi Rive `Numi` + sinyal `sedangBicara` & `intensitasPijar` (Tiket 12). Seluruh naskah suara 100% **netral-nama** (bebas `{nama}`), hangat, menyemangati, dan nol bahasa yang menghukum.

---

### 1. Busur Cerita 3 `Wilayah` `Samudra Angka`

1. **Wilayah 1 — *Teluk Pagi* (`T01`–`T05`, `Fase A` / Kelas 1–2):**
   - **Suasana:** Mentari pagi hangat, ombak lembut, pantai penuh benda nyata (kerikil, kelapa, warna pelangi, kabut tipis, semangka segar).
   - **Benang Merah:** `Numi` dan kunang-kunang `Pijar` baru berangkat berlayar menyusuri teluk yang mulai tertutup `Kabut Lupa`. Dengan menghitung, menyusun, dan membagi benda di sekitar, satu per satu `Mercusuar` tepi teluk kembali menyala.
2. **Wilayah 2 — *Selat Ramai* (`T06`–`T09`, `Fase B` / Kelas 3–4):**
   - **Suasana:** Angin laut cerah, perahu melaju lebih cepat melintasi terumbu karang, taman kupu-kupu, pasar apung, dan pulau kue yang semarak.
   - **Benang Merah:** Pelayaran masuk ke perairan yang lebih ramai dan angkanya makin besar. `Numi` mengajak siswa menemukan pola cepat (susun kolom ratusan, perkalian, pembagian rata, dan pecahan senilai) agar jalur selat kembali terang.
3. **Wilayah 3 — *Lautan Bintang* (`T10`–`T12`, `Fase C` / Kelas 5–6):**
   - **Suasana:** Langit senja menuju malam bertabur bintang keemasan, lentera `Pijar` berpendar kuat, pelabuhan ramai, aroma roti hangat, hingga menara tertinggi di `Pulau Mercusuar`.
   - **Benang Merah:** Babak puncak pelayaran untuk menyalakan `Mercusuar` tertinggi ke-12. Begitu seluruh 12/12 `Mercusuar` menyala, seluruh `Kabut Lupa` di `Samudra Angka` sirna sepenuhnya dan layar peta merayakan keberhasilan dengan `Numi` `bangga` + pendar penuh `Pijar`.

---

### 2. Naskah Lengkap & Papan Cerita `IntroPulauSpec` (12 `Pulau` × 2 Ketukan = 24 Klip)

> **Aturan visual seragam pada `PanggungIntroPulau`:** Tombol `Lewati` aktif di pojok kanan atas sejak detik ke-0; tombol mute cepat (`🔊`/`🔇`) di pojok atas; `Numi` Rive otomatis menggerakkan mulut lewat `LayananAudioNumi.sedangBicara`; ketukan 1 beralih ke ketukan 2 lewat 1 ketukan layar/tombol `Lanjut`, ketukan 2 ditutup tombol **`Mulai!`**.

#### Wilayah 1 — *Teluk Pagi* (`Fase A`, batas teks layar ≤ 8–10 kata/ketukan)

##### `T01` — Pulau Kerikil (`Mengenal bilangan sampai 20`)
- **Ketukan 1 (`intro_t01_1`)** | `ekspresiNumi`: `berpikir` | `intensitasPijar`: `0.45`
  - **Teks layar (8 kata):** *"Halo {nama}! Kabut Lupa menutupi Pulau Kerikil."*
  - **Naskah suara Ogg (netral-nama):** *"Halo penjelajah! Lihat, Kabut Lupa menutupi Pulau Kerikil dan mercusuarnya padam."*
- **Ketukan 2 (`intro_t01_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `0.85`
  - **Teks layar (8 kata):** *"Ayo hitung kerikil bersama untuk menyalakan Mercusuar!"*
  - **Naskah suara Ogg (netral-nama):** *"Ayo kita hitung kerikil bersama supaya Mercusuar di sini kembali menyala!"*

##### `T02` — Pulau Kelapa (`Bilangan sampai 100 dan nilai tempat`)
- **Ketukan 1 (`intro_t02_1`)** | `ekspresiNumi`: `senang` | `intensitasPijar`: `0.50`
  - **Teks layar (8 kata):** *"Hai {nama}, banyak kelapa tersusun di Pulau Kelapa!"*
  - **Naskah suara Ogg (netral-nama):** *"Wah, kita sampai di Pulau Kelapa! Banyak sekali kelapa di tepi pantai."*
- **Ketukan 2 (`intro_t02_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `0.85`
  - **Teks layar (8 kata):** *"Yuk ikat puluhan dan satuan agar kabut hilang!"*
  - **Naskah suara Ogg (netral-nama):** *"Yuk kumpulkan kelapa jadi puluhan dan satuan agar Kabut Lupa segera hilang!"*

##### `T03` — Pulau Pelangi (`Penjumlahan sampai 20`)
- **Ketukan 1 (`intro_t03_1`)** | `ekspresiNumi`: `berpikir` | `intensitasPijar`: `0.45`
  - **Teks layar (8 kata):** *"Lihat {nama}, warna Pulau Pelangi memudar kena kabut."*
  - **Naskah suara Ogg (netral-nama):** *"Lihat ke langit, warna Pulau Pelangi ikut memudar karena Kabut Lupa."*
- **Ketukan 2 (`intro_t03_2`)** | `ekspresiNumi`: `senang` | `intensitasPijar`: `0.90`
  - **Teks layar (8 kata):** *"Ayo gabungkan benda untuk menerangi pelangi lagi!"*
  - **Naskah suara Ogg (netral-nama):** *"Ayo gabungkan kumpulan benda bersama supaya pelangi di pulau ini bersinar lagi!"*

##### `T04` — Pulau Kabut (`Pengurangan sampai 20`)
- **Ketukan 1 (`intro_t04_1`)** | `ekspresiNumi`: `berpikir` | `intensitasPijar`: `0.40`
  - **Teks layar (8 kata):** *"Wah {nama}, awan tebal menyelimuti Pulau Kabut."*
  - **Naskah suara Ogg (netral-nama):** *"Wah, Pulau Kabut tertutup awan tebal sekali. Pijar siap menerangi jalan kita."*
- **Ketukan 2 (`intro_t04_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `0.85`
  - **Teks layar (8 kata):** *"Ayo kurangi kabut sedikit demi sedikit sampai cerah!"*
  - **Naskah suara Ogg (netral-nama):** *"Ayo berlatih mengambil dan mengurangi benda supaya kabutnya menipis dan cerah!"*

##### `T05` — Pulau Semangka (`Pecahan setengah dan seperempat`)
- **Ketukan 1 (`intro_t05_1`)** | `ekspresiNumi`: `senang` | `intensitasPijar`: `0.55`
  - **Teks layar (8 kata):** *"Halo {nama}! Semangka segar menanti di Pulau Semangka."*
  - **Naskah suara Ogg (netral-nama):** *"Hore, kita tiba di Pulau Semangka! Semangka segar sudah menunggu dibagi bersama."*
- **Ketukan 2 (`intro_t05_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `0.90`
  - **Teks layar (8 kata):** *"Yuk potong setengah dan seperempat untuk nyalakan Mercusuar!"*
  - **Naskah suara Ogg (netral-nama):** *"Yuk belajar memotong sama besar, setengah dan seperempat, lalu nyalakan mercusuarnya!"*

---

#### Wilayah 2 — *Selat Ramai* (`Fase B`, batas teks layar ≤ 16 kata/ketukan)

##### `T06` — Pulau Karang (`Penjumlahan dan pengurangan sampai 1.000`)
- **Ketukan 1 (`intro_t06_1`)** | `ekspresiNumi`: `senang` | `intensitasPijar`: `0.55`
  - **Teks layar (12 kata):** *"Selamat datang di Selat Ramai, {nama}! Pulau Karang dipenuhi ratusan kerang berkilau."*
  - **Naskah suara Ogg (netral-nama):** *"Selamat datang di Selat Ramai! Pulau Karang punya ratusan kerang indah, tapi mercusuarnya masih padam."*
- **Ketukan 2 (`intro_t06_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `0.88`
  - **Teks layar (11 kata):** *"Ayo susun ratusan, puluhan, dan satuan untuk menyingkap Kabut Lupa!"*
  - **Naskah suara Ogg (netral-nama):** *"Ayo jumlahkan dan kurangkan bilangan sampai seribu per kolom agar cahayanya kembali bersinar!"*

##### `T07` — Pulau Kupu-kupu (`Perkalian sampai 100`)
- **Ketukan 1 (`intro_t07_1`)** | `ekspresiNumi`: `senang` | `intensitasPijar`: `0.55`
  - **Teks layar (12 kata):** *"Lihat taman ini, {nama}! Kupu-kupu terbang berkelompok rapi di Pulau Kupu-kupu."*
  - **Naskah suara Ogg (netral-nama):** *"Indah sekali Pulau Kupu-kupu! Kupu-kupunya hinggap dalam kelompok rapi di setiap bunga."*
- **Ketukan 2 (`intro_t07_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `0.90`
  - **Teks layar (11 kata):** *"Gunakan jurus perkalian cepat supaya kita bisa menyalakan Mercusuar ini!"*
  - **Naskah suara Ogg (netral-nama):** *"Dengan perkalian, kita bisa menghitung banyak kelompok dengan cepat. Ayo mulai!"*

##### `T08` — Pulau Pasar Apung (`Pembagian sampai 100`)
- **Ketukan 1 (`intro_t08_1`)** | `ekspresiNumi`: `berpikir` | `intensitasPijar`: `0.50`
  - **Teks layar (12 kata):** *"Ramai sekali di Pulau Pasar Apung, {nama}! Banyak perahu menunggu kiriman rata."*
  - **Naskah suara Ogg (netral-nama):** *"Kita berlabuh di Pulau Pasar Apung! Para pedagang perlu membagi barang sama rata ke tiap perahu."*
- **Ketukan 2 (`intro_t08_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `0.88`
  - **Teks layar (11 kata):** *"Ayo bantu membagi rata dengan pembagian agar Mercusuar kembali menyala!"*
  - **Naskah suara Ogg (netral-nama):** *"Ayo gunakan pembagian untuk membagi semuanya adil dan merata, lalu nyalakan mercusuarnya!"*

##### `T09` — Pulau Kue (`Pecahan senilai dan membandingkan pecahan`)
- **Ketukan 1 (`intro_t09_1`)** | `ekspresiNumi`: `senang` | `intensitasPijar`: `0.55`
  - **Teks layar (12 kata):** *"Harum sekali, {nama}! Di Pulau Kue, setiap potongan punya ukuran berbeda-beda."*
  - **Naskah suara Ogg (netral-nama):** *"Hmm, harum sekali Pulau Kue! Di sini ada potongan kue yang tampak berbeda tapi ukurannya sama."*
- **Ketukan 2 (`intro_t09_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `0.90`
  - **Teks layar (11 kata):** *"Temukan pecahan senilai dan bandingkan besarnya untuk membuka jalan selanjutnya!"*
  - **Naskah suara Ogg (netral-nama):** *"Ayo cari pecahan senilai dan bandingkan besarnya untuk menyalakan Mercusuar terakhir di Selat Ramai!"*

---

#### Wilayah 3 — *Lautan Bintang* (`Fase C`, batas teks layar ≤ 16 kata/ketukan)

##### `T10` — Pulau Pelabuhan (`Operasi hitung sampai 100.000 dan soal cerita`)
- **Ketukan 1 (`intro_t10_1`)** | `ekspresiNumi`: `bangga` | `intensitasPijar`: `0.60`
  - **Teks layar (12 kata):** *"Kita masuk Lautan Bintang, {nama}! Pulau Pelabuhan jadi gerbang penuh perhitungan belanja."*
  - **Naskah suara Ogg (netral-nama):** *"Luar biasa, kita memasuki Lautan Bintang! Di Pulau Pelabuhan, kapal-kapal sibuk menghitung bekal dan harga barang."*
- **Ketukan 2 (`intro_t10_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `0.92`
  - **Teks layar (11 kata):** *"Pecahkan soal cerita uang dan bilangan besar untuk menyalakan Mercusuar!"*
  - **Naskah suara Ogg (netral-nama):** *"Ayo bantu hitung belanja dan kembalian dengan cermat supaya Mercusuar Pelabuhan berpendar terang!"*

##### `T11` — Pulau Roti (`Penjumlahan dan pengurangan pecahan`)
- **Ketukan 1 (`intro_t11_1`)** | `ekspresiNumi`: `berpikir` | `intensitasPijar`: `0.55`
  - **Teks layar (12 kata):** *"Tiba di Pulau Roti, {nama}! Takaran resep roti butuh gabungan potongan pecahan."*
  - **Naskah suara Ogg (netral-nama):** *"Selamat datang di Pulau Roti! Di dapur pelabuhan ini, takaran tepung dan gula memakai berbagai pecahan."*
- **Ketukan 2 (`intro_t11_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `0.92`
  - **Teks layar (11 kata):** *"Samakan potongan, lalu jumlahkan atau kurangkan pecahannya agar kabut tersingkap!"*
  - **Naskah suara Ogg (netral-nama):** *"Ayo samakan penyebutnya lalu hitung jumlah dan sisa pecahan untuk menerangi Pulau Roti!"*

##### `T12` — Pulau Mercusuar (`KPK dan FPB`)
- **Ketukan 1 (`intro_t12_1`)** | `ekspresiNumi`: `bangga` | `intensitasPijar`: `0.65`
  - **Teks layar (13 kata):** *"Akhirnya kita tiba di Pulau Mercusuar, {nama}! Menara tertinggi Samudra Angka menanti cahaya."*
  - **Naskah suara Ogg (netral-nama):** *"Akhirnya kita sampai di Pulau Mercusuar! Ini adalah menara cahaya tertinggi di seluruh Samudra Angka."*
- **Ketukan 2 (`intro_t12_2`)** | `ekspresiNumi`: `semangat` | `intensitasPijar`: `1.00`
  - **Teks layar (12 kata):** *"Pecahkan tantangan KPK dan FPB bersama Pijar untuk menerangi seluruh lautan!"*
  - **Naskah suara Ogg (netral-nama):** *"Ayo taklukkan tantangan KPK dan FPB bersama Pijar agar seluruh Samudra Angka bersinar penuh!"*

---

### 3. Daftar Aset Baku & Urutan Produksi 24 Klip Ogg Opus

- **Direktori target aset:** `app/assets/audio/intro/`
- **Format seragam (Tiket 07):** Ogg Opus, mono, 32 kbps, 48 kHz, normalisasi `-16 LUFS`, durasi target `4,5–6,5 detik` per klip (~20–28 KB/klip → **total 24 klip ≈ 0,55–0,68 MB**).
- **Urutan Produksi Bertahap (selaras dengan *Vertical Slice* Tiket 10):**
  1. **Gelombang 1 (6 klip pertama — *Vertical Slice*):** `intro_t01_1.ogg`, `intro_t01_2.ogg`, `intro_t02_1.ogg`, `intro_t02_2.ogg`, `intro_t05_1.ogg`, `intro_t05_2.ogg` *(diproduksi bersamaan dengan 9 klip `kenalan_t01_1..3`, `kenalan_t02_1..3`, `kenalan_t05_1..3` agar 1 karakter vokal 100% konsisten sejak awal)*.
  2. **Gelombang 2 (12 klip — Penutup *Teluk Pagi* & *Selat Ramai*):** `intro_t03_1..2.ogg`, `intro_t04_1..2.ogg`, `intro_t06_1..2.ogg`, `intro_t07_1..2.ogg`, `intro_t08_1..2.ogg`, `intro_t09_1..2.ogg` *(plus 6 klip `kenalan_t03_1..3`, `kenalan_t04_1..3`)*.
  3. **Gelombang 3 (6 klip — *Lautan Bintang*):** `intro_t10_1..2.ogg`, `intro_t11_1..2.ogg`, `intro_t12_1..2.ogg`.
