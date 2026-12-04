import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Primitif ilustrasi vektor bergaya *cozy storybook* bersama untuk seluruh 12
/// latar `Pulau` (`T01`–`T12`).
///
/// Seluruh helper menghindari `MaskFilter.blur` (memakai gradasi radial/linear
/// halus & lapisan alpha) agar tetap 60 fps di Android API 26 RAM 2 GB dan
/// Flutter Web CanvasKit.
class ElemenLatarBersama {
  const ElemenLatarBersama._();

  /// Skala proporsional agar rumah, pohon, dan semak tetap rapi di Portrait
  /// (`390×844`) maupun Landscape (`1280×720`).
  static double skalaAdaptif(double w, double h) =>
      (math.min(w, h) / 420.0).clamp(0.76, 1.32);

  /// Menandakan layar sedang berorientasi lebar (desktop/tablet/landscape).
  static bool adalahLanskap(double w, double h) => w > h * 1.15;

  /// Matahari / halo fajar dengan sinar halus tanpa blur berat.
  static void lukisMatahariSurya(
    Canvas canvas,
    Offset pusat,
    double radius, {
    Color warnaInti = const Color(0xFFFFF8D6),
    Color warnaHalo = const Color(0x88FFE699),
    bool adaSinar = false,
  }) {
    if (adaSinar) {
      final sinarCat = Paint()
        ..shader = ui.Gradient.radial(pusat, radius * 2.5, [
          warnaHalo.withValues(alpha: 0.34),
          warnaHalo.withValues(alpha: 0.0),
        ]);
      for (var i = 0; i < 8; i++) {
        final a = -math.pi * 0.12 + i * (math.pi * 0.25);
        final p = Path()
          ..moveTo(pusat.dx, pusat.dy)
          ..lineTo(
            pusat.dx + math.cos(a - 0.08) * radius * 2.45,
            pusat.dy + math.sin(a - 0.08) * radius * 2.45,
          )
          ..lineTo(
            pusat.dx + math.cos(a + 0.08) * radius * 2.45,
            pusat.dy + math.sin(a + 0.08) * radius * 2.45,
          )
          ..close();
        canvas.drawPath(p, sinarCat);
      }
    }

    canvas.drawCircle(
      pusat,
      radius * 1.55,
      Paint()
        ..shader = ui.Gradient.radial(pusat, radius * 1.55, [
          warnaHalo,
          warnaHalo.withValues(alpha: 0.0),
        ]),
    );
    canvas.drawCircle(
      pusat,
      radius * 0.56,
      Paint()
        ..shader = ui.Gradient.radial(pusat, radius * 0.56, [
          warnaInti,
          warnaHalo.withValues(alpha: 0.72),
        ]),
    );
  }

  /// Bulan sabit malam dengan pendaran lembut perak-emas.
  static void lukisBulanSabit(Canvas canvas, Offset pusat, double radius) {
    canvas.drawCircle(
      pusat,
      radius * 2.4,
      Paint()
        ..shader = ui.Gradient.radial(
          pusat,
          radius * 2.4,
          const [
            Color(0x44FFF4C4),
            Color(0x16A5D8FF),
            Color(0x00A5D8FF),
          ],
          const [0.0, 0.55, 1.0],
        ),
    );
    final sabit = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: pusat, radius: radius)),
      Path()
        ..addOval(
          Rect.fromCircle(
            center: pusat.translate(radius * 0.42, -radius * 0.16),
            radius: radius * 0.88,
          ),
        ),
    );
    canvas.drawPath(sabit, Paint()..color = const Color(0xFFFFF7D6));
  }

  /// Garis rasi bintang tipis di langit malam (`Lautan Bintang` / `T12`).
  static void lukisGarisRasiStatis(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final titik = <Offset>[];
    for (var i = 0; i < 6; i++) {
      final sx = w * (((i * 0.173 + 0.06) % 0.88) + 0.06);
      final sy = h * (0.06 + (i % 5) * 0.068);
      titik.add(Offset(sx + px * 0.25, sy));
    }
    final garis = Paint()
      ..color = const Color(0x3CFFE6A8)
      ..strokeWidth = 1.15;
    for (var i = 0; i < titik.length - 1; i++) {
      canvas.drawLine(titik[i], titik[i + 1], garis);
    }
    final bintik = Paint()..color = const Color(0x88FFF6CF);
    for (final p in titik) {
      canvas.drawCircle(p, 2.2, bintik);
    }
  }

  /// Pita aurora halus berlapis (hijau toska + ungu muda) tanpa blur mahal.
  static void lukisAuroraStatis(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final pita = [
      (
        y0: h * 0.14,
        y1: h * 0.08,
        y2: h * 0.22,
        tebal: h * 0.10,
        warna: const Color(0x2A3FE3C4),
      ),
      (
        y0: h * 0.19,
        y1: h * 0.12,
        y2: h * 0.26,
        tebal: h * 0.08,
        warna: const Color(0x248E7BFF),
      ),
      (
        y0: h * 0.16,
        y1: h * 0.10,
        y2: h * 0.20,
        tebal: h * 0.045,
        warna: const Color(0x2E7BF7DE),
      ),
    ];

    for (final item in pita) {
      final p = Path()
        ..moveTo(-24, item.y0)
        ..cubicTo(
          w * 0.28 + px * 0.4,
          item.y1,
          w * 0.62 + px * 0.3,
          item.y2,
          w + 24,
          item.y0 - 12,
        )
        ..lineTo(w + 24, item.y0 + item.tebal)
        ..cubicTo(
          w * 0.62 + px * 0.3,
          item.y2 + item.tebal * 0.85,
          w * 0.28 + px * 0.4,
          item.y1 + item.tebal,
          -24,
          item.y0 + item.tebal * 0.75,
        )
        ..close();
      canvas.drawPath(
        p,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              item.warna.withValues(alpha: 0.0),
              item.warna,
              item.warna.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, 0, w, h * 0.4)),
      );
    }
  }

  /// Bukit/pulau cakrawala dengan gradasi lembut.
  static void lukisBukitLatar(
    Canvas canvas,
    double w,
    double h,
    double rasioY,
    double tinggiRasio,
    Color warnaAtas,
    double geserX, {
    Color? warnaBawah,
    double puncakKiri = 0.24,
    double puncakKanan = 0.78,
  }) {
    final y = h * rasioY;
    final t = h * tinggiRasio;
    final p = Path()
      ..moveTo(-40, h)
      ..lineTo(-40, y + 6)
      ..quadraticBezierTo(w * puncakKiri + geserX, y - t, w * 0.52 + geserX, y)
      ..quadraticBezierTo(
        w * puncakKanan + geserX,
        y - t * 0.88,
        w + 40,
        y + 8,
      )
      ..lineTo(w + 40, h)
      ..close();
    final cat = Paint();
    if (warnaBawah != null) {
      cat.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [warnaAtas, warnaBawah],
      ).createShader(Rect.fromLTWH(0, y - t, w, h - y + t));
    } else {
      cat.color = warnaAtas;
    }
    canvas.drawPath(p, cat);
  }

  /// Pita perairan (teluk/laut/laguna) dengan gradasi & kolom pantulan cahaya.
  static void lukisPerairanPantulan(
    Canvas canvas,
    double w,
    double h,
    double rasioY,
    Color warnaAtas,
    Color warnaBawah, {
    double? pusatPantulanX,
    Color? warnaPantulan,
  }) {
    final rect = Rect.fromLTWH(0, h * rasioY, w, h * (1 - rasioY));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [warnaAtas, warnaBawah],
        ).createShader(rect),
    );

    // Garis cakrawala tipis.
    canvas.drawLine(
      Offset(0, h * rasioY),
      Offset(w, h * rasioY),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.24)
        ..strokeWidth = 1.4,
    );

    if (pusatPantulanX != null && warnaPantulan != null) {
      final y0 = h * rasioY + 6;
      for (var i = 0; i < 6; i++) {
        final t = i / 5.0;
        final lebar = 28.0 + t * 76.0;
        final y = y0 + t * (h * 0.16);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(pusatPantulanX, y),
              width: lebar,
              height: 4.5 + t * 2.5,
            ),
            const Radius.circular(4),
          ),
          Paint()..color = warnaPantulan.withValues(alpha: 0.42 - t * 0.22),
        );
      }
    }
  }

  /// Daratan bawah melengkung dengan pinggiran cahaya tipis.
  static void lukisDaratanBawah(
    Canvas canvas,
    double w,
    double h,
    double rasioY,
    Color atas,
    Color bawah, {
    Color? garisTepi,
    bool lengkungPantai = false,
  }) {
    final y = h * rasioY;
    final p = Path()..moveTo(0, h);
    if (lengkungPantai) {
      p
        ..lineTo(0, y - 10)
        ..cubicTo(w * 0.28, y + 18, w * 0.68, y + 18, w, y - 14)
        ..lineTo(w, h)
        ..close();
    } else {
      p
        ..lineTo(0, y + 8)
        ..quadraticBezierTo(w * 0.30, y - 22, w * 0.62, y + 4)
        ..quadraticBezierTo(w * 0.85, y + 18, w, y - 6)
        ..lineTo(w, h)
        ..close();
    }
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [atas, bawah],
        ).createShader(Rect.fromLTWH(0, y - 24, w, h - y + 24)),
    );

    if (garisTepi != null) {
      final rim = Path();
      if (lengkungPantai) {
        rim
          ..moveTo(0, y - 10)
          ..cubicTo(w * 0.28, y + 18, w * 0.68, y + 18, w, y - 14);
      } else {
        rim
          ..moveTo(0, y + 8)
          ..quadraticBezierTo(w * 0.30, y - 22, w * 0.62, y + 4)
          ..quadraticBezierTo(w * 0.85, y + 18, w, y - 6);
      }
      canvas.drawPath(
        rim,
        Paint()
          ..color = garisTepi
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// Gubuk nelayan / pondok kayu *storybook* dengan jendela hangat & opsional
  /// panggung tiang kayu, cerobong, dan teras.
  static void lukisGubukKayu(
    Canvas canvas,
    Offset dasar,
    double skala, {
    Color warnaDinding = const Color(0xFFDFA76C),
    Color warnaDindingGelap = const Color(0xFFC2874C),
    Color warnaAtap = const Color(0xFFC95A3A),
    Color warnaAtapTerang = const Color(0xFFE07652),
    Color warnaJendela = const Color(0xFFFFE58F),
    bool berkaki = false,
    bool adaCerobong = false,
    bool jendelaMenyalaKuat = false,
  }) {
    canvas.save();
    canvas.translate(dasar.dx, dasar.dy);
    canvas.scale(skala);

    // Bayangan alas lembut.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 6), width: 102, height: 18),
      Paint()..color = const Color(0x281B2C38),
    );

    final offsetLantai = berkaki ? -16.0 : 0.0;

    if (berkaki) {
      final tiang = Paint()..color = const Color(0xFF7B4C2C);
      for (final x in const [-36.0, -14.0, 14.0, 36.0]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 3, offsetLantai, 6, 22),
            const Radius.circular(2),
          ),
          tiang,
        );
      }
      // Papan dek kayu.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-46, offsetLantai - 3, 92, 7),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF9E653A),
      );
    }

    if (adaCerobong) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(16, offsetLantai - 86, 13, 28),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFF6B5A5E),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(14, offsetLantai - 89, 17, 5),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFF8C7A7E),
      );
    }

    // Dinding utama + sisi bayangan.
    final badan = Rect.fromLTWH(-38, offsetLantai - 48, 76, 48);
    canvas.drawRRect(
      RRect.fromRectAndRadius(badan, const Radius.circular(4)),
      Paint()..color = warnaDinding,
    );
    canvas.drawRect(
      Rect.fromLTWH(14, offsetLantai - 48, 24, 48),
      Paint()..color = warnaDindingGelap.withValues(alpha: 0.42),
    );

    // Garis papan kayu horizontal halus.
    final garisKayu = Paint()
      ..color = warnaDindingGelap.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (var y = offsetLantai - 38; y < offsetLantai; y += 10) {
      canvas.drawLine(Offset(-36, y), Offset(36, y), garisKayu);
    }

    // Pintu kayu lengkung.
    final pintu = RRect.fromRectAndCorners(
      Rect.fromLTWH(-26, offsetLantai - 32, 20, 32),
      topLeft: const Radius.circular(10),
      topRight: const Radius.circular(10),
    );
    canvas.drawRRect(pintu, Paint()..color = const Color(0xFF7D4928));
    canvas.drawCircle(
      Offset(-10, offsetLantai - 15),
      2.1,
      Paint()..color = const Color(0xFFFFD875),
    );

    // Jendela hangat berbingkai + pendaran cahaya lembut.
    final pusatJendela = Offset(14, offsetLantai - 24);
    if (jendelaMenyalaKuat) {
      canvas.drawCircle(
        pusatJendela,
        28,
        Paint()
          ..shader = ui.Gradient.radial(pusatJendela, 28, [
            warnaJendela.withValues(alpha: 0.45),
            warnaJendela.withValues(alpha: 0.0),
          ]),
      );
    }
    final jendelaRect = Rect.fromCenter(
      center: pusatJendela,
      width: 22,
      height: 18,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(jendelaRect, const Radius.circular(4)),
      Paint()..color = warnaJendela,
    );
    final kusen = Paint()
      ..color = const Color(0xFF7B4A2A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(jendelaRect, const Radius.circular(4)),
      kusen,
    );
    canvas.drawLine(
      Offset(pusatJendela.dx, jendelaRect.top),
      Offset(pusatJendela.dx, jendelaRect.bottom),
      kusen,
    );
    canvas.drawLine(
      Offset(jendelaRect.left, pusatJendela.dy),
      Offset(jendelaRect.right, pusatJendela.dy),
      kusen,
    );

    // Atap miring berlapis.
    final atap = Path()
      ..moveTo(-48, offsetLantai - 45)
      ..lineTo(0, offsetLantai - 82)
      ..lineTo(48, offsetLantai - 45)
      ..lineTo(42, offsetLantai - 40)
      ..lineTo(0, offsetLantai - 72)
      ..lineTo(-42, offsetLantai - 40)
      ..close();
    final atapIsi = Path()
      ..moveTo(-47, offsetLantai - 44)
      ..lineTo(0, offsetLantai - 81)
      ..lineTo(47, offsetLantai - 44)
      ..close();
    canvas.drawPath(
      atapIsi,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [warnaAtapTerang, warnaAtap],
        ).createShader(Rect.fromLTWH(-48, offsetLantai - 82, 96, 40)),
    );
    canvas.drawPath(atap, Paint()..color = warnaAtap);

    // Lentera kecil menggantung di tepi atap.
    canvas.drawLine(
      Offset(-40, offsetLantai - 42),
      Offset(-40, offsetLantai - 33),
      Paint()
        ..color = const Color(0xFF5D3A22)
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      Offset(-40, offsetLantai - 30),
      10,
      Paint()
        ..shader = ui.Gradient.radial(Offset(-40, offsetLantai - 30), 10, const [
          Color(0x66FFE285),
          Color(0x00FFE285),
        ]),
    );
    canvas.drawCircle(
      Offset(-40, offsetLantai - 30),
      3.5,
      Paint()..color = const Color(0xFFFFE57F),
    );

    canvas.restore();
  }

  /// Gazebo taman kayu pastel berkanopi kubah (khas `T07 Pulau Kupu-kupu`).
  static void lukisGazeboTaman(Canvas canvas, Offset dasar, double skala) {
    canvas.save();
    canvas.translate(dasar.dx, dasar.dy);
    canvas.scale(skala);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 6), width: 112, height: 18),
      Paint()..color = const Color(0x265A3866),
    );

    // Lantai panggung & pagar kayu krem.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-48, -10, 96, 12),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFEBD8C8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-42, -28, 84, 18),
        const Radius.circular(4),
      ),
      Paint()
        ..color = const Color(0xFFFFF5EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // 4 tiang gazebo ramping.
    final tiang = Paint()..color = const Color(0xFFFFF7EE);
    for (final x in const [-38.0, -14.0, 14.0, 38.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 3, -64, 6, 56),
          const Radius.circular(3),
        ),
        tiang,
      );
    }

    // Lengkungan kisi atas.
    final lengkung = Paint()
      ..color = const Color(0xFFF3DFCE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    canvas.drawArc(const Rect.fromLTWH(-38, -64, 24, 16), math.pi, math.pi, false, lengkung);
    canvas.drawArc(const Rect.fromLTWH(-14, -64, 28, 18), math.pi, math.pi, false, lengkung);
    canvas.drawArc(const Rect.fromLTWH(14, -64, 24, 16), math.pi, math.pi, false, lengkung);

    // Atap kubah bergelombang lavender-mawar.
    final kubah = Path()
      ..moveTo(-52, -62)
      ..quadraticBezierTo(-34, -96, 0, -106)
      ..quadraticBezierTo(34, -96, 52, -62)
      ..close();
    canvas.drawPath(
      kubah,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE789C6), Color(0xFFB56EC9)],
        ).createShader(const Rect.fromLTWH(-52, -106, 104, 44)),
    );
    // Puncak finial emas.
    canvas.drawCircle(const Offset(0, -110), 4.5, Paint()..color = const Color(0xFFFFD872));

    // Renda tepi atap.
    final renda = Paint()..color = const Color(0xFFFFE5F3);
    for (var x = -44.0; x <= 44.0; x += 14.6) {
      canvas.drawCircle(Offset(x, -61), 5.5, renda);
    }

    // Sulur bunga rambat di tiang kiri & kanan.
    final bunga = Paint()..color = const Color(0xFFFF6FA5);
    final daun = Paint()..color = const Color(0xFF56B870);
    for (final p in const [
      Offset(-38, -54),
      Offset(-35, -42),
      Offset(38, -52),
      Offset(35, -39),
    ]) {
      canvas.drawCircle(p.translate(-3, 2), 4.2, daun);
      canvas.drawCircle(p, 3.6, bunga);
    }

    canvas.restore();
  }

  /// Rumah kebun bunga beratap melengkung (khas `T07 Pulau Kupu-kupu`).
  static void lukisRumahKebunLengkung(
    Canvas canvas,
    Offset dasar,
    double skala,
  ) {
    canvas.save();
    canvas.translate(dasar.dx, dasar.dy);
    canvas.scale(skala);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 6), width: 106, height: 18),
      Paint()..color = const Color(0x28543266),
    );

    // Cerobong mungil.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, -90, 12, 26),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFEAD7C9),
    );

    // Dinding krem hangat.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-38, -50, 76, 52),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFFFF5E8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, -50, 22, 52),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFF2DFD4),
    );

    // Pintu lengkung plum-kayu.
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(-25, -33, 21, 35),
        topLeft: const Radius.circular(11),
        topRight: const Radius.circular(11),
      ),
      Paint()..color = const Color(0xFF9C5579),
    );
    canvas.drawCircle(const Offset(-9, -15), 2.2, Paint()..color = const Color(0xFFFFDF7A));

    // Jendela bundar hangat + kotak bunga di bawahnya.
    canvas.drawCircle(const Offset(14, -27), 11, Paint()..color = const Color(0xFFFFEBA0));
    final kusen = Paint()
      ..color = const Color(0xFF9C5579)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(const Offset(14, -27), 11, kusen);
    canvas.drawLine(const Offset(14, -38), const Offset(14, -16), kusen);
    canvas.drawLine(const Offset(3, -27), const Offset(25, -27), kusen);

    // Kotak bunga jendela.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2, -14, 24, 7),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFB5694B),
    );
    for (final dx in const [6.0, 14.0, 22.0]) {
      canvas.drawCircle(Offset(dx, -15), 3.6, Paint()..color = const Color(0xFFFF6BA8));
    }

    // Atap melengkung *storybook* warna beri-plum.
    final atap = Path()
      ..moveTo(-50, -45)
      ..cubicTo(-34, -84, 34, -84, 50, -45)
      ..quadraticBezierTo(0, -54, -50, -45)
      ..close();
    canvas.drawPath(
      atap,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC869AE), Color(0xFF8C468E)],
        ).createShader(const Rect.fromLTWH(-50, -84, 100, 40)),
    );

    canvas.restore();
  }

  /// Menara `Mercusuar` serbaguna: versi jauh (`detailAgung: false`, mis. `T01`)
  /// dan versi megah (`detailAgung: true`, `T12 Pulau Mercusuar`).
  static void lukisMenaraMercusuar(
    Canvas canvas,
    Offset dasar,
    double skala, {
    required bool menyala,
    bool detailAgung = false,
  }) {
    canvas.save();
    canvas.translate(dasar.dx, dasar.dy);
    canvas.scale(skala);

    // Alas batu bundar untuk Mercusuar Agung.
    if (detailAgung) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-26, 10, 52, 16),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFF476385),
      );
    }

    final badan = Path()
      ..moveTo(-18, 18)
      ..lineTo(-11, -56)
      ..lineTo(11, -56)
      ..lineTo(18, 18)
      ..close();
    canvas.drawPath(
      badan,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFFFFAEE), Color(0xFFE7DFCF)],
        ).createShader(const Rect.fromLTWH(-18, -56, 36, 74)),
    );

    // Pita merah khas mercusuar.
    canvas.drawRect(
      const Rect.fromLTWH(-13.5, -38, 27, 13),
      Paint()..color = const Color(0xFFE05245),
    );
    if (detailAgung) {
      canvas.drawRect(
        const Rect.fromLTWH(-16.2, -10, 32.4, 12),
        Paint()..color = const Color(0xFFE05245),
      );
      // Pintu kecil & jendela tangga.
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          const Rect.fromLTWH(-5, 4, 10, 14),
          topLeft: const Radius.circular(5),
          topRight: const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFF4A3B36),
      );
      canvas.drawCircle(
        const Offset(0, -19),
        3.2,
        Paint()..color = const Color(0xFFFFE585),
      );
    }

    // Balkon pengamatan + pagar.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-16, -60, 32, 5),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFF334B69),
    );

    // Pendaran ruang lentera.
    if (menyala) {
      canvas.drawCircle(
        const Offset(0, -68),
        detailAgung ? 44 : 28,
        Paint()
          ..shader = ui.Gradient.radial(
            const Offset(0, -68),
            detailAgung ? 44 : 28,
            const [Color(0x88FFE68E), Color(0x28FFD266), Color(0x00FFD266)],
            const [0.0, 0.52, 1.0],
          ),
      );
    }

    // Ruang kaca lentera.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-10, -76, 20, 16),
        const Radius.circular(3),
      ),
      Paint()
        ..color = menyala ? const Color(0xFFFFEE96) : const Color(0xFF9BB4C2),
    );
    if (detailAgung) {
      final jeruji = Paint()
        ..color = const Color(0xFF354D69)
        ..strokeWidth = 1.4;
      canvas.drawLine(const Offset(-4, -76), const Offset(-4, -60), jeruji);
      canvas.drawLine(const Offset(4, -76), const Offset(4, -60), jeruji);
    }

    // Kubah atap kerucut merah + penangkal petir.
    final atap = Path()
      ..moveTo(-14, -76)
      ..quadraticBezierTo(0, -96, 14, -76)
      ..close();
    canvas.drawPath(atap, Paint()..color = const Color(0xFFD94A3D));
    canvas.drawLine(
      const Offset(0, -88),
      const Offset(0, -96),
      Paint()
        ..color = const Color(0xFFFFE58F)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  /// Pohon rimbun berbatang lengkung + cabang + tajuk berlapis & opsional bunga.
  static void lukisPohonRimbun(
    Canvas canvas,
    Offset dasar,
    double tinggi, {
    Color warnaBatang = const Color(0xFF7D4B32),
    Color warnaDaunUtama = const Color(0xFF4CA862),
    Color warnaDaunTerang = const Color(0xFF79CE7C),
    Color warnaDaunGelap = const Color(0xFF35804B),
    Color? warnaBunga,
    double miring = 0.0,
  }) {
    final pucuk = Offset(dasar.dx + miring * tinggi * 0.25, dasar.dy - tinggi);

    // Batang melengkung & cabang.
    final batang = Path()
      ..moveTo(dasar.dx - tinggi * 0.06, dasar.dy + 4)
      ..quadraticBezierTo(
        dasar.dx + miring * tinggi * 0.08,
        dasar.dy - tinggi * 0.45,
        pucuk.dx - tinggi * 0.025,
        pucuk.dy + tinggi * 0.14,
      )
      ..lineTo(pucuk.dx + tinggi * 0.03, pucuk.dy + tinggi * 0.14)
      ..quadraticBezierTo(
        dasar.dx + miring * tinggi * 0.1 + tinggi * 0.04,
        dasar.dy - tinggi * 0.45,
        dasar.dx + tinggi * 0.075,
        dasar.dy + 4,
      )
      ..close();
    canvas.drawPath(batang, Paint()..color = warnaBatang);

    final cabang = Paint()
      ..color = warnaBatang
      ..strokeWidth = (tinggi * 0.042).clamp(3.0, 8.0)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(
        dasar.dx + miring * tinggi * 0.12,
        dasar.dy - tinggi * 0.56,
      ),
      pucuk.translate(-tinggi * 0.22, tinggi * 0.14),
      cabang,
    );
    canvas.drawLine(
      Offset(
        dasar.dx + miring * tinggi * 0.16,
        dasar.dy - tinggi * 0.62,
      ),
      pucuk.translate(tinggi * 0.24, tinggi * 0.16),
      cabang,
    );

    final r = tinggi * 0.34;
    // Lapisan bayangan bawah tajuk.
    canvas.drawCircle(pucuk.translate(-r * 0.55, r * 0.22), r * 0.72, Paint()..color = warnaDaunGelap);
    canvas.drawCircle(pucuk.translate(r * 0.58, r * 0.24), r * 0.70, Paint()..color = warnaDaunGelap);
    // Tajuk utama.
    canvas.drawCircle(pucuk.translate(-r * 0.62, r * 0.02), r * 0.72, Paint()..color = warnaDaunUtama);
    canvas.drawCircle(pucuk.translate(r * 0.60, r * 0.05), r * 0.68, Paint()..color = warnaDaunUtama);
    canvas.drawCircle(pucuk.translate(0, -r * 0.18), r * 0.88, Paint()..color = warnaDaunUtama);
    // Sorotan matahari di atas tajuk.
    canvas.drawCircle(pucuk.translate(-r * 0.25, -r * 0.42), r * 0.54, Paint()..color = warnaDaunTerang);
    canvas.drawCircle(pucuk.translate(r * 0.34, -r * 0.25), r * 0.40, Paint()..color = warnaDaunTerang);

    if (warnaBunga != null) {
      final catBunga = Paint()..color = warnaBunga;
      final catPutik = Paint()..color = const Color(0xFFFFF5C2);
      for (final off in [
        Offset(-r * 0.55, -r * 0.05),
        Offset(-r * 0.10, -r * 0.48),
        Offset(r * 0.38, -r * 0.28),
        Offset(r * 0.52, r * 0.14),
        Offset(-r * 0.22, r * 0.18),
      ]) {
        canvas.drawCircle(pucuk + off, (r * 0.11).clamp(3.0, 6.0), catBunga);
        canvas.drawCircle(pucuk + off, (r * 0.045).clamp(1.5, 2.5), catPutik);
      }
    }
  }

  /// Pohon pinus berlapis 3 tingkat (khas malam `T12` atau hutan kabut `T04`).
  static void lukisPohonPinus(
    Canvas canvas,
    Offset dasar,
    double tinggi,
    double lebar,
    Color warnaUtama,
    Color warnaTerang,
  ) {
    canvas.drawRect(
      Rect.fromLTWH(dasar.dx - lebar * 0.1, dasar.dy - tinggi * 0.2, lebar * 0.2, tinggi * 0.22),
      Paint()..color = const Color(0xFF1A2838),
    );
    for (var i = 0; i < 3; i++) {
      final bawahY = dasar.dy - tinggi * (0.14 + i * 0.24);
      final puncakY = bawahY - tinggi * (0.38 - i * 0.04);
      final setengahW = lebar * (0.52 - i * 0.11);
      final t = Path()
        ..moveTo(dasar.dx - setengahW, bawahY)
        ..lineTo(dasar.dx, puncakY)
        ..lineTo(dasar.dx + setengahW, bawahY)
        ..close();
      canvas.drawPath(t, Paint()..color = warnaUtama);
      final sisiTerang = Path()
        ..moveTo(dasar.dx - setengahW * 0.85, bawahY)
        ..lineTo(dasar.dx, puncakY)
        ..lineTo(dasar.dx - setengahW * 0.08, bawahY)
        ..close();
      canvas.drawPath(sisiTerang, Paint()..color = warnaTerang.withValues(alpha: 0.45));
    }
  }

  /// Semak lembut berbunga untuk bingkai tepi bawah/kiri/kanan.
  static void lukisSemakBerbunga(
    Canvas canvas,
    Offset pusat,
    double radius,
    Color warnaUtama,
    Color warnaTerang, {
    List<Color> warnaBunga = const [],
  }) {
    canvas.drawCircle(pusat.translate(-radius * 0.72, radius * 0.18), radius * 0.68, Paint()..color = warnaUtama);
    canvas.drawCircle(pusat.translate(radius * 0.72, radius * 0.18), radius * 0.66, Paint()..color = warnaUtama);
    canvas.drawCircle(pusat, radius * 0.86, Paint()..color = warnaUtama);
    canvas.drawCircle(pusat.translate(-radius * 0.24, -radius * 0.24), radius * 0.48, Paint()..color = warnaTerang);
    canvas.drawCircle(pusat.translate(radius * 0.34, -radius * 0.12), radius * 0.36, Paint()..color = warnaTerang);

    if (warnaBunga.isNotEmpty) {
      for (var i = 0; i < warnaBunga.length; i++) {
        final dx = (-0.55 + i * 0.36) * radius;
        final dy = (i.isEven ? -0.18 : 0.12) * radius;
        canvas.drawCircle(pusat.translate(dx, dy), (radius * 0.15).clamp(3.0, 5.5), Paint()..color = warnaBunga[i]);
        canvas.drawCircle(pusat.translate(dx, dy), 1.6, Paint()..color = const Color(0xFFFFF8CC));
      }
    }
  }

  /// Rumpun rumput pantai / padang melengkung.
  static void lukisRumputPantai(
    Canvas canvas,
    Offset dasar,
    double tinggi,
    Color warna, {
    int jumlah = 5,
  }) {
    final cat = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < jumlah; i++) {
      final t = (i / (jumlah - 1)) * 2.0 - 1.0;
      final h = tinggi * (0.72 + (1 - t.abs()) * 0.34);
      final p = Path()
        ..moveTo(dasar.dx + t * 5, dasar.dy)
        ..quadraticBezierTo(
          dasar.dx + t * 10,
          dasar.dy - h * 0.55,
          dasar.dx + t * 18,
          dasar.dy - h,
        );
      canvas.drawPath(p, cat);
    }
  }

  /// Tebing batu bertingkat untuk bingkai pantai & malam `T12`.
  static void lukisTebingBatu(
    Canvas canvas,
    Rect rect,
    Color warnaUtama,
    Color warnaTerang,
    Color warnaGelap, {
    required bool dariKiri,
  }) {
    final p = Path();
    if (dariKiri) {
      p
        ..moveTo(rect.left - 8, rect.bottom + 8)
        ..lineTo(rect.left - 8, rect.top + rect.height * 0.12)
        ..lineTo(rect.left + rect.width * 0.45, rect.top)
        ..lineTo(rect.left + rect.width * 0.78, rect.top + rect.height * 0.24)
        ..lineTo(rect.right, rect.bottom + 8)
        ..close();
    } else {
      p
        ..moveTo(rect.right + 8, rect.bottom + 8)
        ..lineTo(rect.right + 8, rect.top + rect.height * 0.08)
        ..lineTo(rect.left + rect.width * 0.42, rect.top)
        ..lineTo(rect.left + rect.width * 0.16, rect.top + rect.height * 0.28)
        ..lineTo(rect.left, rect.bottom + 8)
        ..close();
    }
    canvas.drawPath(p, Paint()..color = warnaUtama);

    // Sisi faset terang.
    final sisiTerang = Path();
    if (dariKiri) {
      sisiTerang
        ..moveTo(rect.left + rect.width * 0.45, rect.top)
        ..lineTo(rect.left + rect.width * 0.78, rect.top + rect.height * 0.24)
        ..lineTo(rect.left + rect.width * 0.55, rect.bottom + 8)
        ..lineTo(rect.left + rect.width * 0.28, rect.bottom + 8)
        ..close();
    } else {
      sisiTerang
        ..moveTo(rect.left + rect.width * 0.42, rect.top)
        ..lineTo(rect.left + rect.width * 0.16, rect.top + rect.height * 0.28)
        ..lineTo(rect.left + rect.width * 0.36, rect.bottom + 8)
        ..lineTo(rect.left + rect.width * 0.54, rect.bottom + 8)
        ..close();
    }
    canvas.drawPath(sisiTerang, Paint()..color = warnaTerang.withValues(alpha: 0.45));

    // Garis rekahan batu gelap.
    canvas.drawLine(
      Offset(rect.left + rect.width * 0.35, rect.top + rect.height * 0.35),
      Offset(rect.left + rect.width * 0.65, rect.top + rect.height * 0.58),
      Paint()
        ..color = warnaGelap.withValues(alpha: 0.55)
        ..strokeWidth = 2.0,
    );
  }

  /// Kerikil pantai halus dengan bayangan tanah dan kilau cahaya.
  static void lukisKerikilDetail(
    Canvas canvas,
    Offset pusat,
    double radius,
    Color warna,
  ) {
    canvas.drawOval(
      Rect.fromCenter(
        center: pusat.translate(2, radius * 0.36),
        width: radius * 1.95,
        height: radius * 0.85,
      ),
      Paint()..color = const Color(0x285B4527),
    );
    canvas.drawOval(
      Rect.fromCenter(center: pusat, width: radius * 1.85, height: radius * 1.12),
      Paint()..color = warna,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: pusat.translate(-radius * 0.24, -radius * 0.20),
        width: radius * 0.86,
        height: radius * 0.42,
      ),
      Paint()..color = Color.lerp(warna, Colors.white, 0.38)!,
    );
  }

  /// Awan lembut melayang di lapisan ambient.
  static void lukisAwanMelayang(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double px, {
    Color warnaAwan = const Color(0xA6FFFFFF),
  }) {
    final catAwan = Paint()..color = warnaAwan;
    for (var i = 0; i < 3; i++) {
      final cx =
          ((w * (0.14 + i * 0.34) + fase * 6 * (0.6 + i * 0.2) + px) %
              (w + 180)) -
          90;
      final cy = h * (0.085 + (i % 2) * 0.062);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: 96, height: 22),
          const Radius.circular(14),
        ),
        catAwan,
      );
      canvas.drawCircle(Offset(cx - 16, cy - 8), 16, catAwan);
      canvas.drawCircle(Offset(cx + 12, cy - 11), 20, catAwan);
    }
  }

  /// Siluet camar melayang dengan kepakan sayap lembut.
  static void lukisCamarMelayang(
    Canvas canvas,
    Offset pusat,
    double skala,
    double kepak,
    Color warna,
  ) {
    final sayapY = -6.0 * skala * kepak;
    final p = Path()
      ..moveTo(pusat.dx - 15 * skala, pusat.dy + sayapY)
      ..quadraticBezierTo(
        pusat.dx - 7 * skala,
        pusat.dy - 8 * skala - sayapY * 0.4,
        pusat.dx,
        pusat.dy,
      )
      ..quadraticBezierTo(
        pusat.dx + 7 * skala,
        pusat.dy - 8 * skala - sayapY * 0.4,
        pusat.dx + 15 * skala,
        pusat.dy + sayapY,
      );
    canvas.drawPath(
      p,
      Paint()
        ..color = warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * skala
        ..strokeCap = StrokeCap.round,
    );
  }

  /// Bintang malam berkedip + kilau silang pada bintang paling terang.
  static void lukisBintangBerkedip(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double px, {
    int jumlah = 26,
  }) {
    final cat = Paint();
    for (var i = 0; i < jumlah; i++) {
      final sx = w * (((i * 0.173 + 0.05) % 0.92) + 0.04) + px * 0.3;
      final sy = h * (0.04 + (i % 7) * 0.068);
      final kedip = 0.38 + 0.62 * (0.5 + 0.5 * math.sin(fase * 1.8 + i * 1.1));
      cat.color = Color.fromRGBO(255, 245, 206, 0.92 * kedip);
      final r = 1.4 + (i % 3) * 0.85;
      canvas.drawCircle(Offset(sx, sy), r, cat);
      if (i % 5 == 0) {
        final garis = Paint()
          ..color = Color.fromRGBO(255, 248, 214, 0.58 * kedip)
          ..strokeWidth = 1.1;
        final l = 5.5 + kedip * 3.5;
        canvas.drawLine(Offset(sx - l, sy), Offset(sx + l, sy), garis);
        canvas.drawLine(Offset(sx, sy - l), Offset(sx, sy + l), garis);
      }
    }
  }

  /// Kupu-kupu 4 sayap berkepak halus.
  static void lukisKupuKupuDetail(
    Canvas canvas,
    Offset pusat,
    double skala,
    double kepak,
    Color warnaSayap,
    Color warnaAksen,
  ) {
    final s = skala;
    final k = kepak;
    final catSayap = Paint()..color = warnaSayap.withValues(alpha: 0.92);
    final catAksen = Paint()..color = warnaAksen.withValues(alpha: 0.82);

    // Sayap atas kiri & kanan.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(pusat.dx - 7 * s * k, pusat.dy - 3 * s),
        width: 13 * s * k,
        height: 9.5 * s,
      ),
      catSayap,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(pusat.dx + 7 * s * k, pusat.dy - 3 * s),
        width: 13 * s * k,
        height: 9.5 * s,
      ),
      catSayap,
    );
    // Sayap bawah lebih mungil.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(pusat.dx - 5.5 * s * k, pusat.dy + 3.5 * s),
        width: 9.5 * s * k,
        height: 7.5 * s,
      ),
      catAksen,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(pusat.dx + 5.5 * s * k, pusat.dy + 3.5 * s),
        width: 9.5 * s * k,
        height: 7.5 * s,
      ),
      catAksen,
    );
    // Tubuh mungil.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: pusat, width: 2.6 * s, height: 11 * s),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF4A334D),
    );
  }

  /// Kelopak bunga gugur pelan (khas `T07 Pulau Kupu-kupu`).
  static void lukisKelopakGugur(Canvas canvas, double w, double h, double fase) {
    const warna = [
      Color(0x99FF94C2),
      Color(0x99DFB4FF),
      Color(0x99FFD5E8),
    ];
    for (var i = 0; i < 8; i++) {
      final t = ((fase / (2 * math.pi)) + i * 0.13) % 1.0;
      final px = (w * (0.06 + i * 0.125) + math.sin(fase + i * 1.9) * 24) % w;
      final py = h * (0.12 + t * 0.78);
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(fase * 0.7 + i);
      canvas.drawOval(
        const Rect.fromLTWH(-4, -2.25, 8, 4.5),
        Paint()..color = warna[i % warna.length],
      );
      canvas.restore();
    }
  }

  /// Sorot emas mercusuar menyapu perlahan.
  static void lukisSorotMercusuar(
    Canvas canvas,
    Offset sumber,
    double panjang,
    double ayun, {
    double intensitas = 1.0,
    bool ganda = false,
  }) {
    canvas.save();
    canvas.translate(sumber.dx, sumber.dy);
    canvas.rotate(ayun);
    final sorotKiri = Path()
      ..moveTo(0, 0)
      ..lineTo(-panjang, -panjang * 0.26)
      ..lineTo(-panjang, panjang * 0.14)
      ..close();
    canvas.drawPath(
      sorotKiri,
      Paint()
        ..shader = ui.Gradient.radial(Offset.zero, panjang * 1.04, [
          Color.fromRGBO(255, 232, 152, (0.48 * intensitas).clamp(0, 1)),
          const Color(0x00FFE49E),
        ]),
    );
    if (ganda) {
      final sorotKanan = Path()
        ..moveTo(0, 0)
        ..lineTo(panjang * 0.55, -panjang * 0.14)
        ..lineTo(panjang * 0.55, panjang * 0.10)
        ..close();
      canvas.drawPath(
        sorotKanan,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, panjang * 0.58, [
            Color.fromRGBO(255, 232, 152, (0.34 * intensitas).clamp(0, 1)),
            const Color(0x00FFE49E),
          ]),
      );
    }
    canvas.restore();
  }

  /// Riak kilau air tipis di lapisan ambient.
  static void lukisRiakPerairan(
    Canvas canvas,
    double w,
    double h,
    double rasioYMin,
    double rasioYMax,
    double fase,
    Color warna, {
    int jumlah = 9,
  }) {
    final cat = Paint()
      ..color = warna
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < jumlah; i++) {
      final u = 0.08 + ((i * 0.19) % 0.84);
      final v = rasioYMin + ((i * 0.37) % 1.0) * (rasioYMax - rasioYMin);
      final geser = math.sin(fase + i * 1.2) * 8.0;
      final panjang = 16.0 + (i % 3) * 10.0;
      canvas.drawLine(
        Offset(w * u + geser, h * v),
        Offset(w * u + geser + panjang, h * v),
        cat,
      );
    }
  }

  /// Kunang-kunang cahaya emas `Pijar`.
  static void lukisPijar(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double intensitasPijar, {
    int jumlah = 7,
  }) {
    final skalaCahaya = 0.4 + 0.7 * intensitasPijar.clamp(0.0, 1.0);
    final catHalo = Paint();
    final catInti = Paint();
    for (var i = 0; i < jumlah; i++) {
      final t = fase + i * 0.92;
      final fx = w * (0.08 + (i * 0.84 / jumlah)) + math.sin(t * 0.9) * 16;
      final fy = h * (0.22 + (i % 4) * 0.15) + math.cos(t * 1.15) * 12;
      final glow =
          (0.45 + 0.55 * (0.5 + 0.5 * math.sin(t * 2.1))) * skalaCahaya;
      catHalo.color = Color.fromRGBO(247, 183, 91, (0.24 * glow).clamp(0, 1));
      catInti.color = Color.fromRGBO(255, 246, 206, (0.88 * glow).clamp(0, 1));
      canvas.drawCircle(Offset(fx, fy), 8.2 * glow, catHalo);
      canvas.drawCircle(Offset(fx, fy), 2.6, catInti);
    }
  }

  /// Ombak samudra umum (layar tanpa `topikId`).
  static void lukisOmbakSamudra(
    Canvas canvas,
    Size size,
    double fase,
    double parallaxX, {
    required bool gelap,
  }) {
    final h = size.height;
    lukisSatuOmbak(
      canvas,
      size,
      baseY: h * 0.78,
      amplitudo: 7,
      panjang: 200,
      geser: fase * 1.0 + parallaxX * 0.5,
      isi: gelap ? const Color(0x591B4965) : const Color(0x47238FA0),
      puncak: gelap ? const Color(0x55FFE09A) : const Color(0x70FFFDF5),
    );
    lukisSatuOmbak(
      canvas,
      size,
      baseY: h * 0.86,
      amplitudo: 9,
      panjang: 160,
      geser: -fase * 1.35 + 1.2 + parallaxX * 0.9,
      isi: gelap ? const Color(0x70153A52) : const Color(0x5E1C7A8A),
      puncak: gelap ? const Color(0x66FFD98A) : const Color(0x80FFFDF5),
    );
  }

  static void lukisSatuOmbak(
    Canvas canvas,
    Size size, {
    required double baseY,
    required double amplitudo,
    required double panjang,
    required double geser,
    required Color isi,
    required Color puncak,
  }) {
    final path = Path()..moveTo(0, size.height);
    final puncakPath = Path();
    const langkah = 14.0;
    for (double x = 0; x <= size.width + langkah; x += langkah) {
      final y =
          baseY + math.sin((x / panjang) * 2 * math.pi + geser) * amplitudo;
      if (x == 0) {
        path.lineTo(0, y);
        puncakPath.moveTo(0, y);
      } else {
        path.lineTo(x, y);
        puncakPath.lineTo(x, y);
      }
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = isi);
    canvas.drawPath(
      puncakPath,
      Paint()
        ..color = puncak
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }
}
