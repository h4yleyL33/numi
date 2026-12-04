import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/catatan_belajar.dart';

/// Palet warna laut & bioma 3 `Wilayah` pada peta kepulauan 2.5D.
class PaletSamudraPeta {
  static const telukPagiAtas = Color(0xFF5CCAD1);
  static const telukPagiBawah = Color(0xFF42B3BF);
  static const selatRamaiAtas = Color(0xFF399DB6);
  static const selatRamaiBawah = Color(0xFF2D82A4);
  static const lautanBintangAtas = Color(0xFF265686);
  static const lautanBintangBawah = Color(0xFF1A345D);
}

/// Melukis lapisan **statis** kanvas laut kepulauan 2.5D (gradasi 3 `Wilayah`,
/// pita kontur arus, gugusan karang, cincin perairan dangkal tiap `Pulau`, dan
/// 11 jalur pelayaran Bézier putus-putus).
///
/// Duduk di dalam `RepaintBoundary` tersendiri agar tidak pernah dilukis ulang
/// (0×/detik) saat ombak/awan/perahu beranimasi 60 fps.
class LatarLautStatisPetaPainter extends CustomPainter {
  LatarLautStatisPetaPainter({
    required this.titikPulau,
    required this.terbuka,
    required this.horizontal,
    required this.lebarPulau,
  });

  final List<Offset> titikPulau;
  final List<bool> terbuka;
  final bool horizontal;
  final double lebarPulau;

  static final List<(double u, double v, double r)> _karangStatis = () {
    final rng = Random(42);
    return List.generate(16, (i) {
      final u = 0.04 + rng.nextDouble() * 0.92;
      final v = (i.isEven ? 0.08 : 0.90) + (rng.nextDouble() - 0.5) * 0.07;
      return (u, v, 8.0 + (i % 3) * 3.5);
    }, growable: false);
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. Gradasi laut menyambung 3 Wilayah.
    final gradLaut = LinearGradient(
      begin: horizontal ? Alignment.centerLeft : Alignment.bottomCenter,
      end: horizontal ? Alignment.centerRight : Alignment.topCenter,
      colors: const [
        PaletSamudraPeta.telukPagiAtas,
        PaletSamudraPeta.telukPagiBawah,
        PaletSamudraPeta.selatRamaiAtas,
        PaletSamudraPeta.selatRamaiBawah,
        PaletSamudraPeta.lautanBintangAtas,
        PaletSamudraPeta.lautanBintangBawah,
      ],
      stops: const [0.0, 0.34, 0.50, 0.72, 0.85, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = gradLaut.createShader(rect));

    // 2. Pita kontur arus laut lembut.
    final pitaCat = Paint()..color = Colors.white.withValues(alpha: 0.055);
    for (var i = 0; i < 8; i++) {
      final t = (i + 0.5) / 8;
      final cx = horizontal
          ? size.width * t
          : size.width * (i.isEven ? 0.24 : 0.78);
      final cy = horizontal
          ? size.height * (i.isEven ? 0.26 : 0.74)
          : size.height * t;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: horizontal ? 290 : size.width * 0.78,
          height: horizontal ? size.height * 0.62 : 230,
        ),
        pitaCat,
      );
    }

    // 2b. Bioma statis khas 3 Wilayah (Teluk Pagi, Selat Ramai, Lautan Bintang).
    _gambarBiomaTelukPagiStatis(canvas, size);
    _gambarBiomaSelatRamaiStatis(canvas, size);
    _gambarBiomaLautanBintangStatis(canvas, size);

    // 3. Gugusan karang & pulau kecil dekoratif di pinggir jalur agar laut hidup.
    for (final k in _karangStatis) {
      final px = horizontal ? size.width * k.$1 : size.width * k.$2;
      final py = horizontal ? size.height * k.$2 : size.height * k.$1;
      _gambarBatuKecil(canvas, Offset(px, py), k.$3);
    }

    // 4. Cincin perairan dangkal proporsional mengelilingi setiap Pulau.
    final haloW = lebarPulau * 1.24;
    final haloH = lebarPulau * 0.74;
    final catHaloLuar = Paint()..color = const Color(0x20D6FFFF);
    final catHaloDalam = Paint()..color = const Color(0x36C6FCFF);
    for (var i = 0; i < titikPulau.length; i++) {
      final c = titikPulau[i].translate(0, lebarPulau * 0.06);
      canvas.drawOval(
        Rect.fromCenter(center: c, width: haloW, height: haloH),
        catHaloLuar,
      );
      canvas.drawOval(
        Rect.fromCenter(center: c, width: haloW * 0.84, height: haloH * 0.82),
        catHaloDalam,
      );
    }

    // 5. Jalur pelayaran putus-putus putih-emas (computeMetrics hanya 1× di lapisan statis!).
    final bayangan = Paint()
      ..color = const Color(0x28103647)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round;
    final garisAktif = Paint()
      ..color = const Color(0xFFFFF5D4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;
    final garisTerkunci = Paint()
      ..color = Colors.white.withValues(alpha: 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    final marginUjung = lebarPulau * 0.44;
    for (var i = 0; i < titikPulau.length - 1; i++) {
      final a = titikPulau[i];
      final b = titikPulau[i + 1];
      final kendali = LatarLautPetaPainter.titikKendaliJalur(
        a,
        b,
        i,
        horizontal: horizontal,
      );
      final jalur = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(kendali.dx, kendali.dy, b.dx, b.dy);

      final aktif = i + 1 < terbuka.length && terbuka[i + 1];
      final garis = aktif ? garisAktif : garisTerkunci;

      for (final m in jalur.computeMetrics()) {
        if (m.length <= marginUjung * 2 + 10) continue;
        for (var d = marginUjung; d < m.length - marginUjung; d += 19) {
          final seg = m.extractPath(d, min(d + 9.0, m.length - marginUjung));
          canvas.drawPath(seg.shift(const Offset(0, 2)), bayangan);
          canvas.drawPath(seg, garis);
        }
      }
    }
  }

  Offset _posisiBioma(Size size, double u, double v) => horizontal
      ? Offset(size.width * u, size.height * v)
      : Offset(size.width * v, size.height * (1.0 - u));

  /// Teluk Pagi (`u: 0.04..0.38`): gosong pasir emas & gugusan terumbu dangkal pirus.
  void _gambarBiomaTelukPagiStatis(Canvas canvas, Size size) {
    const gosong = [
      (0.08, 0.14, 38.0, -0.25),
      (0.22, 0.87, 44.0, 0.22),
      (0.35, 0.12, 34.0, -0.18),
    ];
    for (final g in gosong) {
      final p = _posisiBioma(size, g.$1, g.$2);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(g.$4);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: g.$3 * 2.4, height: g.$3 * 1.1),
        Paint()..color = const Color(0x408DF5F2),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: g.$3 * 1.55, height: g.$3 * 0.62),
        Paint()..color = const Color(0x88F7E09E),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-4, -2), width: g.$3 * 0.9, height: g.$3 * 0.30),
        Paint()..color = const Color(0x99FFF2C7),
      );
      canvas.restore();
    }

    const terumbu = [
      (0.14, 0.88, 22.0),
      (0.28, 0.13, 24.0),
      (0.37, 0.86, 20.0),
    ];
    for (final t in terumbu) {
      final p = _posisiBioma(size, t.$1, t.$2);
      final r = t.$3;
      canvas.drawCircle(p, r * 1.15, Paint()..color = const Color(0x366CF2E8));
      canvas.drawCircle(p.translate(-r * 0.45, r * 0.2), r * 0.68, Paint()..color = const Color(0x4A29B8B0));
      canvas.drawCircle(p.translate(r * 0.42, -r * 0.15), r * 0.58, Paint()..color = const Color(0x4A38CFC2));
      canvas.drawCircle(p.translate(-r * 0.2, -r * 0.1), 4.2, Paint()..color = const Color(0x99FF947D));
      canvas.drawCircle(p.translate(r * 0.28, r * 0.18), 3.6, Paint()..color = const Color(0x99FFD575));
    }
  }

  /// Selat Ramai (`u: 0.43..0.72`): pita arus selat & pelampung tanda alur laut.
  void _gambarBiomaSelatRamaiStatis(Canvas canvas, Size size) {
    final pitaArus = Paint()
      ..color = const Color(0x28CFF8FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;

    for (final v in const [0.16, 0.50, 0.84]) {
      final a = _posisiBioma(size, 0.43, v);
      final m = _posisiBioma(size, 0.57, (v + 0.07).clamp(0.08, 0.92));
      final b = _posisiBioma(size, 0.71, (v - 0.04).clamp(0.08, 0.92));
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(m.dx, m.dy, b.dx, b.dy);
      canvas.drawPath(path, pitaArus);
    }

    const pelampung = [
      (0.47, 0.12),
      (0.58, 0.88),
      (0.68, 0.14),
    ];
    for (final b in pelampung) {
      final p = _posisiBioma(size, b.$1, b.$2);
      canvas.drawOval(
        Rect.fromCenter(center: p.translate(0, 6), width: 22, height: 9),
        Paint()..color = const Color(0x44D6FAFF),
      );
      canvas.drawCircle(p.translate(0, 2), 6.5, Paint()..color = const Color(0xFFE65B4C));
      canvas.drawRect(
        Rect.fromCenter(center: p.translate(0, 1), width: 12, height: 3.4),
        Paint()..color = const Color(0xFFFFF8EC),
      );
      canvas.drawLine(
        p.translate(0, -4),
        p.translate(0, -11),
        Paint()
          ..color = const Color(0xFF425E75)
          ..strokeWidth = 1.8,
      );
      canvas.drawCircle(p.translate(0, -12), 2.4, Paint()..color = const Color(0xFFFFE57F));
    }
  }

  /// Lautan Bintang (`u: 0.75..0.98`): pantulan aurora/nebula air & garis rasi bintang.
  void _gambarBiomaLautanBintangStatis(Canvas canvas, Size size) {
    final pitaAurora = [
      (0.77, 0.14, 0.94, 0.34, const Color(0x2843E6C8)),
      (0.79, 0.66, 0.96, 0.86, const Color(0x26927AFF)),
      (0.83, 0.30, 0.95, 0.68, const Color(0x1E65D8F5)),
    ];
    for (final a in pitaAurora) {
      final p0 = _posisiBioma(size, a.$1, a.$2);
      final p1 = _posisiBioma(size, a.$3, a.$4);
      final pusat = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      final panjang = (p1 - p0).distance;
      final sudut = atan2(p1.dy - p0.dy, p1.dx - p0.dx);
      canvas.save();
      canvas.translate(pusat.dx, pusat.dy);
      canvas.rotate(sudut);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: panjang * 1.1, height: 34),
        Paint()..color = a.$5,
      );
      canvas.restore();
    }

    // Garis rasi bintang tipis terpantul di laut malam.
    const rasi = [
      (0.78, 0.12),
      (0.83, 0.22),
      (0.89, 0.16),
      (0.94, 0.27),
    ];
    final garisRasi = Paint()
      ..color = const Color(0x38FFE7A6)
      ..strokeWidth = 1.2;
    final titikRasi = Paint()..color = const Color(0x88FFF6CF);
    for (var i = 0; i < rasi.length; i++) {
      final p = _posisiBioma(size, rasi[i].$1, rasi[i].$2);
      if (i > 0) {
        final prev = _posisiBioma(size, rasi[i - 1].$1, rasi[i - 1].$2);
        canvas.drawLine(prev, p, garisRasi);
      }
      canvas.drawCircle(p, 2.2, titikRasi);
    }

    const rasiBawah = [
      (0.80, 0.85),
      (0.86, 0.78),
      (0.92, 0.88),
    ];
    for (var i = 0; i < rasiBawah.length; i++) {
      final p = _posisiBioma(size, rasiBawah[i].$1, rasiBawah[i].$2);
      if (i > 0) {
        final prev = _posisiBioma(size, rasiBawah[i - 1].$1, rasiBawah[i - 1].$2);
        canvas.drawLine(prev, p, garisRasi);
      }
      canvas.drawCircle(p, 2.0, titikRasi);
    }
  }

  void _gambarBatuKecil(Canvas canvas, Offset p, double r) {
    canvas.drawOval(
      Rect.fromCenter(
        center: p.translate(0, r * 0.35),
        width: r * 2.6,
        height: r * 1.15,
      ),
      Paint()..color = const Color(0x33D4FFFF),
    );
    final batu = Path()
      ..moveTo(p.dx - r * 0.85, p.dy + r * 0.25)
      ..lineTo(p.dx - r * 0.3, p.dy - r * 0.58)
      ..lineTo(p.dx + r * 0.45, p.dy - r * 0.38)
      ..lineTo(p.dx + r * 0.9, p.dy + r * 0.25)
      ..close();
    canvas.drawPath(batu, Paint()..color = const Color(0xFF436B7C));
    final sisiTerang = Path()
      ..moveTo(p.dx - r * 0.85, p.dy + r * 0.25)
      ..lineTo(p.dx - r * 0.3, p.dy - r * 0.58)
      ..lineTo(p.dx + r * 0.05, p.dy + r * 0.25)
      ..close();
    canvas.drawPath(sisiTerang, Paint()..color = const Color(0xFF5F8D9E));
  }

  @override
  bool shouldRepaint(covariant LatarLautStatisPetaPainter old) {
    if (old.horizontal != horizontal ||
        old.lebarPulau != lebarPulau ||
        old.titikPulau.length != titikPulau.length ||
        old.terbuka.length != terbuka.length) {
      return true;
    }
    for (var i = 0; i < titikPulau.length; i++) {
      if (old.titikPulau[i] != titikPulau[i]) return true;
    }
    for (var i = 0; i < terbuka.length; i++) {
      if (old.terbuka[i] != terbuka[i]) return true;
    }
    return false;
  }
}

/// Melukis lapisan **animasi ambient ringan** di atas laut peta `Samudra Angka`
/// (hanya riak pendek, kilau bintang `Lautan Bintang`, dan 9 awan melayang;
/// nol `computeMetrics()`, nol alokasi `Random` per frame).
class LatarLautAnimasiPetaPainter extends CustomPainter {
  LatarLautAnimasiPetaPainter({
    required this.horizontal,
    required this.faseOmbak,
  });

  final bool horizontal;
  final double faseOmbak;

  static final List<(double u, double v, double panjang)> _riakNorm = () {
    final rng = Random(42);
    return List.generate(
      64,
      (_) => (
        rng.nextDouble(),
        rng.nextDouble(),
        12.0 + rng.nextDouble() * 16.0,
      ),
      growable: false,
    );
  }();

  static final List<(double u, double v, double radius)> _bintangNorm = () {
    final rng = Random(99);
    return List.generate(
      34,
      (i) => (
        0.72 + rng.nextDouble() * 0.27,
        0.06 + rng.nextDouble() * 0.88,
        1.6 + (i % 3) * 0.9,
      ),
      growable: false,
    );
  }();

  static const List<(double u, double v, double skala)> _camarTelukPagi = [
    (0.09, 0.20, 0.90),
    (0.17, 0.78, 0.78),
    (0.27, 0.16, 0.85),
    (0.35, 0.82, 0.72),
  ];

  static const List<(double u, double v, double skala)> _perahuSelatRamai = [
    (0.46, 0.82, 0.92),
    (0.56, 0.15, 0.84),
    (0.66, 0.84, 0.88),
  ];

  static const List<(double u, double v)> _lenteraLautanBintang = [
    (0.78, 0.84),
    (0.82, 0.16),
    (0.87, 0.88),
    (0.91, 0.14),
    (0.95, 0.78),
  ];

  Offset _posisiBioma(Size size, double u, double v) => horizontal
      ? Offset(size.width * u, size.height * v)
      : Offset(size.width * v, size.height * (1.0 - u));

  @override
  void paint(Canvas canvas, Size size) {
    final sudut = faseOmbak * 2 * pi;

    // 1. Riak air halus.
    final riakCat = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final jumlahRiak = horizontal ? 56 : 64;
    for (var i = 0; i < jumlahRiak; i++) {
      final r = _riakNorm[i];
      final rx = r.$1 * size.width;
      final ry = r.$2 * size.height;
      final geser = sin(sudut + i * 0.7) * 4.0;
      canvas.drawLine(
        Offset(rx + geser, ry),
        Offset(rx + geser + r.$3, ry),
        riakCat,
      );
    }

    // 1b. Bioma ambient ringan khas 3 Wilayah:
    //     - Teluk Pagi: siluet camar lembut melayang.
    for (var i = 0; i < _camarTelukPagi.length; i++) {
      final c = _camarTelukPagi[i];
      final base = _posisiBioma(size, c.$1, c.$2);
      final p = base.translate(
        sin(sudut + i * 1.4) * 14.0,
        cos(sudut * 1.2 + i) * 6.0,
      );
      _gambarCamarPeta(canvas, p, c.$3, sin(sudut * 3.0 + i * 1.6));
    }

    //     - Selat Ramai: perahu nelayan kecil bergoyang + riak arus.
    for (var i = 0; i < _perahuSelatRamai.length; i++) {
      final b = _perahuSelatRamai[i];
      final base = _posisiBioma(size, b.$1, b.$2);
      final p = base.translate(
        sin(sudut + i * 1.9) * 8.0,
        cos(sudut * 1.4 + i) * 3.0,
      );
      _gambarPerahuNelayanKecil(canvas, p, b.$3, sin(sudut + i) * 0.08);
    }

    //     - Lautan Bintang: lentera apung hangat berpendar.
    for (var i = 0; i < _lenteraLautanBintang.length; i++) {
      final l = _lenteraLautanBintang[i];
      final base = _posisiBioma(size, l.$1, l.$2);
      final p = base.translate(
        sin(sudut * 0.8 + i * 1.5) * 4.5,
        cos(sudut * 1.3 + i * 1.1) * 3.0,
      );
      final denyut = 0.78 + 0.22 * sin(sudut * 1.6 + i * 1.4);
      _gambarLenteraApung(canvas, p, denyut);
    }

    // 2. Kilau bintang pada zona Lautan Bintang.
    final bintangCat = Paint();
    for (var i = 0; i < _bintangNorm.length; i++) {
      final b = _bintangNorm[i];
      final bx = horizontal ? size.width * b.$1 : size.width * b.$2;
      final by = horizontal ? size.height * b.$2 : size.height * (1.0 - b.$1);
      final kelip = 0.35 + 0.6 * (0.5 + 0.5 * sin(sudut + i * 1.3));
      bintangCat.color = const Color(0xFFFFF5CC).withValues(alpha: kelip);
      canvas.drawCircle(Offset(bx, by), b.$3, bintangCat);
    }

    // 3. Awan putih datar melayang lembut.
    final catBayangan = Paint()..color = const Color(0x1B0D3442);
    final catAwan = Paint()..color = Colors.white.withValues(alpha: 0.78);
    for (var i = 0; i < 9; i++) {
      final u = (i + 0.35) / 9;
      final v = i.isEven ? 0.12 : 0.86;
      final drift = sin(sudut + i * 1.1) * 9.0;
      final cx = horizontal
          ? size.width * u + drift
          : size.width * v + drift;
      final cy = horizontal ? size.height * v : size.height * u;
      _gambarAwan(
        canvas,
        Offset(cx, cy),
        0.78 + (i % 3) * 0.18,
        catBayangan,
        catAwan,
      );
    }
  }

  void _gambarCamarPeta(Canvas canvas, Offset p, double skala, double kepak) {
    final dy = -4.0 * skala * kepak;
    final path = Path()
      ..moveTo(p.dx - 11 * skala, p.dy + dy)
      ..quadraticBezierTo(p.dx - 5 * skala, p.dy - 5 * skala - dy * 0.3, p.dx, p.dy)
      ..quadraticBezierTo(p.dx + 5 * skala, p.dy - 5 * skala - dy * 0.3, p.dx + 11 * skala, p.dy + dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.76)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * skala
        ..strokeCap = StrokeCap.round,
    );
  }

  void _gambarPerahuNelayanKecil(
    Canvas canvas,
    Offset p,
    double skala,
    double miring,
  ) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(skala);
    canvas.rotate(miring);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 7), width: 30, height: 8),
      Paint()..color = const Color(0x36D4FFFF),
    );
    final lambung = Path()
      ..moveTo(-14, 1)
      ..lineTo(14, 1)
      ..lineTo(9, 7)
      ..lineTo(-9, 7)
      ..close();
    canvas.drawPath(lambung, Paint()..color = const Color(0xFF9C5E35));
    final layar = Path()
      ..moveTo(-1, -15)
      ..lineTo(10, 0)
      ..lineTo(-1, 0)
      ..close();
    canvas.drawPath(layar, Paint()..color = const Color(0xEEFFF5DF));
    canvas.restore();
  }

  void _gambarLenteraApung(Canvas canvas, Offset p, double denyut) {
    canvas.drawCircle(
      p,
      15 * denyut,
      Paint()
        ..shader = ui.Gradient.radial(p, 15 * denyut, const [
          Color(0x66FFE28A),
          Color(0x00FFE28A),
        ]),
    );
    canvas.drawOval(
      Rect.fromCenter(center: p.translate(0, 5), width: 12, height: 4.5),
      Paint()..color = const Color(0x40FFD67A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: p, width: 7.5, height: 8.5),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFFFEEA6),
    );
  }

  void _gambarAwan(
    Canvas canvas,
    Offset p,
    double skala,
    Paint bayangan,
    Paint awan,
  ) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(skala);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-26, 15, 52, 10),
        const Radius.circular(8),
      ),
      bayangan,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-26, -4, 52, 14),
        const Radius.circular(10),
      ),
      awan,
    );
    canvas.drawCircle(const Offset(-9, -5), 10, awan);
    canvas.drawCircle(const Offset(6, -7), 12.5, awan);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant LatarLautAnimasiPetaPainter old) =>
      old.faseOmbak != faseOmbak || old.horizontal != horizontal;
}

/// Fasad kompatibilitas yang memadukan [LatarLautStatisPetaPainter] dan
/// [LatarLautAnimasiPetaPainter] serta menyediakan helper [titikKendaliJalur].
class LatarLautPetaPainter extends CustomPainter {
  LatarLautPetaPainter({
    required this.titikPulau,
    required this.terbuka,
    required this.horizontal,
    required this.faseOmbak,
    required this.lebarPulau,
  });

  final List<Offset> titikPulau;
  final List<bool> terbuka;
  final bool horizontal;
  final double faseOmbak;
  final double lebarPulau;

  @override
  void paint(Canvas canvas, Size size) {
    LatarLautStatisPetaPainter(
      titikPulau: titikPulau,
      terbuka: terbuka,
      horizontal: horizontal,
      lebarPulau: lebarPulau,
    ).paint(canvas, size);
    LatarLautAnimasiPetaPainter(
      horizontal: horizontal,
      faseOmbak: faseOmbak,
    ).paint(canvas, size);
  }

  static Offset titikKendaliJalur(
    Offset a,
    Offset b,
    int indeks, {
    required bool horizontal,
  }) {
    final tengah = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    final belok = indeks.isEven ? 46.0 : -46.0;
    return horizontal
        ? tengah.translate(0, belok)
        : tengah.translate(belok, 0);
  }

  @override
  bool shouldRepaint(covariant LatarLautPetaPainter old) =>
      old.faseOmbak != faseOmbak ||
      old.horizontal != horizontal ||
      old.lebarPulau != lebarPulau ||
      old.titikPulau.length != titikPulau.length;
}

/// Widget `Pulau` isometrik 2.5D dengan **12 siluet daratan, gugusan pulau
/// satelit, palet bioma, dan landmark miniatur yang benar-benar unik**
/// sesuai nama asli tiap `Pulau` (`T01`–`T12`).
class PulauIsometrik25D extends StatelessWidget {
  const PulauIsometrik25D({
    super.key,
    required this.topikId,
    this.status = StatusTopik.belumDikuasai,
    this.lebar = 210,
    this.tinggi = 160,
    this.direkomendasikan = false,
    this.denyut = 0.0,
    this.kilauBaru = 0.0,
  });

  final String topikId;
  final StatusTopik status;
  final double lebar;
  final double tinggi;
  final bool direkomendasikan;
  final double denyut;
  final double kilauBaru;

  @override
  Widget build(BuildContext context) {
    final adaSorot = direkomendasikan || (kilauBaru > 0 && kilauBaru < 1);
    final daratanStatis = RepaintBoundary(
      child: CustomPaint(
        isComplex: true,
        painter: _PelukisPulauIsometrik(
          topikId: topikId.toUpperCase(),
          status: status,
        ),
      ),
    );
    return SizedBox(
      width: lebar,
      height: tinggi,
      child: adaSorot
          ? Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _PelukisSorotPulau(
                    direkomendasikan: direkomendasikan,
                    denyut: denyut,
                    kilauBaru: kilauBaru,
                  ),
                ),
                daratanStatis,
              ],
            )
          : daratanStatis,
    );
  }
}

/// Lapisan cincin sorot & kilau perayaan ringan (1–2 goresan oval saja) yang
/// dipisah dari daratan 2.5D statis agar pulau tidak pernah dilukis ulang saat berdenyut.
class _PelukisSorotPulau extends CustomPainter {
  const _PelukisSorotPulau({
    required this.direkomendasikan,
    required this.denyut,
    required this.kilauBaru,
  });

  final bool direkomendasikan;
  final double denyut;
  final double kilauBaru;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 220.0, size.height / 168.0);
    const pusat = Offset(110, 98);

    if (kilauBaru > 0 && kilauBaru < 1) {
      final p = Curves.easeOutCubic.transform(kilauBaru);
      canvas.drawOval(
        Rect.fromCenter(
          center: pusat,
          width: 196 + p * 70,
          height: 108 + p * 40,
        ),
        Paint()
          ..color = NumiWarna.cahaya.withValues(alpha: (1 - p) * 0.88)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * (1 - p * 0.5),
      );
    }

    if (direkomendasikan) {
      final s = 1.0 + denyut * 0.22;
      canvas.drawOval(
        Rect.fromCenter(
          center: pusat.translate(0, 6),
          width: 204 * s,
          height: 112 * s,
        ),
        Paint()
          ..color = const Color(0xFFFFE07D).withValues(alpha: 0.82 * (1 - denyut))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PelukisSorotPulau old) =>
      old.direkomendasikan != direkomendasikan ||
      old.denyut != denyut ||
      old.kilauBaru != kilauBaru;
}

class _TemaPulau {
  const _TemaPulau({
    required this.tebingKiri,
    required this.tebingKanan,
    required this.pantai,
    required this.dataran,
    required this.terasAtas,
  });

  final Color tebingKiri;
  final Color tebingKanan;
  final Color pantai;
  final Color dataran;
  final Color terasAtas;
}

class _PelukisPulauIsometrik extends CustomPainter {
  const _PelukisPulauIsometrik({
    required this.topikId,
    required this.status,
  });

  final String topikId;
  final StatusTopik status;

  bool get _terkunci =>
      status == StatusTopik.terkunci || status == StatusTopik.belumTersedia;

  bool get _terang => status == StatusTopik.mastered;

  _TemaPulau _temaUntuk(String id) => switch (id) {
    // T01 Pulau Kerikil: pantai sabit pasir hangat & bukit rumput muda
    'T01' => const _TemaPulau(
      tebingKiri: Color(0xFFB47044),
      tebingKanan: Color(0xFF8A4F2C),
      pantai: Color(0xFFF6DC92),
      dataran: Color(0xFF7BC954),
      terasAtas: Color(0xFF97DE6B),
    ),
    // T02 Pulau Kelapa: pulau kembar tropis hijau-emas
    'T02' => const _TemaPulau(
      tebingKiri: Color(0xFFA9653B),
      tebingKanan: Color(0xFF7E4626),
      pantai: Color(0xFFF5D88A),
      dataran: Color(0xFF66BF55),
      terasAtas: Color(0xFF88D76D),
    ),
    // T03 Pulau Pelangi: padang hijau ceria berundak & telaga pelangi
    'T03' => const _TemaPulau(
      tebingKiri: Color(0xFFA36647),
      tebingKanan: Color(0xFF7C4830),
      pantai: Color(0xFFF7E09B),
      dataran: Color(0xFF6FD066),
      terasAtas: Color(0xFF9AE87D),
    ),
    // T04 Pulau Kabut: ngarai batu teal-kelabu & hutan pinus sejuk
    'T04' => const _TemaPulau(
      tebingKiri: Color(0xFF6E8799),
      tebingKanan: Color(0xFF4E6677),
      pantai: Color(0xFFC5DCE2),
      dataran: Color(0xFF4B9E7B),
      terasAtas: Color(0xFF6BB997),
    ),
    // T05 Pulau Semangka: pulau semangka bulat segar hijau tua & muda
    'T05' => const _TemaPulau(
      tebingKiri: Color(0xFF4E8C46),
      tebingKanan: Color(0xFF356A32),
      pantai: Color(0xFFDDF4A5),
      dataran: Color(0xFF5DBE5B),
      terasAtas: Color(0xFF7CD971),
    ),
    // T06 Pulau Karang: atol karang toska & pasir koral emas-merah muda
    'T06' => const _TemaPulau(
      tebingKiri: Color(0xFFC2725C),
      tebingKanan: Color(0xFF944F3E),
      pantai: Color(0xFFF9D9A4),
      dataran: Color(0xFFF2BC7D),
      terasAtas: Color(0xFFFFD8A6),
    ),
    // T07 Pulau Kupu-kupu: taman bunga sakura-lavender berbentuk sayap
    'T07' => const _TemaPulau(
      tebingKiri: Color(0xFF9E6FA8),
      tebingKanan: Color(0xFF744C80),
      pantai: Color(0xFFFCE0F1),
      dataran: Color(0xFFEE9FD3),
      terasAtas: Color(0xFFFAC4E7),
    ),
    // T08 Pulau Pasar Apung: gugusan 3 pulau kanal kayu hangat
    'T08' => const _TemaPulau(
      tebingKiri: Color(0xFF9E6A44),
      tebingKanan: Color(0xFF754A2E),
      pantai: Color(0xFFEED39A),
      dataran: Color(0xFF6DBA68),
      terasAtas: Color(0xFF8BD47D),
    ),
    // T09 Pulau Kue: kue bolu lapis cokelat, krim vanila & stroberi!
    'T09' => const _TemaPulau(
      tebingKiri: Color(0xFFB57249),
      tebingKanan: Color(0xFF8C5130),
      pantai: Color(0xFFFFF4DC),
      dataran: Color(0xFFFFC1D1),
      terasAtas: Color(0xFFFFF7E8),
    ),
    // T10 Pulau Pelabuhan: semenanjung batu pelabuhan & dermaga biru
    'T10' => const _TemaPulau(
      tebingKiri: Color(0xFF7E8596),
      tebingKanan: Color(0xFF5A6275),
      pantai: Color(0xFFE6D5B6),
      dataran: Color(0xFF73B588),
      terasAtas: Color(0xFF93CC9F),
    ),
    // T11 Pulau Roti: perbukitan gandum emas & kincir angin
    'T11' => const _TemaPulau(
      tebingKiri: Color(0xFFB37A3D),
      tebingKanan: Color(0xFF8A5925),
      pantai: Color(0xFFF9DE8C),
      dataran: Color(0xFFEEC45A),
      terasAtas: Color(0xFFFADB7C),
    ),
    // T12 Pulau Mercusuar: pulau puncak bintang bertingkat megah
    _ => const _TemaPulau(
      tebingKiri: Color(0xFF5B6D9E),
      tebingKanan: Color(0xFF3E4E7B),
      pantai: Color(0xFFF6E29C),
      dataran: Color(0xFF6EC4AA),
      terasAtas: Color(0xFF9CE3C8),
    ),
  };

  Color _warna(Color c) {
    if (!_terkunci) return c;
    // Hanya diredupkan lembut (35%) agar siluet & bentuk khas pulau tetap terlihat!
    return Color.lerp(c, const Color(0xFF7D9DB0), 0.35)!;
  }

  /// Poligon utama unik per Pulau dalam ruang kanvas `220 x 168`.
  List<Offset> _poligonUtama(String id) => switch (id) {
    // T01: Bentuk teluk huruf-C lebar
    'T01' => const [
      Offset(22, 104),
      Offset(42, 68),
      Offset(98, 56),
      Offset(162, 62),
      Offset(192, 86),
      Offset(172, 114),
      Offset(128, 108),
      Offset(102, 126),
      Offset(48, 128),
    ],
    // T02: Daratan kiri besar (pulau kanan digambar sebagai satelit + jembatan!)
    'T02' => const [
      Offset(18, 104),
      Offset(36, 70),
      Offset(84, 62),
      Offset(124, 78),
      Offset(118, 114),
      Offset(74, 130),
      Offset(30, 122),
    ],
    // T03: Dataran memanjang melengkung lebar (ruang pelangi besar!)
    'T03' => const [
      Offset(16, 102),
      Offset(46, 66),
      Offset(112, 54),
      Offset(176, 64),
      Offset(204, 96),
      Offset(182, 128),
      Offset(114, 138),
      Offset(42, 128),
    ],
    // T04: Pulau tebing ngarai bersudut tegas memanjang diagonal
    'T04' => const [
      Offset(20, 92),
      Offset(54, 60),
      Offset(118, 54),
      Offset(180, 68),
      Offset(198, 98),
      Offset(156, 126),
      Offset(96, 134),
      Offset(34, 118),
    ],
    // T05: Pulau bulat-oval besar seperti semangka utuh
    'T05' => const [
      Offset(24, 100),
      Offset(44, 68),
      Offset(96, 56),
      Offset(148, 66),
      Offset(170, 96),
      Offset(150, 128),
      Offset(96, 138),
      Offset(42, 126),
    ],
    // T06: Atol karang lebar (dengan laguna toska di tengah!)
    'T06' => const [
      Offset(16, 98),
      Offset(46, 62),
      Offset(110, 52),
      Offset(174, 62),
      Offset(204, 96),
      Offset(178, 132),
      Offset(110, 140),
      Offset(40, 130),
    ],
    // T07: Pulau berbentuk sayap kupu-kupu (pinggang ramping di tengah!)
    'T07' => const [
      Offset(14, 92),
      Offset(42, 58),
      Offset(88, 66),
      Offset(110, 82),
      Offset(132, 66),
      Offset(178, 58),
      Offset(206, 92),
      Offset(176, 130),
      Offset(128, 122),
      Offset(110, 112),
      Offset(92, 122),
      Offset(44, 130),
    ],
    // T08: Pulau utama Pasar Apung (bagian utara, 2 pulau kanal di selatan!)
    'T08' => const [
      Offset(22, 86),
      Offset(54, 58),
      Offset(122, 54),
      Offset(186, 68),
      Offset(192, 96),
      Offset(132, 104),
      Offset(56, 102),
    ],
    // T09: Pulau Kue berbentuk kue bundar bertingkat lebar
    'T09' => const [
      Offset(26, 102),
      Offset(52, 68),
      Offset(110, 56),
      Offset(168, 68),
      Offset(194, 102),
      Offset(168, 132),
      Offset(110, 140),
      Offset(52, 132),
    ],
    // T10: Semenanjung Pelabuhan berbentuk L dengan teluk dermaga
    'T10' => const [
      Offset(18, 98),
      Offset(38, 64),
      Offset(102, 54),
      Offset(166, 62),
      Offset(196, 84),
      Offset(174, 104),
      Offset(122, 102),
      Offset(114, 132),
      Offset(48, 132),
    ],
    // T11: Pulau Roti perbukitan luas bergelombang
    'T11' => const [
      Offset(16, 104),
      Offset(44, 68),
      Offset(108, 56),
      Offset(174, 66),
      Offset(204, 98),
      Offset(182, 130),
      Offset(112, 138),
      Offset(40, 128),
    ],
    // T12: Pulau Mercusuar megah berundak luas
    _ => const [
      Offset(14, 100),
      Offset(44, 62),
      Offset(110, 48),
      Offset(176, 62),
      Offset(206, 100),
      Offset(178, 134),
      Offset(110, 144),
      Offset(42, 134),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 220.0, size.height / 168.0);

    final tema = _temaUntuk(topikId);

    // 1. Gambar daratan utama 2.5D + pulau satelit bila ada.
    final ptsUtama = _poligonUtama(topikId);
    _gambarBlokDaratan(canvas, ptsUtama, tema, tinggiTebing: 18);

    // Pulau-pulau satelit khas agar kepulauan terasa luas & bervariasi!
    switch (topikId) {
      case 'T01':
        // Pulau kerikil kecil satelit di kanan bawah
        _gambarBlokDaratan(
          canvas,
          const [
            Offset(152, 128),
            Offset(172, 118),
            Offset(198, 124),
            Offset(194, 140),
            Offset(164, 142),
          ],
          tema,
          tinggiTebing: 10,
          pakaiTeras: false,
        );
      case 'T02':
        // Pulau kanan Pulau Kelapa + jembatan kayu penghubung!
        _gambarBlokDaratan(
          canvas,
          const [
            Offset(132, 88),
            Offset(164, 72),
            Offset(202, 84),
            Offset(198, 116),
            Offset(158, 128),
            Offset(130, 112),
          ],
          tema,
          tinggiTebing: 16,
        );
        // Jembatan kayu menghubungkan kedua pulau
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(112, 92, 26, 11),
            const Radius.circular(3),
          ),
          Paint()..color = _warna(const Color(0xFF9E6238)),
        );
        for (var bx = 115.0; bx <= 134; bx += 6) {
          canvas.drawLine(
            Offset(bx, 93),
            Offset(bx, 102),
            Paint()
              ..color = _warna(const Color(0xFF6B3E20))
              ..strokeWidth = 1.4,
          );
        }
      case 'T05':
        // Pulau satelit berbentuk potongan semangka merah-hijau di kanan!
        _gambarBlokDaratan(
          canvas,
          const [
            Offset(170, 116),
            Offset(190, 104),
            Offset(210, 118),
            Offset(194, 136),
            Offset(174, 132),
          ],
          const _TemaPulau(
            tebingKiri: Color(0xFF478B43),
            tebingKanan: Color(0xFF326630),
            pantai: Color(0xFFDDF4A5),
            dataran: Color(0xFFEF5D66),
            terasAtas: Color(0xFFFF7A82),
          ),
          tinggiTebing: 10,
          pakaiTeras: false,
        );
      case 'T08':
        // 2 pulau selatan Pasar Apung dengan kanal air di tengah!
        _gambarBlokDaratan(
          canvas,
          const [
            Offset(22, 116),
            Offset(68, 112),
            Offset(96, 124),
            Offset(82, 144),
            Offset(32, 140),
          ],
          tema,
          tinggiTebing: 13,
          pakaiTeras: false,
        );
        _gambarBlokDaratan(
          canvas,
          const [
            Offset(118, 118),
            Offset(168, 112),
            Offset(200, 126),
            Offset(184, 144),
            Offset(128, 142),
          ],
          tema,
          tinggiTebing: 13,
          pakaiTeras: false,
        );
    }

    // 4. Landmark miniatur khas tiap Pulau (`T01`–`T12`).
    _gambarLandmark(canvas, topikId);

    // 5. Mercusuar menyala dengan sinar emas untuk Pulau mastered.
    if (_terang) {
      _gambarMercusuarMenyala(canvas, const Offset(154, 48));
    }

    // 6. Kabut Lupa transparan di tepian agar siluet & landmark tetap terlihat!
    if (_terkunci) {
      _gambarKabutLupaHalus(canvas);
    }

    canvas.restore();
  }

  void _gambarBlokDaratan(
    Canvas canvas,
    List<Offset> atasPts,
    _TemaPulau tema, {
    required double tinggiTebing,
    bool pakaiTeras = true,
  }) {
    final c = _pusatPoligon(atasPts);

    // Busa pantai
    final busaPts = _skalaPoligon(atasPts, c, 1.07).map((p) => p.translate(0, tinggiTebing * 0.72)).toList();
    canvas.drawPath(
      _pathDari(busaPts),
      Paint()..color = Colors.white.withValues(alpha: _terkunci ? 0.25 : 0.48),
    );

    // Tebing 3D kiri (terang) & kanan (bayangan)
    final bawahPts = [for (final p in atasPts) p.translate(0, tinggiTebing)];
    final tebing = Path()
      ..moveTo(atasPts.first.dx, atasPts.first.dy)
      ..lineTo(bawahPts.first.dx, bawahPts.first.dy);
    for (var i = 1; i < bawahPts.length; i++) {
      tebing.lineTo(bawahPts[i].dx, bawahPts[i].dy);
    }
    for (var i = atasPts.length - 1; i >= 0; i--) {
      tebing.lineTo(atasPts[i].dx, atasPts[i].dy);
    }
    tebing.close();
    canvas.drawPath(tebing, Paint()..color = _warna(tema.tebingKiri));

    // Sisi kanan tebing teduh (separuh kanan poligon)
    final mulaiKanan = atasPts.length ~/ 2;
    final tebingKanan = Path()
      ..moveTo(atasPts[mulaiKanan].dx, atasPts[mulaiKanan].dy);
    for (var i = mulaiKanan + 1; i < atasPts.length; i++) {
      tebingKanan.lineTo(atasPts[i].dx, atasPts[i].dy);
    }
    for (var i = atasPts.length - 1; i >= mulaiKanan; i--) {
      tebingKanan.lineTo(bawahPts[i].dx, bawahPts[i].dy);
    }
    tebingKanan.close();
    canvas.drawPath(tebingKanan, Paint()..color = _warna(tema.tebingKanan));

    // Lapisan pantai + dataran + teras atas
    canvas.drawPath(_pathDari(atasPts), Paint()..color = _warna(tema.pantai));
    final dataranPts = _skalaPoligon(atasPts, c, 0.85)
        .map((p) => p.translate(0, -2.5))
        .toList();
    canvas.drawPath(
      _pathDari(dataranPts),
      Paint()..color = _warna(tema.dataran),
    );

    if (pakaiTeras) {
      final terasPts = _skalaPoligon(atasPts, c, 0.58)
          .map((p) => p.translate(-4, -7))
          .toList();
      canvas.drawPath(
        _pathDari(terasPts),
        Paint()..color = _warna(tema.terasAtas),
      );
    }
  }

  Offset _pusatPoligon(List<Offset> pts) {
    var sx = 0.0;
    var sy = 0.0;
    for (final p in pts) {
      sx += p.dx;
      sy += p.dy;
    }
    return Offset(sx / pts.length, sy / pts.length);
  }

  List<Offset> _skalaPoligon(List<Offset> pts, Offset c, double s) => [
    for (final p in pts) Offset(c.dx + (p.dx - c.dx) * s, c.dy + (p.dy - c.dy) * s),
  ];

  Path _pathDari(List<Offset> pts) {
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      p.lineTo(pts[i].dx, pts[i].dy);
    }
    return p..close();
  }

  void _gambarLandmark(Canvas canvas, String id) {
    switch (id) {
      case 'T01':
        // Pulau Kerikil: batu kerikil warna-warni, 2 palem, mercusuar mini, dermaga
        _gambarKerikil(canvas, const Offset(62, 102), 14, const Color(0xFFE7B874));
        _gambarKerikil(canvas, const Offset(84, 110), 10, const Color(0xFFB3C4CE));
        _gambarKerikil(canvas, const Offset(136, 94), 12, const Color(0xFFE6987D));
        _gambarKerikil(canvas, const Offset(174, 130), 8, const Color(0xFFD5B682));
        _gambarPohonPalem(canvas, const Offset(72, 86), 1.15);
        _gambarPohonPalem(canvas, const Offset(146, 84), 0.95);
        _gambarMenaraMini(canvas, const Offset(108, 80), menyala: _terang);
        _gambarDermaga(canvas, const Offset(148, 114));
      case 'T02':
        // Pulau Kelapa: 4 pohon kelapa + gubuk tropis + buah kelapa
        _gambarPohonPalem(canvas, const Offset(48, 96), 1.2);
        _gambarPohonPalem(canvas, const Offset(86, 82), 1.1);
        _gambarPohonPalem(canvas, const Offset(164, 90), 1.15);
        _gambarPohonPalem(canvas, const Offset(184, 108), 0.85);
        _gambarPondok(canvas, const Offset(72, 106), const Color(0xFFD6883A));
        // Tumpukan kelapa kecil di pantai kanan
        final kelapa = Paint()..color = _warna(const Color(0xFF6B3E22));
        canvas.drawCircle(const Offset(152, 110), 4, kelapa);
        canvas.drawCircle(const Offset(160, 112), 4, kelapa);
        canvas.drawCircle(const Offset(156, 105), 4, kelapa);
      case 'T03':
        // Pulau Pelangi: telaga pirus + lengkungan pelangi 5 warna besar + bunga!
        canvas.drawOval(
          const Rect.fromLTWH(74, 88, 72, 34),
          Paint()..color = _warna(const Color(0xFF53D2EE)),
        );
        _gambarPelangi(canvas, const Offset(110, 96), 54);
        _gambarPohonBulat(canvas, const Offset(46, 98), const Color(0xFF47A854));
        _gambarPohonBulat(canvas, const Offset(174, 98), const Color(0xFF47A854));
        _gambarBungaKecil(canvas, const Offset(60, 114), const Color(0xFFFF6E87));
        _gambarBungaKecil(canvas, const Offset(158, 114), const Color(0xFFFFD147));
      case 'T04':
        // Pulau Kabut: tebing batu air terjun + hutan pinus sejuk + pita kabut
        _gambarTebingAirTerjun(canvas, const Offset(112, 82));
        _gambarPinus(canvas, const Offset(54, 92), 1.2);
        _gambarPinus(canvas, const Offset(72, 106), 1.0);
        _gambarPinus(canvas, const Offset(154, 90), 1.15);
        _gambarPinus(canvas, const Offset(170, 104), 0.95);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(46, 106, 54, 10),
            const Radius.circular(6),
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.45),
        );
      case 'T05':
        // Pulau Semangka: bukit hijau garis semangka + gazebo + semangka lucu!
        _gambarBukit(canvas, const Offset(74, 94), 28, const Color(0xFF3E9145));
        _gambarBukit(canvas, const Offset(120, 92), 30, const Color(0xFF4AA44E));
        // Buah semangka di kebun
        _gambarSemangka(canvas, const Offset(64, 112), 10);
        _gambarSemangka(canvas, const Offset(104, 118), 12);
        _gambarSemangka(canvas, const Offset(136, 108), 9);
        _gambarPondok(canvas, const Offset(96, 82), const Color(0xFFEF5B67));
      case 'T06':
        // Pulau Karang: laguna toska tengah + terumbu karang warna-warni + kerang
        canvas.drawOval(
          const Rect.fromLTWH(64, 78, 92, 42),
          Paint()..color = _warna(const Color(0xFF46D3E3)),
        );
        canvas.drawOval(
          const Rect.fromLTWH(78, 86, 64, 26),
          Paint()..color = _warna(const Color(0xFF7BEBF5)),
        );
        _gambarKarang(canvas, const Offset(48, 96), const Color(0xFFFF7A6B));
        _gambarKarang(canvas, const Offset(166, 94), const Color(0xFFAF75E8));
        _gambarKarang(canvas, const Offset(110, 68), const Color(0xFFFFB84D));
        _gambarKerang(canvas, const Offset(110, 124));
      case 'T07':
        // Pulau Kupu-kupu: taman bunga pink-ungu + paviliun + kupu-kupu besar!
        _gambarPohonBulat(canvas, const Offset(52, 86), const Color(0xFFFF7DB8));
        _gambarPohonBulat(canvas, const Offset(168, 86), const Color(0xFFFF7DB8));
        _gambarPohonBulat(canvas, const Offset(64, 112), const Color(0xFFB98CF5));
        _gambarPohonBulat(canvas, const Offset(156, 112), const Color(0xFFB98CF5));
        _gambarPondok(canvas, const Offset(110, 94), const Color(0xFF8C53B5));
        _gambarKupuKupu(canvas, const Offset(82, 62), const Color(0xFFFFCE47));
        _gambarKupuKupu(canvas, const Offset(142, 60), const Color(0xFF5FE0FF));
      case 'T08':
        // Pulau Pasar Apung: kanopi kios warna-warni + 2 sampan di kanal!
        _gambarKiosPasar(canvas, const Offset(72, 78), const Color(0xFFE95C4B));
        _gambarKiosPasar(canvas, const Offset(114, 74), const Color(0xFFFFBE3B));
        _gambarKiosPasar(canvas, const Offset(156, 80), const Color(0xFF3E9ED6));
        _gambarKiosPasar(canvas, const Offset(56, 126), const Color(0xFF53B86C));
        _gambarKiosPasar(canvas, const Offset(162, 126), const Color(0xFFEF7B45));
        // Sampan kecil di kanal air antara pulau atas & bawah
        _gambarSampan(canvas, const Offset(104, 112));
        _gambarSampan(canvas, const Offset(138, 108));
      case 'T09':
        // Pulau Kue: kue tingkat stroberi-krim + wafer + ceri merah di puncak!
        _gambarKueBertingkat(canvas, const Offset(110, 94));
        _gambarBungaKecil(canvas, const Offset(54, 110), const Color(0xFFFF6D91));
        _gambarBungaKecil(canvas, const Offset(166, 110), const Color(0xFFFFC947));
      case 'T10':
        // Pulau Pelabuhan: kastil pelabuhan + gudang + 2 dermaga panjang + jangkar
        _gambarKastilMini(canvas, const Offset(82, 82), const Color(0xFF3D6AA8));
        _gambarPondok(canvas, const Offset(138, 82), const Color(0xFFC95A42));
        _gambarDermaga(canvas, const Offset(146, 112));
        _gambarDermaga(canvas, const Offset(168, 102));
        _gambarBendera(canvas, const Offset(82, 46), const Color(0xFFFFCC4D));
      case 'T11':
        // Pulau Roti: kincir angin besar + toko roti cerobong + ladang gandum
        _gambarKincirAngin(canvas, const Offset(74, 86), skala: 1.35);
        _gambarPondok(canvas, const Offset(136, 92), const Color(0xFFC95F38));
        // Garis ladang gandum keemasan
        final gandum = Paint()
          ..color = _warna(const Color(0xFFD99E2B))
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 4; i++) {
          canvas.drawLine(
            Offset(48 + i * 10, 116),
            Offset(92 + i * 10, 122),
            gandum,
          );
        }
      default:
        // T12 Pulau Mercusuar: kastil observatorium + Menara Mercusuar Agung!
        _gambarKastilMini(canvas, const Offset(82, 86), const Color(0xFF33558C));
        _gambarMenaraMini(
          canvas,
          const Offset(138, 84),
          menyala: true,
          skala: 1.45,
        );
        _gambarPinus(canvas, const Offset(48, 102), 1.05);
        _gambarPinus(canvas, const Offset(172, 102), 1.05);
    }
  }

  void _gambarKerikil(Canvas canvas, Offset p, double r, Color warna) {
    canvas.drawOval(
      Rect.fromCenter(center: p, width: r * 1.6, height: r),
      Paint()..color = _warna(warna),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: p.translate(-r * 0.2, -r * 0.15),
        width: r * 0.8,
        height: r * 0.45,
      ),
      Paint()..color = _warna(Color.lerp(warna, Colors.white, 0.35)!),
    );
  }

  void _gambarPelangi(Canvas canvas, Offset pusat, double radius) {
    const warna = [
      Color(0xFFFF6B6B),
      Color(0xFFFFB443),
      Color(0xFFFFE65B),
      Color(0xFF5AD47A),
      Color(0xFF5AC2FF),
    ];
    for (var i = 0; i < warna.length; i++) {
      final r = radius - i * 4.2;
      canvas.drawArc(
        Rect.fromCircle(center: pusat, radius: r),
        pi,
        pi,
        false,
        Paint()
          ..color = _warna(warna[i])
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _gambarBungaKecil(Canvas canvas, Offset p, Color warna) {
    final cat = Paint()..color = _warna(warna);
    for (var i = 0; i < 4; i++) {
      final a = i * pi / 2;
      canvas.drawCircle(p.translate(cos(a) * 3.5, sin(a) * 3.5), 3, cat);
    }
    canvas.drawCircle(p, 2.5, Paint()..color = _warna(const Color(0xFFFFF5B8)));
  }

  void _gambarSemangka(Canvas canvas, Offset p, double r) {
    canvas.drawCircle(p, r, Paint()..color = _warna(const Color(0xFF2F823E)));
    canvas.drawArc(
      Rect.fromCircle(center: p, radius: r * 0.82),
      -0.4,
      1.6,
      false,
      Paint()
        ..color = _warna(const Color(0xFF7BE07B))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
  }

  void _gambarKarang(Canvas canvas, Offset p, Color warna) {
    final cat = Paint()
      ..color = _warna(warna)
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(p.translate(0, 6), p.translate(0, -10), cat);
    canvas.drawLine(p.translate(0, -1), p.translate(-8, -8), cat);
    canvas.drawLine(p.translate(0, -3), p.translate(8, -11), cat);
  }

  void _gambarKerang(Canvas canvas, Offset p) {
    final kerang = Path()
      ..moveTo(p.dx - 11, p.dy + 4)
      ..quadraticBezierTo(p.dx, p.dy - 14, p.dx + 11, p.dy + 4)
      ..close();
    canvas.drawPath(kerang, Paint()..color = _warna(const Color(0xFFFFF2DF)));
    canvas.drawCircle(p.translate(0, 1), 3, Paint()..color = _warna(const Color(0xFFFFC1D1)));
  }

  void _gambarKupuKupu(Canvas canvas, Offset p, Color warna) {
    final cat = Paint()..color = _warna(warna);
    canvas.drawOval(Rect.fromCenter(center: p.translate(-7, -3), width: 12, height: 9), cat);
    canvas.drawOval(Rect.fromCenter(center: p.translate(7, -3), width: 12, height: 9), cat);
    canvas.drawOval(Rect.fromCenter(center: p.translate(-5, 4), width: 9, height: 7), cat);
    canvas.drawOval(Rect.fromCenter(center: p.translate(5, 4), width: 9, height: 7), cat);
    canvas.drawLine(
      p.translate(0, -6),
      p.translate(0, 6),
      Paint()
        ..color = _warna(const Color(0xFF46325C))
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  void _gambarKiosPasar(Canvas canvas, Offset p, Color kanopi) {
    canvas.drawRect(
      Rect.fromLTWH(p.dx - 11, p.dy - 4, 22, 12),
      Paint()..color = _warna(const Color(0xFFFFF4DC)),
    );
    final atap = Path()
      ..moveTo(p.dx - 14, p.dy - 3)
      ..lineTo(p.dx - 10, p.dy - 12)
      ..lineTo(p.dx + 10, p.dy - 12)
      ..lineTo(p.dx + 14, p.dy - 3)
      ..close();
    canvas.drawPath(atap, Paint()..color = _warna(kanopi));
  }

  void _gambarSampan(Canvas canvas, Offset p) {
    final b = Path()
      ..moveTo(p.dx - 11, p.dy)
      ..quadraticBezierTo(p.dx, p.dy + 7, p.dx + 11, p.dy)
      ..lineTo(p.dx + 8, p.dy - 2)
      ..lineTo(p.dx - 8, p.dy - 2)
      ..close();
    canvas.drawPath(b, Paint()..color = _warna(const Color(0xFFA05E34)));
  }

  void _gambarKueBertingkat(Canvas canvas, Offset p) {
    // Lapisan bawah kue
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(p.dx - 34, p.dy - 8, 68, 26),
        const Radius.circular(10),
      ),
      Paint()..color = _warna(const Color(0xFFFFA9BE)),
    );
    // Krim leleh atas
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(p.dx - 36, p.dy - 12, 72, 11),
        const Radius.circular(8),
      ),
      Paint()..color = _warna(const Color(0xFFFFF8EC)),
    );
    // Lapisan atas kue
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(p.dx - 20, p.dy - 30, 40, 20),
        const Radius.circular(8),
      ),
      Paint()..color = _warna(const Color(0xFFFFD875)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(p.dx - 22, p.dy - 33, 44, 8),
        const Radius.circular(6),
      ),
      Paint()..color = _warna(const Color(0xFFFFFFFF)),
    );
    // Ceri merah di puncak!
    canvas.drawCircle(
      Offset(p.dx, p.dy - 38),
      7,
      Paint()..color = _warna(const Color(0xFFE84355)),
    );
    canvas.drawCircle(
      Offset(p.dx - 2, p.dy - 40),
      2.2,
      Paint()..color = _warna(Colors.white.withValues(alpha: 0.75)),
    );
  }

  void _gambarPohonPalem(Canvas canvas, Offset dasar, double s) {
    final batang = Path()
      ..moveTo(dasar.dx, dasar.dy)
      ..quadraticBezierTo(
        dasar.dx - 5 * s,
        dasar.dy - 13 * s,
        dasar.dx + 2 * s,
        dasar.dy - 24 * s,
      );
    canvas.drawPath(
      batang,
      Paint()
        ..color = _warna(const Color(0xFF8C5332))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5 * s
        ..strokeCap = StrokeCap.round,
    );
    final pucuk = Offset(dasar.dx + 2 * s, dasar.dy - 24 * s);
    final daun = Paint()..color = _warna(const Color(0xFF3E9C4A));
    for (final sudut in [-2.6, -1.9, -0.9, -0.2, 0.5]) {
      canvas.save();
      canvas.translate(pucuk.dx, pucuk.dy);
      canvas.rotate(sudut);
      canvas.drawOval(Rect.fromLTWH(0, -2.8 * s, 13 * s, 5.5 * s), daun);
      canvas.restore();
    }
  }

  void _gambarMenaraMini(
    Canvas canvas,
    Offset dasar, {
    required bool menyala,
    double skala = 1.0,
  }) {
    canvas.save();
    canvas.translate(dasar.dx, dasar.dy);
    canvas.scale(skala);
    final badan = Path()
      ..moveTo(-8, 6)
      ..lineTo(-5, -20)
      ..lineTo(5, -20)
      ..lineTo(8, 6)
      ..close();
    canvas.drawPath(badan, Paint()..color = _warna(const Color(0xFFFFF8EC)));
    canvas.drawRect(
      const Rect.fromLTWH(-6.2, -11, 12.4, 5.5),
      Paint()..color = _warna(const Color(0xFFE05A47)),
    );
    canvas.drawRect(
      const Rect.fromLTWH(-5, -26, 10, 6),
      Paint()
        ..color = menyala
            ? const Color(0xFFFFDE66)
            : _warna(const Color(0xFF88A4B3)),
    );
    final atap = Path()
      ..moveTo(-7, -26)
      ..lineTo(0, -34)
      ..lineTo(7, -26)
      ..close();
    canvas.drawPath(atap, Paint()..color = _warna(const Color(0xFFD94C3D)));
    canvas.restore();
  }

  void _gambarDermaga(Canvas canvas, Offset p) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(p.dx - 11, p.dy - 3.5, 22, 7),
        const Radius.circular(2.5),
      ),
      Paint()..color = _warna(const Color(0xFF9C6239)),
    );
  }

  void _gambarKincirAngin(Canvas canvas, Offset p, {double skala = 1.0}) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(skala);
    final menara = Path()
      ..moveTo(-9, 9)
      ..lineTo(-4.5, -20)
      ..lineTo(4.5, -20)
      ..lineTo(9, 9)
      ..close();
    canvas.drawPath(menara, Paint()..color = _warna(const Color(0xFFFFF4DC)));
    final atap = Path()
      ..moveTo(-6.5, -19)
      ..lineTo(0, -28)
      ..lineTo(6.5, -19)
      ..close();
    canvas.drawPath(atap, Paint()..color = _warna(const Color(0xFFD95B3D)));
    const poros = Offset(0, -15);
    final bilah = Paint()
      ..color = _warna(const Color(0xFF8C5332))
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    for (final a in [0.4, 1.97, 3.54, 5.11]) {
      canvas.drawLine(poros, poros.translate(cos(a) * 16, sin(a) * 16), bilah);
    }
    canvas.drawCircle(poros, 2.8, Paint()..color = _warna(const Color(0xFFFFC95C)));
    canvas.restore();
  }

  void _gambarPondok(Canvas canvas, Offset p, Color atapWarna) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(p.dx - 13, p.dy - 7, 26, 16),
        const Radius.circular(2.5),
      ),
      Paint()..color = _warna(const Color(0xFFFFF3DA)),
    );
    final atap = Path()
      ..moveTo(p.dx - 17, p.dy - 6)
      ..lineTo(p.dx, p.dy - 21)
      ..lineTo(p.dx + 17, p.dy - 6)
      ..close();
    canvas.drawPath(atap, Paint()..color = _warna(atapWarna));
    canvas.drawRect(
      Rect.fromLTWH(p.dx - 3.5, p.dy, 7, 9),
      Paint()..color = _warna(const Color(0xFF7D4B2D)),
    );
  }

  void _gambarPohonBulat(Canvas canvas, Offset p, Color warna) {
    canvas.drawRect(
      Rect.fromLTWH(p.dx - 2.2, p.dy - 6, 4.4, 10),
      Paint()..color = _warna(const Color(0xFF834F30)),
    );
    canvas.drawCircle(
      Offset(p.dx, p.dy - 11),
      10,
      Paint()..color = _warna(warna),
    );
    canvas.drawCircle(
      Offset(p.dx - 2.5, p.dy - 13.5),
      5.2,
      Paint()..color = _warna(Color.lerp(warna, Colors.white, 0.25)!),
    );
  }

  void _gambarPinus(Canvas canvas, Offset p, double s) {
    canvas.drawRect(
      Rect.fromLTWH(p.dx - 2.2 * s, p.dy - 3 * s, 4.4 * s, 8 * s),
      Paint()..color = _warna(const Color(0xFF6F4229)),
    );
    final cat = Paint()..color = _warna(const Color(0xFF2E7D4B));
    for (var i = 0; i < 2; i++) {
      final y = p.dy - (4 + i * 8) * s;
      final w = (10.5 - i * 2.4) * s;
      final t = Path()
        ..moveTo(p.dx - w, y)
        ..lineTo(p.dx, y - 13 * s)
        ..lineTo(p.dx + w, y)
        ..close();
      canvas.drawPath(t, cat);
    }
  }

  void _gambarBukit(Canvas canvas, Offset p, double r, Color warna) {
    final bukit = Path()
      ..moveTo(p.dx - r, p.dy + 5)
      ..quadraticBezierTo(p.dx, p.dy - r * 1.05, p.dx + r, p.dy + 5)
      ..close();
    canvas.drawPath(bukit, Paint()..color = _warna(warna));
  }

  void _gambarBendera(Canvas canvas, Offset p, Color warna) {
    canvas.drawLine(
      Offset(p.dx, p.dy + 13),
      Offset(p.dx, p.dy - 9),
      Paint()
        ..color = _warna(const Color(0xFF6B4226))
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    final kain = Path()
      ..moveTo(p.dx, p.dy - 9)
      ..lineTo(p.dx + 14, p.dy - 4.5)
      ..lineTo(p.dx, p.dy)
      ..close();
    canvas.drawPath(kain, Paint()..color = _warna(warna));
  }

  void _gambarTebingAirTerjun(Canvas canvas, Offset p) {
    final batu = Path()
      ..moveTo(p.dx - 26, p.dy + 10)
      ..lineTo(p.dx - 16, p.dy - 24)
      ..lineTo(p.dx + 16, p.dy - 24)
      ..lineTo(p.dx + 26, p.dy + 10)
      ..close();
    canvas.drawPath(batu, Paint()..color = _warna(const Color(0xFF8A9AA6)));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(p.dx - 6, p.dy - 24, 12, 34),
        const Radius.circular(5),
      ),
      Paint()..color = _warna(const Color(0xFF6FE8FF)),
    );
    canvas.drawOval(
      Rect.fromLTWH(p.dx - 18, p.dy + 6, 36, 14),
      Paint()..color = _warna(const Color(0xFF47C5E3)),
    );
  }

  void _gambarKastilMini(Canvas canvas, Offset p, Color atapWarna) {
    canvas.drawRect(
      Rect.fromLTWH(p.dx - 17, p.dy - 7, 34, 20),
      Paint()..color = _warna(const Color(0xFFE7ECF2)),
    );
    for (final dx in [-13.0, 0.0, 13.0]) {
      final h = dx == 0 ? 27.0 : 18.0;
      canvas.drawRect(
        Rect.fromLTWH(p.dx + dx - 5.5, p.dy - h, 11, h + 12),
        Paint()
          ..color = _warna(
            dx == 0 ? const Color(0xFFF6F8FB) : const Color(0xFFD5DFEA),
          ),
      );
      final atap = Path()
        ..moveTo(p.dx + dx - 7.5, p.dy - h)
        ..lineTo(p.dx + dx, p.dy - h - 11)
        ..lineTo(p.dx + dx + 7.5, p.dy - h)
        ..close();
      canvas.drawPath(atap, Paint()..color = _warna(atapWarna));
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(p.dx - 4.5, p.dy + 2, 9, 11),
        const Radius.circular(4),
      ),
      Paint()..color = _warna(const Color(0xFFFFD166)),
    );
  }

  void _gambarMercusuarMenyala(Canvas canvas, Offset puncak) {
    final sinar = Path()
      ..moveTo(puncak.dx, puncak.dy)
      ..lineTo(puncak.dx + 44, puncak.dy - 18)
      ..lineTo(puncak.dx + 38, puncak.dy + 12)
      ..close();
    canvas.drawPath(
      sinar,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFFFE680).withValues(alpha: 0.78),
            const Color(0xFFFFE680).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(puncak.dx, puncak.dy - 20, 48, 34)),
    );
    canvas.drawCircle(
      puncak,
      18,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE27A).withValues(alpha: 0.92),
            const Color(0xFFFFE27A).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: puncak, radius: 18)),
    );
    canvas.drawCircle(puncak, 6.5, Paint()..color = const Color(0xFFFFF8D0));
    canvas.drawCircle(
      puncak,
      6.5,
      Paint()
        ..color = const Color(0xFFE09A2B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  /// Kabut Lupa lembut & transparan di pinggir bawah/samping pulau sehingga
  /// anak tetap bisa melihat bentuk pulau & landmark yang menanti dibuka!
  void _gambarKabutLupaHalus(Canvas canvas) {
    final kabut = Paint()..color = const Color(0x66EAF4FA);
    canvas.drawOval(const Rect.fromLTWH(16, 108, 72, 24), kabut);
    canvas.drawOval(const Rect.fromLTWH(128, 106, 76, 24), kabut);
    canvas.drawOval(const Rect.fromLTWH(56, 118, 108, 22), kabut);
  }

  @override
  bool shouldRepaint(covariant _PelukisPulauIsometrik old) =>
      old.topikId != topikId || old.status != status;
}

/// Perahu layar 2.5D ringan yang berlabuh & berlayar antar `Pulau`.
class PerahuLayar25D extends StatelessWidget {
  const PerahuLayar25D({super.key});

  @override
  Widget build(BuildContext context) => const RepaintBoundary(
    child: SizedBox(
      width: 60,
      height: 48,
      child: CustomPaint(painter: _PelukisPerahu()),
    ),
  );
}

class _PelukisPerahu extends CustomPainter {
  const _PelukisPerahu();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.88), width: 44, height: 10),
      Paint()..color = const Color(0x44103B47),
    );
    final lambung = Path()
      ..moveTo(w * 0.14, h * 0.66)
      ..lineTo(w * 0.86, h * 0.66)
      ..quadraticBezierTo(w * 0.78, h * 0.88, w * 0.50, h * 0.88)
      ..quadraticBezierTo(w * 0.22, h * 0.88, w * 0.14, h * 0.66)
      ..close();
    canvas.drawPath(lambung, Paint()..color = const Color(0xFFA86538));
    canvas.drawPath(
      lambung,
      Paint()
        ..color = const Color(0xFF4C2A1A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawLine(
      Offset(w * 0.48, h * 0.66),
      Offset(w * 0.48, h * 0.12),
      Paint()
        ..color = const Color(0xFF5D3721)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    final layar = Path()
      ..moveTo(w * 0.50, h * 0.14)
      ..quadraticBezierTo(w * 0.86, h * 0.36, w * 0.79, h * 0.60)
      ..lineTo(w * 0.50, h * 0.60)
      ..close();
    canvas.drawPath(layar, Paint()..color = const Color(0xFFFFFAF0));
    canvas.drawPath(
      layar,
      Paint()
        ..color = const Color(0xFFD68D2E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final bendera = Path()
      ..moveTo(w * 0.48, h * 0.12)
      ..lineTo(w * 0.28, h * 0.19)
      ..lineTo(w * 0.48, h * 0.25)
      ..close();
    canvas.drawPath(bendera, Paint()..color = NumiWarna.cahaya);
  }

  @override
  bool shouldRepaint(covariant _PelukisPerahu old) => false;
}
