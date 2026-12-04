import 'package:flutter/material.dart';

import 'latar_samudra_hidup.dart';

const _folder = 'assets/krayon';

/// Pembungkus latar kompatibel-mundur yang kini mendelegasikan ke
/// [LatarSamudraHidup] ber-animasi 2.5D dengan tekstur WebP ringan.
class LatarKrayon extends StatelessWidget {
  const LatarKrayon({
    super.key,
    required this.child,
    this.topikId,
    this.ilustrasi,
    this.scrimKontras = false,
    this.mercusuarMenyala = false,
    this.animasiAktif = true,
  });

  final Widget child;
  final String? topikId;
  final String? ilustrasi;
  final bool scrimKontras;
  final bool mercusuarMenyala;
  final bool animasiAktif;

  @override
  Widget build(BuildContext context) => LatarSamudraHidup(
    topikId: topikId,
    ilustrasi: ilustrasi,
    scrimKontras: scrimKontras,
    mercusuarMenyala: mercusuarMenyala,
    animasiAktif: animasiAktif,
    child: child,
  );
}

BoxDecoration kertasKrayon(String aset) => BoxDecoration(
  image: DecorationImage(
    image: AssetImage('$_folder/$aset.png'),
    fit: BoxFit.fill,
  ),
);

int? kolomPulauKrayon(String topikId) => switch (topikId) {
  'T01' => 0,
  'T02' => 1,
  'T03' => 2,
  'T04' => 3,
  _ => null,
};

/// Menampilkan satu bagian atlas WebP sesuai posisi dan potongan di Figma.
class IlustrasiKrayon extends StatelessWidget {
  const IlustrasiKrayon({
    super.key,
    required this.kolom,
    required this.lebar,
    required this.tinggi,
    this.posisiY = 0,
    this.skalaY = 3,
  });

  final int kolom;
  final double lebar;
  final double tinggi;
  final double posisiY;
  final double skalaY;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: lebar,
    height: tinggi,
    child: ClipRect(
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: lebar * 4,
        maxWidth: lebar * 4,
        minHeight: tinggi * skalaY,
        maxHeight: tinggi * skalaY,
        child: Transform.translate(
          offset: Offset(-lebar * kolom, -tinggi * posisiY),
          child: Image.asset(
            '$_folder/atlas.webp',
            fit: BoxFit.fill,
            excludeFromSemantics: true,
          ),
        ),
      ),
    ),
  );
}
