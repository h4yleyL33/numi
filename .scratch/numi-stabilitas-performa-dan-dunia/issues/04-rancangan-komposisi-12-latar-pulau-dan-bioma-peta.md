# Rancangan Komposisi, Arsitektur Cache & Katalog Visual 12 Latar Pulau, Bioma Peta Samudra Angka, dan Polesan Intro Pulau

Type: grilling
Status: resolved
Blocked by: 02

## Question

Di atas *seam* pemisahan lapisan statis ter-cache vs lapisan animasi tipis dari [Eliminasi 5 Bottleneck Performa 60 FPS pada Peta Samudra Angka, Numi, dan LatarSamudraHidup](02-eliminasi-bottleneck-60fps-peta-numi-dan-latar.md), bagaimana kita merancang katalog detail visual 12 latar `Pulau` (`T01`–`T12`), kekayaan bioma 3 `Wilayah` di peta `Samudra Angka`, serta polesan ringan `Intro Pulau` agar setiap pulau terasa hidup, kaya (memiliki rumah/bangunan khas, pohon/semak/perairan, fauna/serangga kecil, dan waktu hari unik — jauh dari kesan monoton), namun tetap rapi secara kode, ringan 60 fps, dan mempertahankan keterbacaan soal WCAG AA?

Keputusan yang perlu dikunci dalam tiket ini:
1. **Katalog 12 `Pulau` (`T01`–`T12`)**: Komposisi 4 lapis kedalaman (langit/waktu hari, cakrawala/bukit jauh, arsitektur rumah/bangunan + pohon/semak/perairan menengah, bingkai sudut depan + elemen gerak ringan seperti camar, lebah, kupu-kupu, ikan, lentera, asap cerobong, kincir, `Pijar`) untuk tiap `Pulau`.
2. **Bingkai Komposisi & Scrim Keterbacaan**: Aturan zona aman tengah untuk kartu soal (`Kenalan`/`Lesson`/`Mastery`) agar detail rumah & pohon di tepi kiri–kanan, bawah, dan langit atas tetap tampak jelas saat scrim tengah ditipiskan.
3. **Variasi Bioma 3 `Wilayah` di Peta `Samudra Angka`**: Elemen laut statis ter-cache & ambient tipis yang membedakan *Teluk Pagi*, *Selat Ramai*, dan *Lautan Bintang*.
4. **Arsitektur Modul Bersih**: Struktur pemecahan *painter* latar 12 `Pulau` ke modul/komponen tematik (tanpa membuat 1 file raksasa 4000 baris) di balik *seam* tunggal `LatarSamudraHidup`, plus polesan ringan `Intro Pulau`.


## Answer

Seluruh 5 keputusan rancangan dunia latar kaya untuk 12 `Pulau`, bioma 3 `Wilayah` peta `Samudra Angka`, polesan ringan `Intro Pulau`, dan arsitektur modul bersih telah disetujui pengguna dan dikunci:

### 1. Katalog Visual 12 Latar `Pulau` (`T01`–`T12`) — 4 Lapis Kedalaman
- **Wilayah Teluk Pagi (`T01`–`T05`):**
  - `T01 Pulau Kerikil` (fajar pirus–emas): gubuk nelayan kayu berjendela hangat + `Mercusuar` jauh; teluk berpantulan, rumput pantai, semak pesisir, gugusan kerikil warna-warni; ambient: 2 camar melayang, riak pantai, `Pijar`, sorot `Mercusuar`.
  - `T02 Pulau Kelapa` (pagi tropis cerah): rumah panggung kayu beratap rumbia + ayunan/keranjang kelapa; rumpun kelapa bertingkat kiri–kanan, semak pakis, laguna biru; ambient: daun kelapa melambai pelan, awan pagi, `Pijar`.
  - `T03 Pulau Pelangi` (cerah pasca hujan): 2 pondok bukit pastel + jembatan kayu melengkung; pelangi 5 warna, sungai berkelok, pohon bulat rimbun, padang bunga & semak; ambient: kelopak/kupu-kupu kecil, riak sungai, awan lembut.
  - `T04 Pulau Kabut` (pagi sejuk berkabut): kabin kayu pinus beratap curam + cerobong & dermaga danau; pegunungan 3 tingkat, hutan pinus beragam tinggi, air terjun & danau toska; ambient: pita kabut perak mengalir, asap cerobong halus, riak air terjun.
  - `T05 Pulau Semangka` (siang kebun segar): pondok kebun berpagar kayu + lumbung kecil; pohon buah rimbun, semak & sulur semangka, buah utuh & irisan; ambient: lebah/kumbang kecil terbang, awan siang, `Pijar`.
- **Wilayah Selat Ramai (`T06`–`T09`):**
  - `T06 Pulau Karang` (siang laguna koral): rumah pesisir batu koral beratap lengkung + gerbang karang alami; laguna toska bening, terumbu aneka bentuk, rumput laut & bintang laut; ambient: gelembung/ikan kecil melintas, kilau laguna.
  - `T07 Pulau Kupu-kupu` (siang taman pastel): gazebo taman kayu + rumah kebun bunga beratap melengkung; pohon bunga rimbun (pink & lavender) berbatang detail, semak berbunga, jalan setapak; ambient: 5 kupu-kupu berkepak & kelopak gugur pelan.
  - `T08 Pulau Pasar Apung` (sore hangat di kanal): deretan rumah rakit & warung kanopi belang berjendela; kanal sungai sore berpantulan, pohon tepi sungai, semak air & teratai; ambient: sampan buah bergoyang pelan, riak kanal, lentera sore.
  - `T09 Pulau Kue` (sore manis pastel): toko kue mungil beratap krim & cerobong + lengkung bendera pesta; bukit pastel berlapis frosting, pohon beri/permen, semak bunga gula; ambient: asap manis cerobong, kilau bintang gula, awan pastel.
- **Wilayah Lautan Bintang (`T10`–`T12`):**
  - `T10 Pulau Pelabuhan` (senja emas–nila): gudang & rumah pelabuhan berjendela menyala + tiang lentera dermaga; pelabuhan senja berpantulan cahaya jendela, papan kayu & tonggak dermaga; ambient: kapal layar melintas jauh, lentera dermaga berkedip hangat.
  - `T11 Pulau Roti` (senja keemasan hangat): kincir angin tinggi + pondok pembuat roti berjendela hangat & pagar; bukit ladang gandum bertekstur, pohon cemara emas & semak bukit; ambient: bilah kincir berputar pelan, asap oven hangat naik.
  - `T12 Pulau Mercusuar` (malam aurora berbintang): menara `Mercusuar` Agung + rumah penjaga mercusuar di tebing batu; tebing bertingkat, laut malam reflektif, pohon pinus siluet, rasi bintang & aurora tipis; ambient: sorot emas `Mercusuar` menyapu, bintang berkedip, `Pijar` terang.

### 2. Bingkai Komposisi & Scrim Keterbacaan (WCAG AA)
- **`Intro Pulau` & layar hasil (`scrimKontras: false`):** 0% scrim — seluruh 4 lapis latar tampil jernih penuh.
- **`Kenalan`, `Lesson`, & `Mastery` (`scrimKontras: true`):** tempatkan rumah, pohon besar, semak, dan detail utama pada bingkai tepi kiri–kanan, kaki bawah, dan langit atas; tipiskan scrim tengah dari 68% menjadi **~24%** untuk pulau terang dan **~34%** untuk `T12` malam, sementara kartu soal & tombol pilihan tetap solid ber-kontras tinggi WCAG AA.

### 3. Variasi Bioma 3 `Wilayah` di Peta `Samudra Angka`
- **Teluk Pagi:** gosong pasir emas, gugusan terumbu dangkal pirus (statis), siluet camar lembut (ambient).
- **Selat Ramai:** pita arus selat, pelampung/tanda alur laut (statis), perahu nelayan kecil & riak arus (ambient).
- **Lautan Bintang:** pantulan aurora/nebula air lembut & garis rasi bintang di laut malam (statis), lentera apung hangat & bintang berkedip (ambient).

### 4. Polesan Ringan `Intro Pulau` (`PanggungIntroPulau`)
- Header `Wilayah` & `Pulau` dibungkus pil kontras adaptif (otomatis terbaca jelas pada latar gelap/senja `T10` & `T12`).
- Kartu dialog lebih ramping (`alpha 0.94`) dengan transisi `fade + slide-up` ringan antar ketukan 1 → ketukan 2 agar rumah & pohon di latar lebih lapang terlihat.
- Tetap 2 ketukan cepat (~10–15 detik) dengan tombol **`Lewati`** aktif sejak detik ke-0.

### 5. Arsitektur Modul Bersih di Balik *Seam* `LatarSamudraHidup`
- Pertahankan 1 *seam* publik tunggal `LatarSamudraHidup` di `app/lib/core/widgets/latar_samudra_hidup.dart` (0 perubahan pada layar pemanggil).
- Pecah implementasi internal ke folder `app/lib/core/widgets/latar/` berisi 5 berkas modular:
  1. `elemen_latar_bersama.dart` (rumah/pondok, pohon, semak, awan, pantulan air, pencahayaan bersama)
  2. `latar_teluk_pagi.dart` (`T01`–`T05` statis + ambient)
  3. `latar_selat_ramai.dart` (`T06`–`T09` statis + ambient)
  4. `latar_lautan_bintang.dart` (`T10`–`T12` statis + ambient)
  5. `pelukis_latar_pulau.dart` (dispatcher `PelukisLatarStatisPulau` & `PelukisLapisanAmbientPulau`)
