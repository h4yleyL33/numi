import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Peristiwa *one-shot* deterministik saat siswa kembali ke `Samudra Angka`
/// setelah lulus Mastery Test dan menyalakan `Mercusuar` sebuah `Pulau`.
///
/// Memicu sekuens peta non-blocking ≤ 1,5 dtk:
/// `Kabut Lupa` menyibak -> `Mercusuar` menyala -> perahu 2.5D berlayar.
@immutable
class PerayaanPetaTertunda {
  const PerayaanPetaTertunda({
    required this.topikLulusId,
    this.topikTujuanBaruId,
    this.gantiWilayah = false,
    this.semuaMercusuarMenyala = false,
  });

  final String topikLulusId;
  final String? topikTujuanBaruId;
  final bool gantiWilayah;
  final bool semuaMercusuarMenyala;

  @override
  bool operator ==(Object other) =>
      other is PerayaanPetaTertunda &&
      other.topikLulusId == topikLulusId &&
      other.topikTujuanBaruId == topikTujuanBaruId &&
      other.gantiWilayah == gantiWilayah &&
      other.semuaMercusuarMenyala == semuaMercusuarMenyala;

  @override
  int get hashCode => Object.hash(
    topikLulusId,
    topikTujuanBaruId,
    gantiWilayah,
    semuaMercusuarMenyala,
  );
}

final perayaanPetaTertundaProvider =
    NotifierProvider<PerayaanPetaTertundaNotifier, PerayaanPetaTertunda?>(
      PerayaanPetaTertundaNotifier.new,
    );

class PerayaanPetaTertundaNotifier extends Notifier<PerayaanPetaTertunda?> {
  @override
  PerayaanPetaTertunda? build() => null;

  void jadwalkan(PerayaanPetaTertunda perayaan) {
    state = perayaan;
  }

  PerayaanPetaTertunda? ambil() {
    final ada = state;
    state = null;
    return ada;
  }

  void bersihkan() {
    state = null;
  }
}
