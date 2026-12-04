import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'elemen_latar_bersama.dart';

/// Latar statis & ambient untuk Wilayah **Selat Ramai** (`T06`–`T09`).
///
/// Seluruh 4 `Pulau` (`T06` Karang, `T07` Kupu-kupu, `T08` Pasar Apung,
/// `T09` Kue) memakai 4 lapis kedalaman statis ter-cache + lapisan ambient
/// tipis tanpa blur berat.
class LatarSelatRamai {
  const LatarSelatRamai._();

  static void lukisStatis(
    Canvas canvas,
    double w,
    double h,
    String id,
    double px,
  ) {
    switch (id) {
      case 'T06':
        _lukisStatisT06PulauKarang(canvas, w, h, px);
      case 'T07':
        _lukisStatisT07PulauKupuKupu(canvas, w, h, px);
      case 'T08':
        _lukisStatisT08PulauPasarApung(canvas, w, h, px);
      case 'T09':
        _lukisStatisT09PulauKue(canvas, w, h, px);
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
      case 'T06':
        _lukisAmbientT06PulauKarang(canvas, w, h, fase, px);
      case 'T07':
        _lukisAmbientT07PulauKupuKupu(canvas, w, h, fase, px);
      case 'T08':
        _lukisAmbientT08PulauPasarApung(canvas, w, h, fase, px);
      case 'T09':
        _lukisAmbientT09PulauKue(canvas, w, h, fase, px);
    }
  }

  /// **T06 Pulau Karang (Siang Laguna Koral):**
  /// Rumah pesisir batu koral beratap lengkung + gerbang karang alami,
  /// laguna toska bening, terumbu aneka bentuk, rumput laut & bintang laut.
  static void _lukisStatisT06PulauKarang(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    final suryaX = w * 0.80 + px * 0.35;
    ElemenLatarBersama.lukisMatahariSurya(
      canvas,
      Offset(suryaX, h * 0.12),
      44 * s,
      adaSinar: true,
    );

    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.62,
      0.095,
      const Color(0xFFF0B79E),
      px * 0.25,
      warnaBawah: const Color(0xFFD99580),
      puncakKiri: 0.20,
      puncakKanan: 0.82,
    );
    ElemenLatarBersama.lukisPerairanPantulan(
      canvas,
      w,
      h,
      0.66,
      const Color(0xFF4FD0DF),
      const Color(0xFF289FB5),
      pusatPantulanX: suryaX,
      warnaPantulan: const Color(0xFFFFF2C8),
    );
    ElemenLatarBersama.lukisDaratanBawah(
      canvas,
      w,
      h,
      0.81,
      const Color(0xFFF6DB9E),
      const Color(0xFF55C9D8),
      garisTepi: const Color(0xCCFFFFFF),
      lengkungPantai: true,
    );

    // Bingkai kiri: rumah pesisir batu koral beratap lengkung.
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.14 : 0.18) + px * 0.45, h * 0.81),
      (lanskap ? 0.94 : 0.72) * s,
      warnaDinding: const Color(0xFFFFEDE0),
      warnaDindingGelap: const Color(0xFFEAC8B6),
      warnaAtap: const Color(0xFFE86F66),
      warnaAtapTerang: const Color(0xFFFF9A8C),
      warnaJendela: const Color(0xFF8BEAF5),
    );

    // Bingkai kanan: gerbang karang alami melengkung di atas tebing koral.
    _lukisGerbangKarang(
      canvas,
      Offset(w * (lanskap ? 0.86 : 0.82) + px * 0.4, h * 0.81),
      s,
    );

    // Terumbu aneka bentuk & rumput laut di pojok kiri & kanan bawah.
    _lukisKarangTepi(
      canvas,
      Offset(w * 0.07, h * 0.95),
      56 * s,
      const Color(0xFFFF7A6B),
    );
    _lukisKarangTepi(
      canvas,
      Offset(w * 0.17, h * 0.97),
      40 * s,
      const Color(0xFFFFB94D),
    );
    _lukisKarangTepi(
      canvas,
      Offset(w * 0.92, h * 0.95),
      60 * s,
      const Color(0xFFB379EA),
    );
    _lukisKarangTepi(
      canvas,
      Offset(w * 0.81, h * 0.97),
      38 * s,
      const Color(0xFFFF8899),
    );
    ElemenLatarBersama.lukisRumputPantai(
      canvas,
      Offset(w * 0.25, h * 0.95),
      26 * s,
      const Color(0xFF3EA88A),
    );
    ElemenLatarBersama.lukisRumputPantai(
      canvas,
      Offset(w * 0.74, h * 0.95),
      26 * s,
      const Color(0xFF3EA88A),
    );
    _lukisBintangLaut(canvas, Offset(w * 0.14, h * 0.88), 11 * s);
    _lukisBintangLaut(canvas, Offset(w * 0.86, h * 0.88), 9.5 * s);
  }

  static void _lukisGerbangKarang(Canvas canvas, Offset p, double s) {
    final cat = Paint()
      ..color = const Color(0xFFD98774)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14 * s
      ..strokeCap = StrokeCap.round;
    final lengkung = Path()
      ..moveTo(p.dx - 34 * s, p.dy + 6 * s)
      ..cubicTo(
        p.dx - 30 * s,
        p.dy - 58 * s,
        p.dx + 30 * s,
        p.dy - 58 * s,
        p.dx + 34 * s,
        p.dy + 6 * s,
      );
    canvas.drawPath(lengkung, cat);
    canvas.drawPath(
      lengkung,
      Paint()
        ..color = const Color(0xFFF3B09D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  static void _lukisBintangLaut(Canvas canvas, Offset p, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(p.dx + math.cos(a) * rad, p.dy + math.sin(a) * rad);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFF825C));
  }

  static void _lukisAmbientT06PulauKarang(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    ElemenLatarBersama.lukisAwanMelayang(canvas, w, h, fase, px);
    ElemenLatarBersama.lukisRiakPerairan(
      canvas,
      w,
      h,
      0.68,
      0.79,
      fase,
      const Color(0x66FFFFFF),
      jumlah: 8,
    );
    // Gelembung halus naik di kiri & kanan bawah.
    final gelembung = Paint()
      ..color = const Color(0x88FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (var i = 0; i < 6; i++) {
      final t = ((fase / (2 * math.pi)) + i * 0.17) % 1.0;
      final gx = w * (i.isEven ? 0.10 + i * 0.02 : 0.80 + i * 0.02);
      final gy = h * (0.94 - t * 0.22);
      canvas.drawCircle(Offset(gx, gy), (3.0 + (i % 3) * 1.4) * s, gelembung);
    }
    // 2 ikan kecil melintas pelan di laguna.
    for (var i = 0; i < 2; i++) {
      final prog = ((fase / (2 * math.pi)) + i * 0.5) % 1.0;
      final fx = w * (0.14 + prog * 0.72);
      final fy = h * (0.72 + i * 0.045) + math.sin(fase * 2 + i) * 3;
      final catIkan = Paint()
        ..color = i == 0 ? const Color(0xCCFFB84D) : const Color(0xCCFF829E);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(fx, fy), width: 14 * s, height: 7 * s),
        catIkan,
      );
      final ekor = Path()
        ..moveTo(fx - 6 * s, fy)
        ..lineTo(fx - 12 * s, fy - 4 * s)
        ..lineTo(fx - 12 * s, fy + 4 * s)
        ..close();
      canvas.drawPath(ekor, catIkan);
    }
  }

  /// **T07 Pulau Kupu-kupu (Siang Taman Pastel Penuh Flora & Fauna)**
  static void _lukisStatisT07PulauKupuKupu(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    ElemenLatarBersama.lukisMatahariSurya(
      canvas,
      Offset(w * 0.78 + px * 0.3, h * 0.12),
      42 * s,
      warnaInti: const Color(0xFFFFFDF0),
      warnaHalo: const Color(0x88FFE6A3),
      adaSinar: true,
    );

    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.62,
      0.11,
      const Color(0xFFCFAEEB),
      px * 0.25,
      warnaBawah: const Color(0xFFB38FD9),
      puncakKiri: 0.20,
      puncakKanan: 0.80,
    );
    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.72,
      0.10,
      const Color(0xFF93D896),
      px * 0.45,
      warnaBawah: const Color(0xFF6FC27B),
      puncakKiri: 0.30,
      puncakKanan: 0.74,
    );

    final kolam = Path()
      ..moveTo(w * 0.22, h * 0.79)
      ..cubicTo(w * 0.40, h * 0.73, w * 0.62, h * 0.83, w * 0.79, h * 0.78)
      ..lineTo(w * 0.79, h * 0.86)
      ..cubicTo(w * 0.58, h * 0.89, w * 0.38, h * 0.82, w * 0.22, h * 0.86)
      ..close();
    canvas.drawPath(
      kolam,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8BE2F7), Color(0xFF64C8E8)],
        ).createShader(Rect.fromLTWH(w * 0.2, h * 0.72, w * 0.6, h * 0.18)),
    );
    for (final pt in [Offset(w * 0.34, h * 0.80), Offset(w * 0.66, h * 0.81)]) {
      canvas.drawOval(
        Rect.fromCenter(center: pt, width: 18 * s, height: 8 * s),
        Paint()..color = const Color(0xFF53B86E),
      );
      canvas.drawCircle(
        pt.translate(2, -2),
        3.4 * s,
        Paint()..color = const Color(0xFFFF88BE),
      );
    }

    ElemenLatarBersama.lukisDaratanBawah(
      canvas,
      w,
      h,
      0.83,
      const Color(0xFF84D683),
      const Color(0xFF5AB868),
      garisTepi: const Color(0x66D9FFBF),
    );

    final jalan = Path()
      ..moveTo(w * 0.46, h * 0.82)
      ..quadraticBezierTo(w * 0.52, h * 0.90, w * 0.44, h + 10)
      ..lineTo(w * 0.58, h + 10)
      ..quadraticBezierTo(w * 0.60, h * 0.90, w * 0.51, h * 0.82)
      ..close();
    canvas.drawPath(jalan, Paint()..color = const Color(0xFFF6E7CE));
    for (var i = 0; i < 4; i++) {
      final t = i / 3.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(
            w * (0.49 + (i.isEven ? -0.01 : 0.015)),
            h * (0.86 + t * 0.11),
          ),
          width: (22 + t * 14) * s,
          height: (9 + t * 4) * s,
        ),
        Paint()..color = const Color(0xFFE7D2B3),
      );
    }

    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * 0.04 + px * 0.35, h * 0.83),
      (lanskap ? 185 : 146) * s,
      warnaBatang: const Color(0xFF7B4A38),
      warnaDaunUtama: const Color(0xFFFF8BC0),
      warnaDaunTerang: const Color(0xFFFFB8DA),
      warnaDaunGelap: const Color(0xFFE1639F),
      warnaBunga: const Color(0xFFFFF0F7),
      miring: 0.55,
    );
    ElemenLatarBersama.lukisGazeboTaman(
      canvas,
      Offset(w * (lanskap ? 0.14 : 0.18) + px * 0.45, h * 0.84),
      (lanskap ? 0.95 : 0.72) * s,
    );

    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * 0.96 + px * 0.35, h * 0.83),
      (lanskap ? 192 : 150) * s,
      warnaBatang: const Color(0xFF75473A),
      warnaDaunUtama: const Color(0xFFB789F4),
      warnaDaunTerang: const Color(0xFFD9BEFF),
      warnaDaunGelap: const Color(0xFF8E61CE),
      warnaBunga: const Color(0xFFFFE4F5),
      miring: -0.55,
    );
    ElemenLatarBersama.lukisRumahKebunLengkung(
      canvas,
      Offset(w * (lanskap ? 0.85 : 0.82) + px * 0.45, h * 0.84),
      (lanskap ? 0.98 : 0.74) * s,
    );

    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.07, h * 0.91),
      34 * s,
      const Color(0xFF4FB36B),
      const Color(0xFF7ED987),
      warnaBunga: const [
        Color(0xFFFF72AF),
        Color(0xFFFFDC66),
        Color(0xFFC596FF),
        Color(0xFFFFFFFF),
      ],
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.21, h * 0.95),
      24 * s,
      const Color(0xFF5DC175),
      const Color(0xFF8BE290),
      warnaBunga: const [Color(0xFFFF98C6), Color(0xFFFFE57A)],
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.93, h * 0.91),
      36 * s,
      const Color(0xFF4BB069),
      const Color(0xFF7BD886),
      warnaBunga: const [
        Color(0xFFC38CFF),
        Color(0xFFFF7BB5),
        Color(0xFFFFE06B),
        Color(0xFFFFFFFF),
      ],
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.79, h * 0.95),
      24 * s,
      const Color(0xFF5DC175),
      const Color(0xFF8BE290),
      warnaBunga: const [Color(0xFFFFB2D8), Color(0xFFD1A6FF)],
    );
  }

  static void _lukisAmbientT07PulauKupuKupu(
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
      warnaAwan: const Color(0xADFFF7FC),
    );
    ElemenLatarBersama.lukisKelopakGugur(canvas, w, h, fase);

    const katalogKupu = [
      (u: 0.14, v: 0.28, utama: Color(0xFFFFCE47), aksen: Color(0xFFFF9B42)),
      (u: 0.85, v: 0.25, utama: Color(0xFF5CE0FF), aksen: Color(0xFF9C8CFF)),
      (u: 0.22, v: 0.54, utama: Color(0xFFFF7EB6), aksen: Color(0xFFFFC7E0)),
      (u: 0.80, v: 0.56, utama: Color(0xFFC28BFF), aksen: Color(0xFFFF9BD2)),
      (u: 0.50, v: 0.16, utama: Color(0xFFFF9270), aksen: Color(0xFFFFDE6B)),
    ];
    for (var i = 0; i < katalogKupu.length; i++) {
      final k = katalogKupu[i];
      final bx = w * k.u + math.sin(fase * 1.1 + i * 1.7) * 24;
      final by = h * k.v + math.cos(fase * 1.5 + i * 1.3) * 14;
      final kepak = 0.58 + 0.42 * math.sin(fase * 5.6 + i * 1.4).abs();
      ElemenLatarBersama.lukisKupuKupuDetail(
        canvas,
        Offset(bx, by),
        (0.95 + (i % 2) * 0.18) * s,
        kepak,
        k.utama,
        k.aksen,
      );
    }

    ElemenLatarBersama.lukisRiakPerairan(
      canvas,
      w,
      h,
      0.78,
      0.83,
      fase,
      const Color(0x66FFFFFF),
      jumlah: 4,
    );
  }

  /// **T08 Pulau Pasar Apung (Sore Hangat di Kanal):**
  /// Deretan rumah rakit & warung kanopi belang berjendela, kanal sungai sore
  /// berpantulan, pohon tepi sungai, semak air & teratai.
  static void _lukisStatisT08PulauPasarApung(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    final suryaX = w * 0.78 + px * 0.35;
    ElemenLatarBersama.lukisMatahariSurya(
      canvas,
      Offset(suryaX, h * 0.14),
      44 * s,
      warnaInti: const Color(0xFFFFF6D1),
      warnaHalo: const Color(0x99FFBE73),
      adaSinar: true,
    );

    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.66,
      0.09,
      const Color(0xFF6FB57C),
      px * 0.3,
      warnaBawah: const Color(0xFF4F9365),
      puncakKiri: 0.22,
      puncakKanan: 0.78,
    );
    ElemenLatarBersama.lukisPerairanPantulan(
      canvas,
      w,
      h,
      0.70,
      const Color(0xFF47B7C9),
      const Color(0xFF287E94),
      pusatPantulanX: suryaX,
      warnaPantulan: const Color(0xFFFFDE96),
    );

    // Pohon tepi sungai kiri & kanan.
    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * 0.04 + px * 0.35, h * 0.76),
      (lanskap ? 148 : 114) * s,
      warnaDaunUtama: const Color(0xFF4CA562),
      warnaDaunTerang: const Color(0xFF83CE78),
      warnaDaunGelap: const Color(0xFF337B4A),
      miring: 0.35,
    );
    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * 0.96 + px * 0.35, h * 0.76),
      (lanskap ? 148 : 114) * s,
      warnaDaunUtama: const Color(0xFF4CA562),
      warnaDaunTerang: const Color(0xFF83CE78),
      warnaDaunGelap: const Color(0xFF337B4A),
      miring: -0.35,
    );

    // Rumah rakit berkaki kiri & kanan + kanopi belang.
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.15 : 0.18) + px * 0.45, h * 0.79),
      (lanskap ? 0.88 : 0.68) * s,
      warnaDinding: const Color(0xFFE0AB74),
      warnaDindingGelap: const Color(0xFFBA824D),
      warnaAtap: const Color(0xFFE35A49),
      warnaAtapTerang: const Color(0xFFF6866E),
      warnaJendela: const Color(0xFFFFE585),
      berkaki: true,
      jendelaMenyalaKuat: true,
    );
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.85 : 0.82) + px * 0.45, h * 0.79),
      (lanskap ? 0.88 : 0.68) * s,
      warnaDinding: const Color(0xFFE5B57D),
      warnaDindingGelap: const Color(0xFFBD8852),
      warnaAtap: const Color(0xFF3D96CE),
      warnaAtapTerang: const Color(0xFF69BCEB),
      warnaJendela: const Color(0xFFFFE585),
      berkaki: true,
      jendelaMenyalaKuat: true,
    );
    _lukisKanopiPasarTepi(
      canvas,
      Offset(w * 0.01, h * 0.82),
      const Color(0xFFE95C4B),
      keKanan: true,
    );
    _lukisKanopiPasarTepi(
      canvas,
      Offset(w * 0.99, h * 0.82),
      const Color(0xFF3E9ED6),
      keKanan: false,
    );

    // Teratai & semak air di tepi kanal.
    for (final pt in [Offset(w * 0.15, h * 0.92), Offset(w * 0.86, h * 0.93)]) {
      canvas.drawOval(
        Rect.fromCenter(center: pt, width: 22 * s, height: 9 * s),
        Paint()..color = const Color(0xFF47AD67),
      );
      canvas.drawCircle(
        pt.translate(2 * s, -2 * s),
        4 * s,
        Paint()..color = const Color(0xFFFF88B5),
      );
    }
  }

  static void _lukisAmbientT08PulauPasarApung(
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
      warnaAwan: const Color(0xA6FFF3DF),
    );
    ElemenLatarBersama.lukisRiakPerairan(
      canvas,
      w,
      h,
      0.72,
      0.86,
      fase,
      const Color(0x66FFF4D6),
      jumlah: 8,
    );
    ElemenLatarBersama.lukisSatuOmbak(
      canvas,
      Size(w, h),
      baseY: h * 0.86,
      amplitudo: 5,
      panjang: 180,
      geser: fase,
      isi: const Color(0xA82D90A6),
      puncak: Colors.white.withValues(alpha: 0.42),
    );
    _lukisSampanBuah(
      canvas,
      Offset(
        w * 0.25 + math.sin(fase) * 8,
        h * 0.90 + math.cos(fase * 1.4) * 2.5,
      ),
      s,
    );
    _lukisSampanBuah(
      canvas,
      Offset(
        w * 0.76 - math.sin(fase) * 8,
        h * 0.92 + math.sin(fase * 1.3) * 2.5,
      ),
      s,
    );
  }

  static void _lukisSampanBuah(Canvas canvas, Offset p, double s) {
    final sampan = Path()
      ..moveTo(p.dx - 28 * s, p.dy)
      ..quadraticBezierTo(p.dx, p.dy + 16 * s, p.dx + 28 * s, p.dy)
      ..lineTo(p.dx + 22 * s, p.dy - 4 * s)
      ..lineTo(p.dx - 22 * s, p.dy - 4 * s)
      ..close();
    canvas.drawPath(sampan, Paint()..color = const Color(0xFF9E5D34));
    // Muatan buah warna-warni.
    canvas.drawCircle(
      p.translate(-8 * s, -6 * s),
      4.5 * s,
      Paint()..color = const Color(0xFFFFA93A),
    );
    canvas.drawCircle(
      p.translate(0, -7 * s),
      4.8 * s,
      Paint()..color = const Color(0xFF5DC45E),
    );
    canvas.drawCircle(
      p.translate(8 * s, -6 * s),
      4.5 * s,
      Paint()..color = const Color(0xFFFF6B6B),
    );
  }

  /// **T09 Pulau Kue (Sore Manis Pastel):**
  /// Toko kue mungil beratap krim & cerobong + lengkung bendera pesta,
  /// bukit pastel berlapis frosting, pohon beri/permen, semak bunga gula.
  static void _lukisStatisT09PulauKue(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    ElemenLatarBersama.lukisMatahariSurya(
      canvas,
      Offset(w * 0.80 + px * 0.3, h * 0.13),
      40 * s,
      warnaInti: const Color(0xFFFFFBF0),
      warnaHalo: const Color(0x88FFD2DF),
    );
    _lukisBenderaPestaAtas(canvas, w, h);

    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.68,
      0.12,
      const Color(0xFFFFB2C8),
      px * 0.35,
      warnaBawah: const Color(0xFFF08EAA),
      puncakKiri: 0.22,
      puncakKanan: 0.78,
    );
    ElemenLatarBersama.lukisDaratanBawah(
      canvas,
      w,
      h,
      0.81,
      const Color(0xFFFFD994),
      const Color(0xFFF0B272),
    );
    _lukisFrostingKrim(canvas, w, h * 0.81);

    // Bingkai kiri: toko kue mungil beratap krim & cerobong + pohon beri.
    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * 0.04 + px * 0.35, h * 0.82),
      (lanskap ? 160 : 124) * s,
      warnaBatang: const Color(0xFF9C664C),
      warnaDaunUtama: const Color(0xFFFF98BA),
      warnaDaunTerang: const Color(0xFFFFC5DA),
      warnaDaunGelap: const Color(0xFFE37096),
      warnaBunga: const Color(0xFFFFF8E6),
      miring: 0.4,
    );
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.16 : 0.20) + px * 0.45, h * 0.82),
      (lanskap ? 0.92 : 0.70) * s,
      warnaDinding: const Color(0xFFFFF7EC),
      warnaDindingGelap: const Color(0xFFF2DFCF),
      warnaAtap: const Color(0xFFEB7598),
      warnaAtapTerang: const Color(0xFFFFA5BE),
      warnaJendela: const Color(0xFFFFE585),
      adaCerobong: true,
      jendelaMenyalaKuat: true,
    );

    // Bingkai kanan: rumah kue pastel kedua + pohon permen mint.
    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * 0.96 + px * 0.35, h * 0.82),
      (lanskap ? 160 : 124) * s,
      warnaBatang: const Color(0xFF9C664C),
      warnaDaunUtama: const Color(0xFF7EDBB4),
      warnaDaunTerang: const Color(0xFFB3F0D4),
      warnaDaunGelap: const Color(0xFF56BA94),
      warnaBunga: const Color(0xFFFF7AA2),
      miring: -0.4,
    );
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.84 : 0.80) + px * 0.45, h * 0.82),
      (lanskap ? 0.84 : 0.64) * s,
      warnaDinding: const Color(0xFFFFF0F5),
      warnaDindingGelap: const Color(0xFFEED2DC),
      warnaAtap: const Color(0xFFB97BE6),
      warnaAtapTerang: const Color(0xFFD9A8F9),
      warnaJendela: const Color(0xFFFFE585),
    );

    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.08, h * 0.91),
      28 * s,
      const Color(0xFFFF9DBB),
      const Color(0xFFFFC7D9),
      warnaBunga: const [Color(0xFFFFF9E6), Color(0xFFFFD15C)],
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.92, h * 0.91),
      28 * s,
      const Color(0xFF88DEBA),
      const Color(0xFFB8F2D8),
      warnaBunga: const [Color(0xFFFF7AA2), Color(0xFFFFD15C)],
    );
  }

  static void _lukisAmbientT09PulauKue(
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
      warnaAwan: const Color(0xB3FFF5FA),
    );

    // Asap manis dari cerobong toko kue kiri.
    final cx = w * (lanskap ? 0.16 : 0.20) + px * 0.45 + 16 * s;
    final cy = h * 0.82 - (lanskap ? 82 : 62) * s;
    final asap = Paint()..color = const Color(0x88FFF0F6);
    for (var i = 0; i < 3; i++) {
      final t = ((fase / (2 * math.pi)) + i * 0.33) % 1.0;
      canvas.drawCircle(
        Offset(cx + math.sin(fase + i) * 5 * s, cy - t * 32 * s),
        (5.0 + t * 5.5) * s,
        asap,
      );
    }

    // Kilau bintang gula tipis di atas bukit.
    for (var i = 0; i < 6; i++) {
      final gx = w * (0.12 + i * 0.15);
      final gy = h * (0.20 + (i % 3) * 0.10);
      final kedip = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(fase * 2.2 + i * 1.3));
      final cat = Paint()
        ..color = Color.fromRGBO(255, 245, 200, 0.85 * kedip)
        ..strokeWidth = 1.6;
      final l = 4.5 * s * kedip;
      canvas.drawLine(Offset(gx - l, gy), Offset(gx + l, gy), cat);
      canvas.drawLine(Offset(gx, gy - l), Offset(gx, gy + l), cat);
    }
  }

  // ---- Helper bersama Wilayah Selat Ramai ----

  static void _lukisKarangTepi(Canvas canvas, Offset p, double h, Color warna) {
    final cat = Paint()
      ..color = warna
      ..strokeWidth = 9.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(p, p.translate(0, -h), cat);
    canvas.drawLine(
      p.translate(0, -h * 0.45),
      p.translate(-h * 0.38, -h * 0.78),
      cat,
    );
    canvas.drawLine(
      p.translate(0, -h * 0.55),
      p.translate(h * 0.36, -h * 0.86),
      cat,
    );
  }

  static void _lukisKanopiPasarTepi(
    Canvas canvas,
    Offset p,
    Color warna, {
    required bool keKanan,
  }) {
    final dx = keKanan ? 1.0 : -1.0;
    const lebar = 86.0;
    final x0 = keKanan ? p.dx : p.dx - lebar;
    canvas.drawRect(
      Rect.fromLTWH(x0 + (keKanan ? 60 : 18), p.dy, 7, 74),
      Paint()..color = const Color(0xFF8C5332),
    );
    final atap = Path()
      ..moveTo(x0, p.dy)
      ..lineTo(x0 + lebar, p.dy + (keKanan ? 8 : 0))
      ..lineTo(x0 + lebar - dx * 8, p.dy - 22)
      ..lineTo(x0, p.dy - 22)
      ..close();
    canvas.drawPath(atap, Paint()..color = warna);
    canvas.drawRect(
      Rect.fromLTWH(x0 + 22, p.dy - 20, 16, 22),
      Paint()..color = const Color(0xFFFFF4DC),
    );
  }

  static void _lukisBenderaPestaAtas(Canvas canvas, double w, double h) {
    final tali = Path()
      ..moveTo(0, h * 0.04)
      ..quadraticBezierTo(w * 0.5, h * 0.12, w, h * 0.04);
    canvas.drawPath(
      tali,
      Paint()
        ..color = const Color(0x668C5A44)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    const warna = [
      Color(0xFFFF7AA2),
      Color(0xFFFFD15C),
      Color(0xFF7BE0AD),
      Color(0xFF7AC5FF),
    ];
    for (var i = 1; i <= 8; i++) {
      final t = i / 9;
      final x = w * t;
      final y = h * (0.04 + 4 * t * (1 - t) * 0.04);
      final tri = Path()
        ..moveTo(x - 10, y)
        ..lineTo(x + 10, y)
        ..lineTo(x, y + 18)
        ..close();
      canvas.drawPath(
        tri,
        Paint()..color = warna[i % warna.length].withValues(alpha: 0.78),
      );
    }
  }

  static void _lukisFrostingKrim(Canvas canvas, double w, double y) {
    final cat = Paint()..color = const Color(0xFFFFFAF0);
    for (var x = 0.0; x <= w + 40; x += 38) {
      canvas.drawCircle(Offset(x, y + 4), 22, cat);
    }
  }
}
