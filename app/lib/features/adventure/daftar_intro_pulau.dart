import 'package:flutter/foundation.dart';

import '../mascot/numi_mascot_contract.dart';

/// Satu ketukan singkat pada `Intro Pulau` (maks. 2 ketukan per `Pulau`).
@immutable
class LangkahIntro {
  const LangkahIntro({
    required this.teksLayarTemplate,
    required this.kunciAudioOgg,
    required this.ekspresiNumi,
    required this.intensitasPijar,
  });

  /// Template teks layar dengan placeholder `{nama}` (khusus ketukan 1).
  final String teksLayarTemplate;

  /// Kunci aset audio pra-rekam netral-nama (mis. `intro_t01_1`).
  final String kunciAudioOgg;
  final EkspresiNumi ekspresiNumi;
  final double intensitasPijar;

  String teksUntuk(String namaPanggilan) {
    final bersih = namaPanggilan.trim().isEmpty ? 'Teman' : namaPanggilan.trim();
    return teksLayarTemplate.replaceAll('{nama}', bersih);
  }
}

/// Spesifikasi `Intro Pulau` 2 ketukan untuk satu `Pulau` (`T01`–`T12`).
@immutable
class IntroPulauSpec {
  const IntroPulauSpec({
    required this.topikId,
    required this.langkah,
  });

  final String topikId;
  final List<LangkahIntro> langkah;
}

/// Katalog lengkap 12 `Intro Pulau` × 2 ketukan (= 24 klip audio netral-nama)
/// sesuai naskah terkunci di 3 `Wilayah` (`Teluk Pagi`, `Selat Ramai`, `Lautan Bintang`).
const daftarIntroPulau = <String, IntroPulauSpec>{
  // Wilayah 1 — Teluk Pagi (Fase A, <= 8-10 kata/ketukan)
  'T01': IntroPulauSpec(
    topikId: 'T01',
    langkah: [
      LangkahIntro(
        teksLayarTemplate: 'Halo {nama}! Kabut Lupa menutupi Pulau Kerikil.',
        kunciAudioOgg: 'intro_t01_1',
        ekspresiNumi: EkspresiNumi.berpikir,
        intensitasPijar: 0.45,
      ),
      LangkahIntro(
        teksLayarTemplate:
            'Ayo hitung kerikil bersama untuk menyalakan Mercusuar!',
        kunciAudioOgg: 'intro_t01_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 0.85,
      ),
    ],
  ),
  'T02': IntroPulauSpec(
    topikId: 'T02',
    langkah: [
      LangkahIntro(
        teksLayarTemplate: 'Hai {nama}, banyak kelapa tersusun di Pulau Kelapa!',
        kunciAudioOgg: 'intro_t02_1',
        ekspresiNumi: EkspresiNumi.senang,
        intensitasPijar: 0.50,
      ),
      LangkahIntro(
        teksLayarTemplate: 'Yuk ikat puluhan dan satuan agar kabut hilang!',
        kunciAudioOgg: 'intro_t02_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 0.85,
      ),
    ],
  ),
  'T03': IntroPulauSpec(
    topikId: 'T03',
    langkah: [
      LangkahIntro(
        teksLayarTemplate: 'Lihat {nama}, warna Pulau Pelangi memudar kena kabut.',
        kunciAudioOgg: 'intro_t03_1',
        ekspresiNumi: EkspresiNumi.berpikir,
        intensitasPijar: 0.45,
      ),
      LangkahIntro(
        teksLayarTemplate: 'Ayo gabungkan benda untuk menerangi pelangi lagi!',
        kunciAudioOgg: 'intro_t03_2',
        ekspresiNumi: EkspresiNumi.senang,
        intensitasPijar: 0.90,
      ),
    ],
  ),
  'T04': IntroPulauSpec(
    topikId: 'T04',
    langkah: [
      LangkahIntro(
        teksLayarTemplate: 'Wah {nama}, awan tebal menyelimuti Pulau Kabut.',
        kunciAudioOgg: 'intro_t04_1',
        ekspresiNumi: EkspresiNumi.berpikir,
        intensitasPijar: 0.40,
      ),
      LangkahIntro(
        teksLayarTemplate:
            'Ayo kurangi kabut sedikit demi sedikit sampai cerah!',
        kunciAudioOgg: 'intro_t04_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 0.85,
      ),
    ],
  ),
  'T05': IntroPulauSpec(
    topikId: 'T05',
    langkah: [
      LangkahIntro(
        teksLayarTemplate:
            'Halo {nama}! Semangka segar menanti di Pulau Semangka.',
        kunciAudioOgg: 'intro_t05_1',
        ekspresiNumi: EkspresiNumi.senang,
        intensitasPijar: 0.55,
      ),
      LangkahIntro(
        teksLayarTemplate:
            'Yuk potong setengah dan seperempat untuk nyalakan Mercusuar!',
        kunciAudioOgg: 'intro_t05_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 0.90,
      ),
    ],
  ),

  // Wilayah 2 — Selat Ramai (Fase B, <= 16 kata/ketukan)
  'T06': IntroPulauSpec(
    topikId: 'T06',
    langkah: [
      LangkahIntro(
        teksLayarTemplate:
            'Selamat datang di Selat Ramai, {nama}! Pulau Karang dipenuhi ratusan kerang berkilau.',
        kunciAudioOgg: 'intro_t06_1',
        ekspresiNumi: EkspresiNumi.senang,
        intensitasPijar: 0.55,
      ),
      LangkahIntro(
        teksLayarTemplate:
            'Ayo susun ratusan, puluhan, dan satuan untuk menyingkap Kabut Lupa!',
        kunciAudioOgg: 'intro_t06_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 0.88,
      ),
    ],
  ),
  'T07': IntroPulauSpec(
    topikId: 'T07',
    langkah: [
      LangkahIntro(
        teksLayarTemplate:
            'Lihat taman ini, {nama}! Kupu-kupu terbang berkelompok rapi di Pulau Kupu-kupu.',
        kunciAudioOgg: 'intro_t07_1',
        ekspresiNumi: EkspresiNumi.senang,
        intensitasPijar: 0.55,
      ),
      LangkahIntro(
        teksLayarTemplate:
            'Gunakan jurus perkalian cepat supaya kita bisa menyalakan Mercusuar ini!',
        kunciAudioOgg: 'intro_t07_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 0.90,
      ),
    ],
  ),
  'T08': IntroPulauSpec(
    topikId: 'T08',
    langkah: [
      LangkahIntro(
        teksLayarTemplate:
            'Ramai sekali di Pulau Pasar Apung, {nama}! Banyak perahu menunggu kiriman rata.',
        kunciAudioOgg: 'intro_t08_1',
        ekspresiNumi: EkspresiNumi.berpikir,
        intensitasPijar: 0.50,
      ),
      LangkahIntro(
        teksLayarTemplate:
            'Ayo bantu membagi rata dengan pembagian agar Mercusuar kembali menyala!',
        kunciAudioOgg: 'intro_t08_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 0.88,
      ),
    ],
  ),
  'T09': IntroPulauSpec(
    topikId: 'T09',
    langkah: [
      LangkahIntro(
        teksLayarTemplate:
            'Harum sekali, {nama}! Di Pulau Kue, setiap potongan punya ukuran berbeda-beda.',
        kunciAudioOgg: 'intro_t09_1',
        ekspresiNumi: EkspresiNumi.senang,
        intensitasPijar: 0.55,
      ),
      LangkahIntro(
        teksLayarTemplate:
            'Temukan pecahan senilai dan bandingkan besarnya untuk membuka jalan selanjutnya!',
        kunciAudioOgg: 'intro_t09_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 0.90,
      ),
    ],
  ),

  // Wilayah 3 — Lautan Bintang (Fase C, <= 16 kata/ketukan)
  'T10': IntroPulauSpec(
    topikId: 'T10',
    langkah: [
      LangkahIntro(
        teksLayarTemplate:
            'Kita masuk Lautan Bintang, {nama}! Pulau Pelabuhan jadi gerbang penuh perhitungan belanja.',
        kunciAudioOgg: 'intro_t10_1',
        ekspresiNumi: EkspresiNumi.bangga,
        intensitasPijar: 0.60,
      ),
      LangkahIntro(
        teksLayarTemplate:
            'Pecahkan soal cerita uang dan bilangan besar untuk menyalakan Mercusuar!',
        kunciAudioOgg: 'intro_t10_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 0.92,
      ),
    ],
  ),
  'T11': IntroPulauSpec(
    topikId: 'T11',
    langkah: [
      LangkahIntro(
        teksLayarTemplate:
            'Tiba di Pulau Roti, {nama}! Takaran resep roti butuh gabungan potongan pecahan.',
        kunciAudioOgg: 'intro_t11_1',
        ekspresiNumi: EkspresiNumi.berpikir,
        intensitasPijar: 0.55,
      ),
      LangkahIntro(
        teksLayarTemplate:
            'Samakan potongan, lalu jumlahkan atau kurangkan pecahannya agar kabut tersingkap!',
        kunciAudioOgg: 'intro_t11_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 0.92,
      ),
    ],
  ),
  'T12': IntroPulauSpec(
    topikId: 'T12',
    langkah: [
      LangkahIntro(
        teksLayarTemplate:
            'Akhirnya kita tiba di Pulau Mercusuar, {nama}! Menara tertinggi Samudra Angka menanti cahaya.',
        kunciAudioOgg: 'intro_t12_1',
        ekspresiNumi: EkspresiNumi.bangga,
        intensitasPijar: 0.65,
      ),
      LangkahIntro(
        teksLayarTemplate:
            'Pecahkan tantangan KPK dan FPB bersama Pijar untuk menerangi seluruh lautan!',
        kunciAudioOgg: 'intro_t12_2',
        ekspresiNumi: EkspresiNumi.semangat,
        intensitasPijar: 1.00,
      ),
    ],
  ),
};

IntroPulauSpec introPulauUntuk(String topikId) =>
    daftarIntroPulau[topikId.toUpperCase()] ?? daftarIntroPulau['T01']!;
