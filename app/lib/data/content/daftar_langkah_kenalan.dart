import '../models/penjelasan_interaktif.dart';

/// Katalog lengkap 3 langkah `Penjelasan Interaktif` untuk tahap `Kenalan`
/// di seluruh 12 `Pulau` (`T01`–`T12`), patuh batas kata `Fase A` (≤ 8 kata)
/// & `Fase B–C` (≤ 16 kata) serta memetakan 15 kunci audio Ogg `Fase A`.
const daftarLangkahKenalan = <String, List<LangkahPenjelasan>>{
  // Wilayah Teluk Pagi (Fase A, <= 8 kata/langkah, 15 klip Ogg kenalan_t01_1..t05_3)
  'T01': [
    LangkahPenjelasan(
      teksPendek: 'Ketuk kerikil satu per satu yuk!',
      labelAksi: 'Hitung kerikil',
      kunciAudio: 'kenalan_t01_1',
      spec: SpecMejaBenda(
        mode: ModeMejaBenda.hitungUrut,
        ikonBenda: '🪨',
        jumlahA: 3,
        simbolAkhir: '1, 2, 3 -> ada 3',
      ),
    ),
    LangkahPenjelasan(
      teksPendek: 'Mana kerikil yang lebih banyak?',
      labelAksi: 'Bandingkan',
      kunciAudio: 'kenalan_t01_2',
      spec: SpecMejaBenda(
        mode: ModeMejaBenda.bandingDuaKumpulan,
        ikonBenda: '🪨',
        jumlahA: 7,
        jumlahB: 9,
        tandaBanding: '<',
        simbolAkhir: '7 < 9',
      ),
    ),
    LangkahPenjelasan(
      teksPendek: 'Tujuh lebih sedikit, ditulis 7 < 9.',
      labelAksi: 'Lompat di jalur',
      kunciAudio: 'kenalan_t01_3',
      spec: SpecJalurLompat(
        mode: ModeJalurLompat.urutan,
        mulai: 6,
        langkahA: 1,
        target: 9,
        simbolAkhir: '7 < 9',
      ),
    ),
  ],
  'T02': [
    LangkahPenjelasan(
      teksPendek: 'Sepuluh satuan jadi satu batang puluhan!',
      labelAksi: 'Ikat 10 kelapa',
      kunciAudio: 'kenalan_t02_1',
      spec: SpecPapanNilaiTempat(
        mode: ModeNilaiTempat.ikatPuluhan,
        angkaA: 10,
        simbolAkhir: '10 satuan = 1 puluhan',
      ),
    ),
    LangkahPenjelasan(
      teksPendek: 'Empat batang jadi 40, tambah 7 satuan.',
      labelAksi: 'Lihat nilai tempat',
      kunciAudio: 'kenalan_t02_2',
      spec: SpecPapanNilaiTempat(
        mode: ModeNilaiTempat.balokPuluhanSatuan,
        angkaA: 47,
        simbolAkhir: '4 puluhan (40) + 7 satuan',
      ),
    ),
    LangkahPenjelasan(
      teksPendek: 'Jadi 47 sama dengan 40 + 7.',
      labelAksi: 'Urai 47',
      kunciAudio: 'kenalan_t02_3',
      spec: SpecPapanNilaiTempat(
        mode: ModeNilaiTempat.uraiPuluhanSatuan,
        angkaA: 47,
        simbolAkhir: '47 = 40 + 7',
      ),
    ),
  ],
  'T03': [
    LangkahPenjelasan(
      teksPendek: 'Ada 5 bintang dan 3 bintang.',
      labelAksi: 'Hitung dua keranjang',
      kunciAudio: 'kenalan_t03_1',
      spec: SpecMejaBenda(
        mode: ModeMejaBenda.bandingDuaKumpulan,
        ikonBenda: '⭐',
        jumlahA: 5,
        jumlahB: 3,
        tandaBanding: '+',
        simbolAkhir: '5 dan 3',
      ),
    ),
    LangkahPenjelasan(
      teksPendek: 'Ketuk gabung, hitung semuanya jadi 8!',
      labelAksi: 'Gabung!',
      kunciAudio: 'kenalan_t03_2',
      spec: SpecMejaBenda(
        mode: ModeMejaBenda.gabungDuaKelompok,
        ikonBenda: '⭐',
        jumlahA: 5,
        jumlahB: 3,
        simbolAkhir: '5 + 3 = 8',
      ),
    ),
    LangkahPenjelasan(
      teksPendek: 'Kita tulis 5 + 3 = 8.',
      labelAksi: 'Lompat maju +3',
      kunciAudio: 'kenalan_t03_3',
      spec: SpecJalurLompat(
        mode: ModeJalurLompat.lompatMaju,
        mulai: 5,
        langkahA: 3,
        target: 8,
        simbolAkhir: '5 + 3 = 8',
      ),
    ),
  ],
  'T04': [
    LangkahPenjelasan(
      teksPendek: 'Mulai dari 9 ikan di meja.',
      labelAksi: 'Hitung 9 ikan',
      kunciAudio: 'kenalan_t04_1',
      spec: SpecMejaBenda(
        mode: ModeMejaBenda.hitungUrut,
        ikonBenda: '🐟',
        jumlahA: 9,
        simbolAkhir: 'Mulai dari 9',
      ),
    ),
    LangkahPenjelasan(
      teksPendek: 'Ambil 4 ikan, hitung yang tersisa yuk!',
      labelAksi: 'Ambil 4 ikan',
      kunciAudio: 'kenalan_t04_2',
      spec: SpecMejaBenda(
        mode: ModeMejaBenda.ambilCoret,
        ikonBenda: '🐟',
        jumlahA: 9,
        jumlahB: 4,
        simbolAkhir: '9 - 4 = 5',
      ),
    ),
    LangkahPenjelasan(
      teksPendek: 'Sisanya 5, ditulis 9 - 4 = 5.',
      labelAksi: 'Lompat mundur 4',
      kunciAudio: 'kenalan_t04_3',
      spec: SpecJalurLompat(
        mode: ModeJalurLompat.lompatMundur,
        mulai: 9,
        langkahA: 4,
        target: 5,
        simbolAkhir: '9 - 4 = 5',
      ),
    ),
  ],
  'T05': [
    LangkahPenjelasan(
      teksPendek: 'Potong dua sama besar, ini setengah (1/2)!',
      labelAksi: 'Potong jadi 2',
      kunciAudio: 'kenalan_t05_1',
      spec: SpecPapanPecahan(
        mode: ModePapanPecahan.potongLingkaran,
        pembilangA: 1,
        penyebutA: 2,
        namaBenda: 'semangka',
        simbolAkhir: '1/2 (setengah)',
      ),
    ),
    LangkahPenjelasan(
      teksPendek: 'Potong empat sama besar, satu bagian 1/4!',
      labelAksi: 'Potong jadi 4',
      kunciAudio: 'kenalan_t05_2',
      spec: SpecPapanPecahan(
        mode: ModePapanPecahan.potongLingkaran,
        pembilangA: 1,
        penyebutA: 4,
        namaBenda: 'semangka',
        simbolAkhir: '1/4 (seperempat)',
      ),
    ),
    LangkahPenjelasan(
      teksPendek: 'Setengah lebih besar dari seperempat: 1/2 > 1/4.',
      labelAksi: 'Bandingkan potongan',
      kunciAudio: 'kenalan_t05_3',
      spec: SpecPapanPecahan(
        mode: ModePapanPecahan.bandingDuaPita,
        pembilangA: 1,
        penyebutA: 2,
        pembilangB: 1,
        penyebutB: 4,
        tandaBanding: '>',
        simbolAkhir: '1/2 > 1/4',
      ),
    ),
  ],

  // Wilayah Selat Ramai (Fase B, <= 16 kata/langkah)
  'T06': [
    LangkahPenjelasan(
      teksPendek:
          'Susun rapi per kolom: ratusan, puluhan, dan satuan dari kanan dulu.',
      labelAksi: 'Hitung per kolom',
      spec: SpecPapanNilaiTempat(
        mode: ModeNilaiTempat.susunKolom,
        angkaA: 245,
        angkaB: 132,
        operatorSimbol: '+',
        simbolAkhir: '245 + 132 = 377',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Kalau jumlah satuan lebih dari 9, ketuk untuk simpan 1 ke kolom puluhan!',
      labelAksi: 'Simpan 1 puluhan',
      spec: SpecPapanNilaiTempat(
        mode: ModeNilaiTempat.susunKolom,
        angkaA: 158,
        angkaB: 126,
        operatorSimbol: '+',
        simbolAkhir: '158 + 126 = 284',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Pengurangan juga dari kolom kanan; kalau kurang, pinjam 1 dari kolom kiri.',
      labelAksi: 'Kurangkan kolom',
      spec: SpecPapanNilaiTempat(
        mode: ModeNilaiTempat.susunKolom,
        angkaA: 377,
        angkaB: 132,
        operatorSimbol: '-',
        simbolAkhir: '377 - 132 = 245',
      ),
    ),
  ],
  'T07': [
    LangkahPenjelasan(
      teksPendek:
          'Perkalian adalah penjumlahan berulang: ada 4 kelompok, setiap kelompok berisi 3.',
      labelAksi: 'Lihat 4 kelompok',
      spec: SpecPapanKelompok(
        mode: ModePapanKelompok.arrayWadah,
        jumlahWadah: 4,
        isiPerWadah: 3,
        ikonA: '🦋',
        labelWadah: 'bunga',
        simbolAkhir: '4 kelompok × 3',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Ketuk untuk menjumlahkan berulang: 3 + 3 + 3 + 3 = 12.',
      labelAksi: 'Susun baris',
      spec: SpecPapanKelompok(
        mode: ModePapanKelompok.tautanBerulang,
        jumlahWadah: 4,
        isiPerWadah: 3,
        ikonA: '🦋',
        labelWadah: 'kelompok',
        simbolAkhir: '3 + 3 + 3 + 3 = 12',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Empat kelompok berisi 3 kita tulis singkat: 4 × 3 = 12.',
      labelAksi: 'Nyalakan simbol',
      spec: SpecPapanKelompok(
        mode: ModePapanKelompok.arrayWadah,
        jumlahWadah: 4,
        isiPerWadah: 3,
        ikonA: '🦋',
        labelWadah: 'kelompok',
        simbolAkhir: '4 × 3 = 12',
      ),
    ),
  ],
  'T08': [
    LangkahPenjelasan(
      teksPendek:
          'Pembagian artinya membagi rata: 12 kue dibagi rata ke dalam 3 piring.',
      labelAksi: 'Bagi rata!',
      spec: SpecPapanKelompok(
        mode: ModePapanKelompok.bagiRataWadah,
        jumlahWadah: 3,
        isiPerWadah: 4,
        ikonA: '🍪',
        labelWadah: 'piring',
        simbolAkhir: '12 : 3 = 4',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Setiap piring mendapat 4 kue sama banyak, jadi 12 : 3 = 4.',
      labelAksi: 'Sorot 1 piring',
      spec: SpecPapanKelompok(
        mode: ModePapanKelompok.bagiRataWadah,
        jumlahWadah: 3,
        isiPerWadah: 4,
        ikonA: '🍪',
        labelWadah: 'piring',
        simbolAkhir: '1 piring = 4 kue',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Pembagian kebalikan perkalian: karena 3 × 4 = 12, maka 12 : 3 = 4.',
      labelAksi: 'Balik kartu',
      spec: SpecPapanKelompok(
        mode: ModePapanKelompok.arrayBolakBalik,
        jumlahWadah: 3,
        isiPerWadah: 4,
        ikonA: '🍪',
        labelWadah: 'piring',
        simbolAkhir: '3 × 4 = 12  ↔  12 : 3 = 4',
      ),
    ),
  ],
  'T09': [
    LangkahPenjelasan(
      teksPendek:
          'Ketuk untuk membelah pita 1/2 menjadi 2/4. Panjang bagiannya tetap sama besar!',
      labelAksi: 'Belah ×2',
      spec: SpecPapanPecahan(
        mode: ModePapanPecahan.belahSenilai,
        pembilangA: 1,
        penyebutA: 2,
        faktorPengali: 2,
        simbolAkhir: '1/2 = 2/4',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Agar mudah membandingkan pecahan, ketuk untuk menyamakan ukuran potongannya ke penyebut sama.',
      labelAksi: 'Samakan penyebut',
      spec: SpecPapanPecahan(
        mode: ModePapanPecahan.samakanLaluBanding,
        pembilangA: 1,
        penyebutA: 2,
        pembilangB: 2,
        penyebutB: 3,
        tandaBanding: '<',
        simbolAkhir: '3/6 < 4/6 -> 1/2 < 2/3',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Kalikan pembilang dan penyebut dengan angka sama untuk mencari pecahan senilai.',
      labelAksi: 'Belah ×3',
      spec: SpecPapanPecahan(
        mode: ModePapanPecahan.belahSenilai,
        pembilangA: 1,
        penyebutA: 2,
        faktorPengali: 3,
        simbolAkhir: '1/2 = 3/6',
      ),
    ),
  ],

  // Wilayah Lautan Bintang (Fase C, <= 16 kata/langkah)
  'T10': [
    LangkahPenjelasan(
      teksPendek:
          'Pada soal cerita uang, temukan dulu jumlah barang, harga satuan, dan uang dibayar.',
      labelAksi: 'Hitung belanja',
      spec: SpecPapanKelompok(
        mode: ModePapanKelompok.belanjaRupiah,
        jumlahWadah: 3,
        isiPerWadah: 1,
        hargaSatuan: 12500,
        ikonA: '📓',
        labelWadah: 'barang',
        simbolAkhir: '3 × Rp12.500 = Rp37.500',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Hitung belanja dengan perkalian, lalu hitung kembalian dengan susun kolom pengurangan Rupiah.',
      labelAksi: 'Hitung kembalian',
      spec: SpecPapanNilaiTempat(
        mode: ModeNilaiTempat.susunKolom,
        angkaA: 50000,
        angkaB: 37500,
        operatorSimbol: '-',
        modeUang: true,
        simbolAkhir: 'Rp50.000 - Rp37.500 = Rp12.500',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Selalu cek kewajaran: total belanja ditambah kembalian harus sama dengan uang bayar.',
      labelAksi: 'Cek jumlah',
      spec: SpecPapanNilaiTempat(
        mode: ModeNilaiTempat.susunKolom,
        angkaA: 37500,
        angkaB: 12500,
        operatorSimbol: '+',
        modeUang: true,
        simbolAkhir: 'Rp37.500 + Rp12.500 = Rp50.000',
      ),
    ),
  ],
  'T11': [
    LangkahPenjelasan(
      teksPendek:
          'Jika penyebut sudah sama, cukup jumlahkan atau kurangkan pembilangnya: 1/4 + 2/4 = 3/4.',
      labelAksi: 'Gabung arsiran',
      spec: SpecPapanPecahan(
        mode: ModePapanPecahan.gabungPenyebutSama,
        pembilangA: 1,
        penyebutA: 4,
        pembilangB: 2,
        penyebutB: 4,
        simbolAkhir: '1/4 + 2/4 = 3/4',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Jika penyebut berbeda, ketuk untuk menyamakan potongan dulu, lalu gabungkan bagian yang diarsir.',
      labelAksi: 'Samakan & gabung',
      spec: SpecPapanPecahan(
        mode: ModePapanPecahan.samakanLaluGabung,
        pembilangA: 1,
        penyebutA: 2,
        pembilangB: 1,
        penyebutB: 4,
        faktorPengali: 2,
        simbolAkhir: '2/4 + 1/4 = 3/4',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Ingat: penyebut tidak ikut dijumlahkan, hanya pembilangnya setelah potongan berukuran sama.',
      labelAksi: 'Ambil 1/4',
      spec: SpecPapanPecahan(
        mode: ModePapanPecahan.ambilPenyebutSama,
        pembilangA: 3,
        penyebutA: 4,
        pembilangB: 1,
        penyebutB: 4,
        simbolAkhir: '3/4 - 1/4 = 2/4',
      ),
    ),
  ],
  'T12': [
    LangkahPenjelasan(
      teksPendek:
          'Ketuk untuk melihat dua penanda melompat 4 dan 6 hingga bertemu pertama di 12 (KPK).',
      labelAksi: 'Lompat bersama!',
      spec: SpecJalurLompat(
        mode: ModeJalurLompat.duaPenandaKpk,
        mulai: 0,
        langkahA: 4,
        langkahB: 6,
        target: 12,
        labelA: '+4',
        labelB: '+6',
        simbolAkhir: 'KPK(4, 6) = 12',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'Ketuk untuk membagi apel dan jeruk sama rata ke keranjang terbanyak: itulah FPB!',
      labelAksi: 'Bagi rata',
      spec: SpecPapanKelompok(
        mode: ModePapanKelompok.paketFpb,
        jumlahWadah: 6,
        isiPerWadah: 2,
        isiKeduaPerWadah: 3,
        ikonA: '🍎',
        ikonB: '🍊',
        labelWadah: 'keranjang',
        simbolAkhir: 'FPB(12, 18) = 6 keranjang',
      ),
    ),
    LangkahPenjelasan(
      teksPendek:
          'KPK mencari waktu bertemu lagi; FPB mencari jumlah kelompok sama rata terbanyak.',
      labelAksi: 'Banding KPK & FPB',
      spec: SpecJalurLompat(
        mode: ModeJalurLompat.duaPenandaKpk,
        mulai: 0,
        langkahA: 3,
        langkahB: 4,
        target: 12,
        labelA: 'KPK (+3)',
        labelB: 'KPK (+4)',
        simbolAkhir: 'Bertemu lagi -> KPK · Bagi rata -> FPB',
      ),
    ),
  ],
};

List<LangkahPenjelasan> langkahKenalanUntuk(String topikId) =>
    daftarLangkahKenalan[topikId.toUpperCase()] ?? const [];
