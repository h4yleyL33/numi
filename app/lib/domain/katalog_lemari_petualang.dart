import 'package:flutter/foundation.dart';

import '../data/models/catatan_belajar.dart';
import '../data/models/data_belajar.dart';
import '../features/mascot/numi_mascot_contract.dart';

/// Jenis koleksi gratis berbasis progres di `Lemari Petualang`.
enum JenisHadiahLemari { setPakaian, aksesorisPulau }

/// Slot pemasangan untuk `Aksesoris Pulau`.
enum SlotAksesoris { topi, ransel, lentera, lencanaPulau }

/// Satu koleksi kostum/aksesoris gratis pada `Lemari Petualang`.
@immutable
class ItemLemari {
  const ItemLemari({
    required this.id,
    required this.nama,
    required this.ikon,
    required this.jenis,
    required this.syaratSingkat,
    this.topikIdPemicu,
    this.temaPakaian,
    this.slot,
    this.bawaan = false,
  });

  final String id;
  final String nama;
  final String ikon;
  final JenisHadiahLemari jenis;
  final String syaratSingkat;
  final String? topikIdPemicu;
  final TemaPakaian? temaPakaian;
  final SlotAksesoris? slot;
  final bool bawaan;
}

/// Satu *seam* deterministik untuk seluruh katalog & aturan buka hadiah
/// `Lemari Petualang` murni dari fakta progres [DataBelajar].
///
/// Tidak menambah field apa pun pada [DataBelajar] (`versi: 5` tetap utuh).
class KatalogLemariPetualang {
  const KatalogLemariPetualang._();

  static const setTelukPagi = 'set_teluk_pagi';
  static const setPulauPelangi = 'set_pulau_pelangi';
  static const setLautanBintang = 'set_lautan_bintang';

  static const accTopiBintang = 'acc_topi_bintang';
  static const accRanselPeta = 'acc_ransel_peta';
  static const accLenteraPijar = 'acc_lentera_pijar';

  static const List<ItemLemari> daftarSetPakaian = [
    ItemLemari(
      id: setTelukPagi,
      nama: 'Set Teluk Pagi',
      ikon: '🧭',
      jenis: JenisHadiahLemari.setPakaian,
      temaPakaian: TemaPakaian.telukPagi,
      syaratSingkat: 'Seragam awal penjelajah',
      bawaan: true,
    ),
    ItemLemari(
      id: setPulauPelangi,
      nama: 'Set Pulau Pelangi',
      ikon: '🌈',
      jenis: JenisHadiahLemari.setPakaian,
      temaPakaian: TemaPakaian.pulauPelangi,
      syaratSingkat: 'Nyalakan 1 Mercusuar di Samudra Angka',
    ),
    ItemLemari(
      id: setLautanBintang,
      nama: 'Set Lautan Bintang',
      ikon: '✨',
      jenis: JenisHadiahLemari.setPakaian,
      temaPakaian: TemaPakaian.lautanBintang,
      syaratSingkat: 'Nyalakan 5 Mercusuar atau 1 Mercusuar Lautan Bintang',
    ),
  ];

  static const List<ItemLemari> daftarAksesorisDasar = [
    ItemLemari(
      id: accTopiBintang,
      nama: 'Topi Bintang',
      ikon: '👒',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.topi,
      syaratSingkat: 'Perlengkapan awal Numi',
      bawaan: true,
    ),
    ItemLemari(
      id: accRanselPeta,
      nama: 'Ransel Peta',
      ikon: '🎒',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.ransel,
      syaratSingkat: 'Perlengkapan awal Numi',
      bawaan: true,
    ),
    ItemLemari(
      id: accLenteraPijar,
      nama: 'Lentera Pijar',
      ikon: '🏮',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lentera,
      syaratSingkat: 'Perlengkapan awal Numi',
      bawaan: true,
    ),
  ];

  static const List<ItemLemari> daftarAksesorisPulau = [
    ItemLemari(
      id: 'acc_pulau_t01',
      nama: 'Pin Kerikil Emas',
      ikon: '🪨',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T01',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Kerikil',
    ),
    ItemLemari(
      id: 'acc_pulau_t02',
      nama: 'Pin Kelapa Muda',
      ikon: '🥥',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T02',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Kelapa',
    ),
    ItemLemari(
      id: 'acc_pulau_t03',
      nama: 'Pin Pelangi Pagi',
      ikon: '🌈',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T03',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Pelangi',
    ),
    ItemLemari(
      id: 'acc_pulau_t04',
      nama: 'Pin Awan Cerah',
      ikon: '🌤️',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T04',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Kabut',
    ),
    ItemLemari(
      id: 'acc_pulau_t05',
      nama: 'Pin Semangka Segar',
      ikon: '🍉',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T05',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Semangka',
    ),
    ItemLemari(
      id: 'acc_pulau_t06',
      nama: 'Pin Kerang Karang',
      ikon: '🐚',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T06',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Karang',
    ),
    ItemLemari(
      id: 'acc_pulau_t07',
      nama: 'Pin Sayap Kupu',
      ikon: '🦋',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T07',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Kupu-kupu',
    ),
    ItemLemari(
      id: 'acc_pulau_t08',
      nama: 'Pin Perahu Apung',
      ikon: '🛶',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T08',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Pasar Apung',
    ),
    ItemLemari(
      id: 'acc_pulau_t09',
      nama: 'Pin Kue Manis',
      ikon: '🍰',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T09',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Kue',
    ),
    ItemLemari(
      id: 'acc_pulau_t10',
      nama: 'Pin Jangkar Bintang',
      ikon: '⚓',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T10',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Pelabuhan',
    ),
    ItemLemari(
      id: 'acc_pulau_t11',
      nama: 'Pin Roti Hangat',
      ikon: '🍞',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T11',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Roti',
    ),
    ItemLemari(
      id: 'acc_pulau_t12',
      nama: 'Pin Menara Cahaya',
      ikon: '🗼',
      jenis: JenisHadiahLemari.aksesorisPulau,
      slot: SlotAksesoris.lencanaPulau,
      topikIdPemicu: 'T12',
      syaratSingkat: 'Selesaikan 1 Lesson di Pulau Mercusuar',
    ),
  ];

  static List<ItemLemari> get semuaItem => [
    ...daftarSetPakaian,
    ...daftarAksesorisDasar,
    ...daftarAksesorisPulau,
  ];

  static Set<String> get idBawaan => {
    for (final item in semuaItem)
      if (item.bawaan) item.id,
  };

  static ItemLemari? cariById(String id) {
    for (final item in semuaItem) {
      if (item.id == id) return item;
    }
    return null;
  }

  static String idSetUntukTema(TemaPakaian tema) => switch (tema) {
    TemaPakaian.telukPagi => setTelukPagi,
    TemaPakaian.pulauPelangi => setPulauPelangi,
    TemaPakaian.lautanBintang => setLautanBintang,
  };

  /// Menurunkan 100% koleksi terbuka secara deterministik dari [DataBelajar].
  static Set<String> hitungKoleksiTerbuka(DataBelajar data) {
    final terbuka = <String>{...idBawaan};

    // 1. Hadiah awal: 1 Aksesoris Pulau terbuka setelah Lesson pertama selesai
    //    (atau jika Pulau sudah mastered).
    final topikLessonSelesai = <String>{
      for (final p in data.progresLesson.values)
        if (p.selesai) p.topikId.toUpperCase(),
    };
    final topikMastered = <String>{
      for (final item in daftarAksesorisPulau)
        if (item.topikIdPemicu != null &&
            data.statusTopik(item.topikIdPemicu!) == StatusTopik.mastered)
          item.topikIdPemicu!,
    };
    for (final hasil in data.hasilMastery) {
      if (hasil.lulus) topikMastered.add(hasil.topikId.toUpperCase());
    }

    for (final item in daftarAksesorisPulau) {
      final tid = item.topikIdPemicu;
      if (tid != null &&
          (topikLessonSelesai.contains(tid) || topikMastered.contains(tid))) {
        terbuka.add(item.id);
      }
    }

    // 2. Hadiah puncak: Set Pakaian terbuka setelah lulus Mastery Test.
    if (topikMastered.isNotEmpty) {
      terbuka.add(setPulauPelangi);
    }
    final adaLautanBintangMastered =
        topikMastered.contains('T10') ||
        topikMastered.contains('T11') ||
        topikMastered.contains('T12');
    if (adaLautanBintangMastered || topikMastered.length >= 5) {
      terbuka.add(setLautanBintang);
    }

    return terbuka;
  }

  /// Hadiah baru terbuka yang belum sempat dilihat anak di `Lemari Petualang`.
  static Set<String> hadiahBaruBelumDilihat(
    DataBelajar data,
    Set<String> koleksiDilihat,
  ) => hitungKoleksiTerbuka(data)
      .difference(koleksiDilihat)
      .difference(idBawaan);

  /// Daftar item baru yang terbuka antara kondisi [sebelum] dan [sesudah].
  static List<ItemLemari> hadiahBaruDariPerubahan(
    DataBelajar sebelum,
    DataBelajar sesudah,
  ) {
    final baru = hitungKoleksiTerbuka(
      sesudah,
    ).difference(hitungKoleksiTerbuka(sebelum));
    return [
      for (final item in semuaItem)
        if (baru.contains(item.id)) item,
    ];
  }
}
