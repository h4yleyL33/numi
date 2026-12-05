import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'elemen_latar_bersama.dart';

/// Latar statis & ambient untuk Wilayah **Lautan Bintang** (`T10`–`T12`).
///
/// Seluruh 3 `Pulau` (`T10` Pelabuhan senja, `T11` Roti keemasan,
/// `T12` Mercusuar malam aurora) memakai 4 lapis kedalaman statis ter-cache +
/// lapisan ambient tipis tanpa blur berat.
class LatarLautanBintang {
  const LatarLautanBintang._();

  static void lukisStatis(
    Canvas canvas,
    double w,
    double h,
    String id,
    double px,
  ) {
    switch (id) {
      case 'T10':
        _lukisStatisT10PulauPelabuhan(canvas, w, h, px);
      case 'T11':
        _lukisStatisT11PulauRoti(canvas, w, h, px);
      default:
        _lukisStatisT12PulauMercusuar(canvas, w, h, px);
    }
  }

  static void lukisAmbient(
    Canvas canvas,
    double w,
    double h,
    String id,
    double fase,
    double px,
  ) {
    switch (id) {
      case 'T10':
        _lukisAmbientT10PulauPelabuhan(canvas, w, h, fase, px);
      case 'T11':
        _lukisAmbientT11PulauRoti(canvas, w, h, fase, px);
      default:
        _lukisAmbientT12PulauMercusuar(canvas, w, h, fase, px);
    }
  }

  /// **T10 Pulau Pelabuhan (Senja Emas–Nila):**
  /// Gudang & rumah pelabuhan berjendela menyala + tiang lentera dermaga,
  /// pelabuhan senja berpantulan cahaya jendela, papan kayu & tonggak dermaga.
  static void _lukisStatisT10PulauPelabuhan(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    final suryaX = w * 0.78 + px * 0.3;
    ElemenLatarBersama.lukisMatahariSurya(
      canvas,
      Offset(suryaX, h * 0.16),
      46 * s,
      warnaInti: const Color(0xFFFFF3C6),
      warnaHalo: const Color(0x99FFB666),
      adaSinar: true,
    );

    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.64,
      0.095,
      const Color(0xFF456D8F),
      px * 0.25,
      warnaBawah: const Color(0xFF315270),
      puncakKiri: 0.24,
      puncakKanan: 0.78,
    );
    ElemenLatarBersama.lukisPerairanPantulan(
      canvas,
      w,
      h,
      0.67,
      const Color(0xFF397699),
      const Color(0xFF214D6B),
      pusatPantulanX: suryaX,
      warnaPantulan: const Color(0xFFFFCF7D),
    );

    // Papan dermaga kayu di bawah.
    _lukisDermagaBawah(canvas, w, h, s);

    // Bingkai kiri: gudang pelabuhan berjendela menyala + tiang lentera dermaga.
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.14 : 0.18) + px * 0.45, h * 0.84),
      (lanskap ? 1.0 : 0.76) * s,
      warnaDinding: const Color(0xFFC98B5E),
      warnaDindingGelap: const Color(0xFF9E6641),
      warnaAtap: const Color(0xFF3A526B),
      warnaAtapTerang: const Color(0xFF567491),
      warnaJendela: const Color(0xFFFFE57F),
      adaCerobong: true,
      jendelaMenyalaKuat: true,
    );
    _lukisTiangLenteraTebing(
      canvas,
      Offset(w * (lanskap ? 0.25 : 0.30), h * 0.84),
      s,
    );

    // Bingkai kanan: rumah pelabuhan berjendela menyala + tonggak & tiang lentera.
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.86 : 0.82) + px * 0.45, h * 0.84),
      (lanskap ? 0.92 : 0.70) * s,
      warnaDinding: const Color(0xFFD9B28A),
      warnaDindingGelap: const Color(0xFFB38B64),
      warnaAtap: const Color(0xFF9C4A3B),
      warnaAtapTerang: const Color(0xFFC26452),
      warnaJendela: const Color(0xFFFFE57F),
      jendelaMenyalaKuat: true,
    );
    _lukisTiangLenteraTebing(
      canvas,
      Offset(w * (lanskap ? 0.75 : 0.70), h * 0.84),
      s,
    );

    // Pantulan cahaya hangat di air di bawah dermaga.
    for (final rx in [0.16, 0.84]) {
      for (var i = 0; i < 3; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(w * rx, h * (0.76 + i * 0.025)),
              width: (22 + i * 10) * s,
              height: 3.5,
            ),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0x55FFD87A),
        );
      }
    }
  }

  static void _lukisAmbientT10PulauPelabuhan(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    ElemenLatarBersama.lukisAwanMelayang(
      canvas,
      w,
      h,
      fase,
      px,
      warnaAwan: const Color(0x88FFE2C4),
    );
    ElemenLatarBersama.lukisRiakPerairan(
      canvas,
      w,
      h,
      0.69,
      0.81,
      fase,
      const Color(0x55FFE0A6),
      jumlah: 8,
    );
    _lukisSiluetKapalLatar(
      canvas,
      Offset(w * 0.24 + math.sin(fase * 0.6) * 14, h * 0.68),
      0.92 * s,
    );
    _lukisSiluetKapalLatar(
      canvas,
      Offset(w * 0.78 - math.sin(fase * 0.6) * 12, h * 0.69),
      0.76 * s,
    );
  }

  /// **T11 Pulau Roti (Senja Keemasan Hangat):**
  /// Kincir angin tinggi + pondok pembuat roti berjendela hangat & pagar,
  /// bukit ladang gandum bertekstur, pohon cemara emas & semak bukit.
  static void _lukisStatisT11PulauRoti(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    ElemenLatarBersama.lukisMatahariSurya(
      canvas,
      Offset(w * 0.78 + px * 0.35, h * 0.14),
      46 * s,
      warnaInti: const Color(0xFFFFF8D6),
      warnaHalo: const Color(0x99FFBE6B),
      adaSinar: true,
    );

    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.66,
      0.11,
      const Color(0xFFE6B754),
      px * 0.28,
      warnaBawah: const Color(0xFFC99636),
      puncakKiri: 0.24,
      puncakKanan: 0.78,
    );
    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.74,
      0.10,
      const Color(0xFFD9A63F),
      px * 0.45,
      warnaBawah: const Color(0xFFB88329),
      puncakKiri: 0.34,
      puncakKanan: 0.68,
    );
    ElemenLatarBersama.lukisDaratanBawah(
      canvas,
      w,
      h,
      0.82,
      const Color(0xFFF3CA60),
      const Color(0xFFD59D36),
      garisTepi: const Color(0x88FFF0B3),
    );

    // Garis-garis ladang gandum bertekstur di kaki bawah.
    final gandum = Paint()
      ..color = const Color(0x55B37B20)
      ..strokeWidth = 2.0;
    for (var i = 0; i < 6; i++) {
      final y = h * (0.86 + i * 0.024);
      canvas.drawLine(Offset(w * 0.26, y), Offset(w * 0.74, y), gandum);
    }

    // Bingkai kiri: pohon cemara emas + menara kincir angin tinggi.
    ElemenLatarBersama.lukisPohonPinus(
      canvas,
      Offset(w * 0.045 + px * 0.35, h * 0.84),
      (lanskap ? 126 : 98) * s,
      (lanskap ? 50 : 40) * s,
      const Color(0xFF9C7A2B),
      const Color(0xFFD4AC46),
    );
    _lukisMenaraKincirStatis(
      canvas,
      Offset(w * (lanskap ? 0.14 : 0.17) + px * 0.45, h * 0.80),
      s,
    );

    // Bingkai kanan: pondok pembuat roti berjendela hangat + cemara emas.
    ElemenLatarBersama.lukisPohonPinus(
      canvas,
      Offset(w * 0.95 + px * 0.35, h * 0.84),
      (lanskap ? 120 : 94) * s,
      (lanskap ? 48 : 38) * s,
      const Color(0xFF9C7A2B),
      const Color(0xFFD4AC46),
    );
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.84 : 0.81) + px * 0.45, h * 0.82),
      (lanskap ? 0.96 : 0.74) * s,
      warnaDinding: const Color(0xFFFFF3DA),
      warnaDindingGelap: const Color(0xFFE5CEAA),
      warnaAtap: const Color(0xFFC95F38),
      warnaAtapTerang: const Color(0xFFE68154),
      warnaJendela: const Color(0xFFFFE57F),
      adaCerobong: true,
      jendelaMenyalaKuat: true,
    );

    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.08, h * 0.92),
      28 * s,
      const Color(0xFFB68B2E),
      const Color(0xFFE0B84C),
      warnaBunga: const [Color(0xFFFFF4C2)],
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.92, h * 0.92),
      28 * s,
      const Color(0xFFB68B2E),
      const Color(0xFFE0B84C),
      warnaBunga: const [Color(0xFFFFF4C2)],
    );
  }

  static void _lukisAmbientT11PulauRoti(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    ElemenLatarBersama.lukisAwanMelayang(
      canvas,
      w,
      h,
      fase,
      px,
      warnaAwan: const Color(0xA6FFF3D6),
    );
    _lukisBilahKincirBerputar(
      canvas,
      Offset(w * (lanskap ? 0.14 : 0.17) + px * 0.45, h * 0.80),
      fase,
      s,
    );
    _lukisAsapPondokRoti(
      canvas,
      Offset(w * (lanskap ? 0.84 : 0.81) + px * 0.45, h * 0.82),
      fase,
      (lanskap ? 0.96 : 0.74) * s,
    );
  }

  /// **T12 Pulau Mercusuar (Malam Aurora Berbintang)**
  static void _lukisStatisT12PulauMercusuar(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    ElemenLatarBersama.lukisAuroraStatis(canvas, w, h, px);
    ElemenLatarBersama.lukisGarisRasiStatis(canvas, w, h, px);
    final bulanX = w * (lanskap ? 0.18 : 0.22) + px * 0.3;
    final bulanY = h * 0.14;
    ElemenLatarBersama.lukisBulanSabit(canvas, Offset(bulanX, bulanY), 22 * s);

    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.66,
      0.09,
      const Color(0xFF17315A),
      px * 0.25,
      warnaBawah: const Color(0xFF102446),
      puncakKiri: 0.22,
      puncakKanan: 0.72,
    );
    ElemenLatarBersama.lukisPerairanPantulan(
      canvas,
      w,
      h,
      0.68,
      const Color(0xFF14315B),
      const Color(0xFF1F4B7A),
      pusatPantulanX: bulanX,
      warnaPantulan: const Color(0xFFD6EAFF),
    );

    final xMercusuar = w * (lanskap ? 0.87 : 0.84) + px * 0.4;
    for (var i = 0; i < 4; i++) {
      final y = h * (0.73 + i * 0.032);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(xMercusuar - 32 * s, y),
            width: (26 + i * 16) * s,
            height: 3.5,
          ),
          const Radius.circular(3),
        ),
        Paint()
          ..color = const Color(0xFFFFD87A).withValues(alpha: 0.28 - i * 0.05),
      );
    }

    ElemenLatarBersama.lukisTebingBatu(
      canvas,
      Rect.fromLTWH(
        -8,
        h * 0.72,
        w * (lanskap ? 0.25 : 0.34),
        h * 0.30,
      ),
      const Color(0xFF213C63),
      const Color(0xFF335887),
      const Color(0xFF12243F),
      dariKiri: true,
    );
    ElemenLatarBersama.lukisPohonPinus(
      canvas,
      Offset(w * 0.045 + px * 0.35, h * 0.77),
      (lanskap ? 120 : 94) * s,
      (lanskap ? 58 : 44) * s,
      const Color(0xFF102A42),
      const Color(0xFF234D6B),
    );
    ElemenLatarBersama.lukisPohonPinus(
      canvas,
      Offset(w * (lanskap ? 0.11 : 0.13) + px * 0.38, h * 0.79),
      (lanskap ? 94 : 74) * s,
      (lanskap ? 46 : 36) * s,
      const Color(0xFF14334F),
      const Color(0xFF2A5B7C),
    );
    ElemenLatarBersama.lukisPohonPinus(
      canvas,
      Offset(w * (lanskap ? 0.17 : 0.21) + px * 0.40, h * 0.82),
      (lanskap ? 72 : 58) * s,
      (lanskap ? 36 : 28) * s,
      const Color(0xFF183B5A),
      const Color(0xFF31668A),
    );
    _lukisTiangLenteraTebing(
      canvas,
      Offset(w * (lanskap ? 0.20 : 0.24) + px * 0.42, h * 0.78),
      s,
    );

    ElemenLatarBersama.lukisTebingBatu(
      canvas,
      Rect.fromLTWH(
        w * (lanskap ? 0.68 : 0.58),
        h * 0.70,
        w * (lanskap ? 0.34 : 0.44),
        h * 0.32,
      ),
      const Color(0xFF223E66),
      const Color(0xFF365C8E),
      const Color(0xFF132542),
      dariKiri: false,
    );

    final xRumahPenjaga = w * (lanskap ? 0.77 : 0.69) + px * 0.4;
    final yRumahPenjaga = h * (lanskap ? 0.76 : 0.78);
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(xRumahPenjaga, yRumahPenjaga),
      (lanskap ? 0.86 : 0.66) * s,
      warnaDinding: const Color(0xFFDDD8D4),
      warnaDindingGelap: const Color(0xFF9EA8BC),
      warnaAtap: const Color(0xFF2E496B),
      warnaAtapTerang: const Color(0xFF476991),
      warnaJendela: const Color(0xFFFFE57F),
      adaCerobong: true,
      jendelaMenyalaKuat: true,
    );

    ElemenLatarBersama.lukisMenaraMercusuar(
      canvas,
      Offset(xMercusuar, h * 0.70),
      (lanskap ? 1.50 : 1.24) * s,
      menyala: true,
      detailAgung: true,
    );

    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.06, h * 0.93),
      30 * s,
      const Color(0xFF163552),
      const Color(0xFF265378),
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.93, h * 0.93),
      32 * s,
      const Color(0xFF163552),
      const Color(0xFF28557A),
    );
  }

  static void _lukisTiangLenteraTebing(Canvas canvas, Offset dasar, double s) {
    final tiang = Paint()
      ..color = const Color(0xFF496280)
      ..strokeWidth = 3.2 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(dasar, dasar.translate(0, -34 * s), tiang);
    canvas.drawLine(
      dasar.translate(0, -34 * s),
      dasar.translate(10 * s, -34 * s),
      tiang,
    );
    final pusat = dasar.translate(10 * s, -28 * s);
    canvas.drawCircle(
      pusat,
      20 * s,
      Paint()
        ..shader = ui.Gradient.radial(pusat, 20 * s, const [
          Color(0x77FFE082),
          Color(0x00FFE082),
        ]),
    );
    canvas.drawCircle(pusat, 4.2 * s, Paint()..color = const Color(0xFFFFEE9C));
  }

  static void _lukisAmbientT12PulauMercusuar(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    ElemenLatarBersama.lukisBintangBerkedip(canvas, w, h, fase, px, jumlah: 28);

    ElemenLatarBersama.lukisRiakPerairan(
      canvas,
      w,
      h,
      0.70,
      0.86,
      fase,
      const Color(0x4AD4EEFF),
      jumlah: 7,
    );

    final skalaMercusuar = (lanskap ? 1.50 : 1.24) * s;
    final sumber = Offset(
      w * (lanskap ? 0.87 : 0.84) + px * 0.4,
      h * 0.70 - 68 * skalaMercusuar,
    );
    ElemenLatarBersama.lukisSorotMercusuar(
      canvas,
      sumber,
      (lanskap ? 360 : 250) * s,
      math.sin(fase * 1.1) * 0.24,
      intensitas: 1.15,
      ganda: true,
    );
  }

  // ---- Helper bersama Wilayah Lautan Bintang ----

  static void _lukisDermagaBawah(Canvas canvas, double w, double h, double s) {
    final y = h * 0.84;
    canvas.drawRect(
      Rect.fromLTWH(0, y, w, h - y),
      Paint()..color = const Color(0xFF8C5A37),
    );
    final garis = Paint()
      ..color = const Color(0xFF633C22)
      ..strokeWidth = 2.2;
    for (var dy = y + 16; dy < h; dy += 20) {
      canvas.drawLine(Offset(0, dy), Offset(w, dy), garis);
    }
    // Tonggak dermaga di tepi kiri & kanan.
    final tonggak = Paint()..color = const Color(0xFF5D371F);
    for (final rx in [0.06, 0.34, 0.66, 0.94]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * rx - 5 * s, y - 16 * s, 10 * s, 26 * s),
          Radius.circular(3 * s),
        ),
        tonggak,
      );
    }
  }

  static void _lukisSiluetKapalLatar(Canvas canvas, Offset p, double s) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(s);
    final b = Path()
      ..moveTo(-24, 0)
      ..lineTo(24, 0)
      ..lineTo(16, 12)
      ..lineTo(-16, 12)
      ..close();
    canvas.drawPath(b, Paint()..color = const Color(0xFF473742));
    final layar = Path()
      ..moveTo(0, -34)
      ..lineTo(20, -4)
      ..lineTo(0, -4)
      ..close();
    canvas.drawPath(layar, Paint()..color = const Color(0xDDFFF3DA));
    canvas.restore();
  }

  static void _lukisMenaraKincirStatis(Canvas canvas, Offset p, double s) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(s);
    final menara = Path()
      ..moveTo(-26, 36)
      ..lineTo(-13, -52)
      ..lineTo(13, -52)
      ..lineTo(26, 36)
      ..close();
    canvas.drawPath(menara, Paint()..color = const Color(0xFFFFF4DC));
    // Pintu & jendela kincir.
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(-7, 14, 14, 22),
        topLeft: const Radius.circular(7),
        topRight: const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFF7D4928),
    );
    canvas.drawCircle(
      const Offset(0, -14),
      5.5,
      Paint()..color = const Color(0xFFFFE57F),
    );
    final atap = Path()
      ..moveTo(-17, -50)
      ..lineTo(0, -72)
      ..lineTo(17, -50)
      ..close();
    canvas.drawPath(atap, Paint()..color = const Color(0xFFD95B3D));
    canvas.restore();
  }

  static void _lukisBilahKincirBerputar(
    Canvas canvas,
    Offset p,
    double fase,
    double s,
  ) {
    final poros = Offset(p.dx, p.dy - 42 * s);
    final bilah = Paint()
      ..color = const Color(0xFF8C5332)
      ..strokeWidth = 5.0 * s
      ..strokeCap = StrokeCap.round;
    final layar = Paint()..color = const Color(0xCCFFF8E6);
    for (var i = 0; i < 4; i++) {
      final a = fase * 0.5 + i * math.pi / 2;
      final ujung = poros.translate(math.cos(a) * 46 * s, math.sin(a) * 46 * s);
      canvas.drawLine(poros, ujung, bilah);
      final tegakX = -math.sin(a) * 9 * s;
      final tegakY = math.cos(a) * 9 * s;
      final tengah = poros.translate(math.cos(a) * 14 * s, math.sin(a) * 14 * s);
      final kain = Path()
        ..moveTo(tengah.dx, tengah.dy)
        ..lineTo(ujung.dx, ujung.dy)
        ..lineTo(ujung.dx + tegakX, ujung.dy + tegakY)
        ..lineTo(tengah.dx + tegakX, tengah.dy + tegakY)
        ..close();
      canvas.drawPath(kain, layar);
    }
    canvas.drawCircle(poros, 6 * s, Paint()..color = const Color(0xFFFFC95C));
  }

  static void _lukisAsapPondokRoti(
    Canvas canvas,
    Offset p,
    double fase,
    double s,
  ) {
    final asap = Paint()..color = const Color(0x78FFF6E5);
    for (var i = 0; i < 3; i++) {
      final t = ((fase / (2 * math.pi)) + i * 0.33) % 1.0;
      canvas.drawCircle(
        p.translate(
          22 * s + math.sin(fase + i) * 5 * s,
          -86 * s - t * 34 * s,
        ),
        (5.5 + t * 5.5) * s,
        asap,
      );
    }
  }
}
