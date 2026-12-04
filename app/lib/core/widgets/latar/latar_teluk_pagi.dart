import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'elemen_latar_bersama.dart';

/// Latar statis & ambient untuk Wilayah **Teluk Pagi** (`T01`–`T05`).
///
/// Seluruh 5 `Pulau` memakai rancangan penuh 4 lapis kedalaman (statis ter-cache
/// + ambient tipis) dengan bingkai tepi kiri–kanan, bawah, dan langit atas agar
/// zona tengah kartu soal tetap lapang dan terjaga kontrasnya.
class LatarTelukPagi {
  const LatarTelukPagi._();

  static void lukisStatis(
    Canvas canvas,
    double w,
    double h,
    String id,
    double px, {
    required bool mercusuarMenyala,
  }) {
    switch (id) {
      case 'T01':
        _lukisStatisT01PulauKerikil(
          canvas,
          w,
          h,
          px,
          mercusuarMenyala: mercusuarMenyala,
        );
      case 'T02':
        _lukisStatisT02PulauKelapa(canvas, w, h, px);
      case 'T03':
        _lukisStatisT03PulauPelangi(canvas, w, h, px);
      case 'T04':
        _lukisStatisT04PulauKabut(canvas, w, h, px);
      case 'T05':
        _lukisStatisT05PulauSemangka(canvas, w, h, px);
    }
  }

  static void lukisAmbient(
    Canvas canvas,
    double w,
    double h,
    String id,
    double fase,
    double px, {
    required bool mercusuarMenyala,
  }) {
    switch (id) {
      case 'T01':
        _lukisAmbientT01PulauKerikil(
          canvas,
          w,
          h,
          fase,
          px,
          mercusuarMenyala: mercusuarMenyala,
        );
      case 'T02':
        _lukisAmbientT02PulauKelapa(canvas, w, h, fase, px);
      case 'T03':
        _lukisAmbientT03PulauPelangi(canvas, w, h, fase, px);
      case 'T04':
        _lukisAmbientT04PulauKabut(canvas, w, h, fase, px);
      case 'T05':
        _lukisAmbientT05PulauSemangka(canvas, w, h, fase, px);
    }
  }

  /// **T01 Pulau Kerikil (Fajar Pirus–Emas)**
  static void _lukisStatisT01PulauKerikil(
    Canvas canvas,
    double w,
    double h,
    double px, {
    required bool mercusuarMenyala,
  }) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    final suryaX = w * (lanskap ? 0.74 : 0.78) + px * 0.35;
    final suryaY = h * (lanskap ? 0.22 : 0.16);
    ElemenLatarBersama.lukisMatahariSurya(
      canvas,
      Offset(suryaX, suryaY),
      46 * s,
      warnaInti: const Color(0xFFFFFBE0),
      warnaHalo: const Color(0x99FFD57E),
      adaSinar: true,
    );

    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.60,
      0.095,
      const Color(0xFF7BC8B0),
      px * 0.25,
      warnaBawah: const Color(0xFF5DA99B),
      puncakKiri: 0.18,
      puncakKanan: 0.80,
    );
    ElemenLatarBersama.lukisPerairanPantulan(
      canvas,
      w,
      h,
      0.63,
      const Color(0xFF47C1CF),
      const Color(0xFF6ADAE2),
      pusatPantulanX: suryaX,
      warnaPantulan: const Color(0xFFFFE59B),
    );

    final tanjungX = w * (lanskap ? 0.86 : 0.84) + px * 0.45;
    final tanjungY = h * 0.64;
    final tanjung = Path()
      ..moveTo(tanjungX - 66 * s, tanjungY + 14 * s)
      ..quadraticBezierTo(
        tanjungX - 18 * s,
        tanjungY - 12 * s,
        tanjungX + 34 * s,
        tanjungY - 4 * s,
      )
      ..lineTo(w + 24, tanjungY + 10 * s)
      ..lineTo(w + 24, tanjungY + 26 * s)
      ..close();
    canvas.drawPath(tanjung, Paint()..color = const Color(0xFF5E9F8B));
    ElemenLatarBersama.lukisMenaraMercusuar(
      canvas,
      Offset(tanjungX, tanjungY - 4 * s),
      0.66 * s,
      menyala: mercusuarMenyala,
    );

    ElemenLatarBersama.lukisDaratanBawah(
      canvas,
      w,
      h,
      0.80,
      const Color(0xFFF9DE98),
      const Color(0xFFE7BC68),
      garisTepi: const Color(0xCCFFFDF2),
      lengkungPantai: true,
    );

    final xKiri = w * (lanskap ? 0.11 : 0.14) + px * 0.5;
    final yPantaiKiri = h * 0.80;
    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * (lanskap ? 0.035 : 0.04) + px * 0.4, yPantaiKiri + 8 * s),
      (lanskap ? 168 : 132) * s,
      warnaBatang: const Color(0xFF845132),
      warnaDaunUtama: const Color(0xFF47A667),
      warnaDaunTerang: const Color(0xFF81D17E),
      warnaDaunGelap: const Color(0xFF2E7D50),
      miring: 0.75,
    );
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(xKiri + (lanskap ? 18 * s : 6 * s), yPantaiKiri + 6 * s),
      (lanskap ? 1.02 : 0.78) * s,
      warnaDinding: const Color(0xFFE2A86C),
      warnaDindingGelap: const Color(0xFFC08349),
      warnaAtap: const Color(0xFFC95B3C),
      warnaAtapTerang: const Color(0xFFE67F58),
      warnaJendela: const Color(0xFFFFE585),
      berkaki: true,
      jendelaMenyalaKuat: true,
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.04, h * 0.85),
      26 * s,
      const Color(0xFF46A164),
      const Color(0xFF79CC79),
      warnaBunga: const [
        Color(0xFFFFD466),
        Color(0xFFFFF8E1),
        Color(0xFFFF9671),
      ],
    );
    ElemenLatarBersama.lukisRumputPantai(
      canvas,
      Offset(w * (lanskap ? 0.21 : 0.26), h * 0.85),
      24 * s,
      const Color(0xFF5AA865),
    );

    ElemenLatarBersama.lukisTebingBatu(
      canvas,
      Rect.fromLTWH(
        w * (lanskap ? 0.85 : 0.80),
        h * 0.74,
        w * (lanskap ? 0.16 : 0.22),
        h * 0.14,
      ),
      const Color(0xFFB79976),
      const Color(0xFFD6BA96),
      const Color(0xFF8A6F52),
      dariKiri: false,
    );
    _lukisTonggakTambat(
      canvas,
      Offset(w * (lanskap ? 0.81 : 0.76), h * 0.82),
      s,
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.94, h * 0.84),
      28 * s,
      const Color(0xFF439D63),
      const Color(0xFF77CB7A),
      warnaBunga: const [Color(0xFFFFDF73), Color(0xFFFFB284)],
    );
    ElemenLatarBersama.lukisRumputPantai(
      canvas,
      Offset(w * (lanskap ? 0.88 : 0.86), h * 0.88),
      26 * s,
      const Color(0xFF4E9C60),
    );

    ElemenLatarBersama.lukisKerikilDetail(
      canvas,
      Offset(w * 0.09, h * 0.92),
      25 * s,
      const Color(0xFFD99D6B),
    );
    ElemenLatarBersama.lukisKerikilDetail(
      canvas,
      Offset(w * 0.17, h * 0.95),
      18 * s,
      const Color(0xFF8AAEC0),
    );
    ElemenLatarBersama.lukisKerikilDetail(
      canvas,
      Offset(w * 0.23, h * 0.94),
      13 * s,
      const Color(0xFFE68F75),
    );
    ElemenLatarBersama.lukisKerikilDetail(
      canvas,
      Offset(w * 0.89, h * 0.92),
      28 * s,
      const Color(0xFFE2967A),
    );
    ElemenLatarBersama.lukisKerikilDetail(
      canvas,
      Offset(w * 0.80, h * 0.95),
      19 * s,
      const Color(0xFF9FB8AC),
    );
    ElemenLatarBersama.lukisKerikilDetail(
      canvas,
      Offset(w * 0.73, h * 0.94),
      13 * s,
      const Color(0xFFD6BC8D),
    );
  }

  static void _lukisTonggakTambat(Canvas canvas, Offset p, double s) {
    final kayu = Paint()..color = const Color(0xFF875534);
    final kayuTerang = Paint()..color = const Color(0xFFA97049);
    for (final dx in [-14.0 * s, 14.0 * s]) {
      final h = dx < 0 ? 30.0 * s : 24.0 * s;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(p.dx + dx - 4 * s, p.dy - h, 8 * s, h + 4 * s),
          Radius.circular(3 * s),
        ),
        kayu,
      );
      canvas.drawCircle(Offset(p.dx + dx, p.dy - h), 4 * s, kayuTerang);
    }
    final tali = Path()
      ..moveTo(p.dx - 14 * s, p.dy - 22 * s)
      ..quadraticBezierTo(p.dx, p.dy - 10 * s, p.dx + 14 * s, p.dy - 17 * s);
    canvas.drawPath(
      tali,
      Paint()
        ..color = const Color(0xFFE6C88C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  static void _lukisAmbientT01PulauKerikil(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double px, {
    required bool mercusuarMenyala,
  }) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    ElemenLatarBersama.lukisAwanMelayang(
      canvas,
      w,
      h,
      fase,
      px,
      warnaAwan: const Color(0xA6FFF6E5),
    );

    for (var i = 0; i < 2; i++) {
      final progress = ((fase / (2 * math.pi)) + i * 0.42) % 1.0;
      final cx = w * (0.08 + progress * 0.84);
      final cy = h * (0.14 + i * 0.075) + math.sin(fase * 2 + i * 2.1) * 7;
      final kepak = math.sin(fase * 4.2 + i * 1.8);
      ElemenLatarBersama.lukisCamarMelayang(
        canvas,
        Offset(cx, cy),
        (0.95 - i * 0.16) * s,
        kepak,
        const Color(0xCCFFFFFF),
      );
    }

    ElemenLatarBersama.lukisRiakPerairan(
      canvas,
      w,
      h,
      0.66,
      0.77,
      fase,
      const Color(0x66FFFBE8),
      jumlah: 8,
    );

    if (mercusuarMenyala) {
      final tanjungX = w * (lanskap ? 0.86 : 0.84) + px * 0.45;
      final tanjungY = h * 0.64 - 4 * s - 45 * s;
      ElemenLatarBersama.lukisSorotMercusuar(
        canvas,
        Offset(tanjungX, tanjungY),
        145 * s,
        math.sin(fase * 1.2) * 0.24,
        intensitas: 0.9,
      );
    }
  }

  /// **T02 Pulau Kelapa (Pagi Tropis Cerah):**
  /// Rumah panggung kayu beratap rumbia + ayunan/keranjang kelapa, rumpun kelapa
  /// bertingkat kiri–kanan, semak pakis, dan laguna biru bening.
  static void _lukisStatisT02PulauKelapa(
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
      warnaInti: const Color(0xFFFFFCE0),
      warnaHalo: const Color(0x88FFE699),
      adaSinar: true,
    );

    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.62,
      0.10,
      const Color(0xFF72C98A),
      px * 0.28,
      warnaBawah: const Color(0xFF4EA875),
      puncakKiri: 0.22,
      puncakKanan: 0.78,
    );
    ElemenLatarBersama.lukisPerairanPantulan(
      canvas,
      w,
      h,
      0.66,
      const Color(0xFF47CBD8),
      const Color(0xFF2FA8BA),
      pusatPantulanX: suryaX,
      warnaPantulan: const Color(0xFFFFF4C2),
    );
    ElemenLatarBersama.lukisDaratanBawah(
      canvas,
      w,
      h,
      0.81,
      const Color(0xFFF6DB92),
      const Color(0xFFE0BA66),
      garisTepi: const Color(0xCCFFFDF2),
      lengkungPantai: true,
    );

    // Bingkai kiri: rumah panggung beratap rumbia + keranjang kelapa + 2 batang palem.
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.16 : 0.19) + px * 0.45, h * 0.81),
      (lanskap ? 0.96 : 0.74) * s,
      warnaDinding: const Color(0xFFE3B178),
      warnaDindingGelap: const Color(0xFFBA844D),
      warnaAtap: const Color(0xFFB37C3A),
      warnaAtapTerang: const Color(0xFFD7A052),
      warnaJendela: const Color(0xFFFFEE9C),
      berkaki: true,
    );
    _lukisKeranjangKelapa(
      canvas,
      Offset(w * (lanskap ? 0.26 : 0.30), h * 0.89),
      s,
    );

    _lukisBatangPalemStatis(
      canvas,
      Offset(w * 0.035, h * 0.95),
      h * (lanskap ? 0.50 : 0.44),
      keKanan: true,
      tebal: 13 * s,
    );
    _lukisBatangPalemStatis(
      canvas,
      Offset(w * 0.10, h * 0.96),
      h * (lanskap ? 0.36 : 0.31),
      keKanan: true,
      tebal: 10 * s,
    );

    // Bingkai kanan: batang palem ganda + tali ayunan + semak pakis.
    _lukisBatangPalemStatis(
      canvas,
      Offset(w * 0.965, h * 0.95),
      h * (lanskap ? 0.48 : 0.42),
      keKanan: false,
      tebal: 13 * s,
    );
    _lukisBatangPalemStatis(
      canvas,
      Offset(w * 0.88, h * 0.96),
      h * (lanskap ? 0.34 : 0.29),
      keKanan: false,
      tebal: 10 * s,
    );
    _lukisAyunanPantai(
      canvas,
      Offset(w * (lanskap ? 0.84 : 0.80), h * 0.84),
      s,
    );

    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.06, h * 0.91),
      30 * s,
      const Color(0xFF3E9C58),
      const Color(0xFF6ECE76),
      warnaBunga: const [Color(0xFFFFD866), Color(0xFFFFF8DC)],
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.94, h * 0.91),
      32 * s,
      const Color(0xFF3C9956),
      const Color(0xFF6CC974),
      warnaBunga: const [Color(0xFFFF9A76), Color(0xFFFFEB84)],
    );
    ElemenLatarBersama.lukisRumputPantai(
      canvas,
      Offset(w * 0.16, h * 0.93),
      22 * s,
      const Color(0xFF479F5A),
    );
    ElemenLatarBersama.lukisRumputPantai(
      canvas,
      Offset(w * 0.83, h * 0.93),
      22 * s,
      const Color(0xFF479F5A),
    );
  }

  static void _lukisKeranjangKelapa(Canvas canvas, Offset p, double s) {
    final badan = Path()
      ..moveTo(p.dx - 16 * s, p.dy - 12 * s)
      ..lineTo(p.dx + 16 * s, p.dy - 12 * s)
      ..lineTo(p.dx + 12 * s, p.dy + 6 * s)
      ..lineTo(p.dx - 12 * s, p.dy + 6 * s)
      ..close();
    canvas.drawPath(badan, Paint()..color = const Color(0xFFC2874C));
    final kelapa = Paint()..color = const Color(0xFF6C4223);
    canvas.drawCircle(p.translate(-6 * s, -15 * s), 6.5 * s, kelapa);
    canvas.drawCircle(p.translate(5 * s, -15 * s), 6.5 * s, kelapa);
    canvas.drawCircle(
      p.translate(0, -20 * s),
      6.2 * s,
      Paint()..color = const Color(0xFF569E4B),
    );
  }

  static void _lukisAyunanPantai(Canvas canvas, Offset p, double s) {
    final kayu = Paint()
      ..color = const Color(0xFF8C5332)
      ..strokeWidth = 4.2 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      p.translate(-22 * s, 8 * s),
      p.translate(-16 * s, -44 * s),
      kayu,
    );
    canvas.drawLine(
      p.translate(22 * s, 8 * s),
      p.translate(16 * s, -44 * s),
      kayu,
    );
    canvas.drawLine(
      p.translate(-20 * s, -44 * s),
      p.translate(20 * s, -44 * s),
      kayu,
    );
    final tali = Paint()
      ..color = const Color(0xFFE0C080)
      ..strokeWidth = 1.8 * s;
    canvas.drawLine(
      p.translate(-9 * s, -44 * s),
      p.translate(-9 * s, -12 * s),
      tali,
    );
    canvas.drawLine(
      p.translate(9 * s, -44 * s),
      p.translate(9 * s, -12 * s),
      tali,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: p.translate(0, -11 * s),
          width: 24 * s,
          height: 5.5 * s,
        ),
        Radius.circular(2.5 * s),
      ),
      Paint()..color = const Color(0xFFA86438),
    );
  }

  static void _lukisAmbientT02PulauKelapa(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double px,
  ) {
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);
    ElemenLatarBersama.lukisAwanMelayang(canvas, w, h, fase, px);
    ElemenLatarBersama.lukisRiakPerairan(
      canvas,
      w,
      h,
      0.68,
      0.79,
      fase,
      const Color(0x66FFFFFF),
      jumlah: 7,
    );
    _lukisDaunPalemGoyang(
      canvas,
      Offset(w * 0.035, h * 0.95),
      h * (lanskap ? 0.50 : 0.44),
      fase,
      keKanan: true,
    );
    _lukisDaunPalemGoyang(
      canvas,
      Offset(w * 0.10, h * 0.96),
      h * (lanskap ? 0.36 : 0.31),
      fase + 0.8,
      keKanan: true,
      skala: 0.78,
    );
    _lukisDaunPalemGoyang(
      canvas,
      Offset(w * 0.965, h * 0.95),
      h * (lanskap ? 0.48 : 0.42),
      fase + 0.4,
      keKanan: false,
    );
    _lukisDaunPalemGoyang(
      canvas,
      Offset(w * 0.88, h * 0.96),
      h * (lanskap ? 0.34 : 0.29),
      fase + 1.1,
      keKanan: false,
      skala: 0.78,
    );
  }

  /// **T03 Pulau Pelangi (Cerah Pasca Hujan):**
  /// 2 pondok bukit pastel + jembatan kayu melengkung, pelangi 5 warna,
  /// sungai berkelok, pohon bulat rimbun, dan padang bunga.
  static void _lukisStatisT03PulauPelangi(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    ElemenLatarBersama.lukisMatahariSurya(
      canvas,
      Offset(w * 0.82 + px * 0.3, h * 0.12),
      42 * s,
      adaSinar: true,
    );
    _lukisPelangiBesar(canvas, w, h, px);

    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.66,
      0.11,
      const Color(0xFF7CD37B),
      px * 0.28,
      warnaBawah: const Color(0xFF5CB768),
      puncakKiri: 0.22,
      puncakKanan: 0.78,
    );

    // Sungai berkelok di tengah-bawah.
    final sungai = Path()
      ..moveTo(w * 0.30, h * 0.76)
      ..cubicTo(w * 0.44, h * 0.70, w * 0.58, h * 0.80, w * 0.74, h * 0.76)
      ..lineTo(w * 0.76, h * 0.86)
      ..cubicTo(w * 0.58, h * 0.89, w * 0.42, h * 0.79, w * 0.28, h * 0.85)
      ..close();
    canvas.drawPath(
      sungai,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7CE0F7), Color(0xFF4BBCE2)],
        ).createShader(Rect.fromLTWH(w * 0.25, h * 0.70, w * 0.52, h * 0.20)),
    );

    // Jembatan kayu melengkung di atas sungai.
    _lukisJembatanKayu(canvas, Offset(w * 0.50, h * 0.80), s);

    ElemenLatarBersama.lukisDaratanBawah(
      canvas,
      w,
      h,
      0.82,
      const Color(0xFF8EE06C),
      const Color(0xFF5DB657),
      garisTepi: const Color(0x80E5FFBA),
    );

    // Bingkai kiri: pohon rimbun + pondok pastel 1.
    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * 0.04 + px * 0.35, h * 0.83),
      (lanskap ? 168 : 132) * s,
      warnaDaunUtama: const Color(0xFF52B86A),
      warnaDaunTerang: const Color(0xFF8CE084),
      warnaDaunGelap: const Color(0xFF398C52),
      warnaBunga: const Color(0xFFFFD86B),
      miring: 0.45,
    );
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.14 : 0.18) + px * 0.45, h * 0.83),
      (lanskap ? 0.90 : 0.70) * s,
      warnaDinding: const Color(0xFFFFF2DB),
      warnaDindingGelap: const Color(0xFFE7D3B8),
      warnaAtap: const Color(0xFFEB6B7D),
      warnaAtapTerang: const Color(0xFFFF93A2),
      warnaJendela: const Color(0xFFFFE585),
    );

    // Bingkai kanan: pohon rimbun + pondok pastel 2.
    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * 0.96 + px * 0.35, h * 0.83),
      (lanskap ? 172 : 136) * s,
      warnaDaunUtama: const Color(0xFF4CB36E),
      warnaDaunTerang: const Color(0xFF85DC88),
      warnaDaunGelap: const Color(0xFF348752),
      warnaBunga: const Color(0xFFFF93B8),
      miring: -0.45,
    );
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.86 : 0.82) + px * 0.45, h * 0.83),
      (lanskap ? 0.88 : 0.68) * s,
      warnaDinding: const Color(0xFFFFF5E4),
      warnaDindingGelap: const Color(0xFFE5D4BE),
      warnaAtap: const Color(0xFF5FA8E8),
      warnaAtapTerang: const Color(0xFF89C7FA),
      warnaJendela: const Color(0xFFFFE585),
    );

    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.07, h * 0.91),
      28 * s,
      const Color(0xFF4FB368),
      const Color(0xFF80DB84),
      warnaBunga: const [
        Color(0xFFFF6E87),
        Color(0xFFFFD147),
        Color(0xFF79C7FF),
      ],
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.93, h * 0.91),
      28 * s,
      const Color(0xFF4FB368),
      const Color(0xFF80DB84),
      warnaBunga: const [
        Color(0xFFB388FF),
        Color(0xFFFF9B54),
        Color(0xFFFFD147),
      ],
    );
    _lukisPadangBunga(canvas, w, h);
  }

  static void _lukisJembatanKayu(Canvas canvas, Offset p, double s) {
    final lengkung = Path()
      ..moveTo(p.dx - 44 * s, p.dy + 6 * s)
      ..quadraticBezierTo(p.dx, p.dy - 14 * s, p.dx + 44 * s, p.dy + 6 * s);
    canvas.drawPath(
      lengkung,
      Paint()
        ..color = const Color(0xFFA8683C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7 * s
        ..strokeCap = StrokeCap.round,
    );
    final pegangan = Path()
      ..moveTo(p.dx - 42 * s, p.dy - 6 * s)
      ..quadraticBezierTo(p.dx, p.dy - 26 * s, p.dx + 42 * s, p.dy - 6 * s);
    canvas.drawPath(
      pegangan,
      Paint()
        ..color = const Color(0xFF874E2B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * s,
    );
    final tiang = Paint()
      ..color = const Color(0xFF874E2B)
      ..strokeWidth = 2.4 * s;
    for (final dx in [-36.0, -18.0, 0.0, 18.0, 36.0]) {
      final t = (dx / 42.0).abs();
      final yBawah = p.dy - (1 - t * t) * 8 * s;
      canvas.drawLine(
        Offset(p.dx + dx * s, yBawah + 6 * s),
        Offset(p.dx + dx * s, yBawah - 8 * s),
        tiang,
      );
    }
  }

  static void _lukisAmbientT03PulauPelangi(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    ElemenLatarBersama.lukisAwanMelayang(canvas, w, h, fase, px);
    ElemenLatarBersama.lukisKelopakGugur(canvas, w, h, fase);
    ElemenLatarBersama.lukisRiakPerairan(
      canvas,
      w,
      h,
      0.75,
      0.83,
      fase,
      const Color(0x66FFFFFF),
      jumlah: 5,
    );
    for (var i = 0; i < 2; i++) {
      final bx = w * (0.20 + i * 0.60) + math.sin(fase * 1.2 + i * 2) * 20;
      final by = h * (0.34 + i * 0.14) + math.cos(fase * 1.6 + i) * 10;
      final kepak = 0.60 + 0.40 * math.sin(fase * 5.2 + i).abs();
      ElemenLatarBersama.lukisKupuKupuDetail(
        canvas,
        Offset(bx, by),
        0.85 * s,
        kepak,
        i == 0 ? const Color(0xFFFFD15C) : const Color(0xFFFF85B3),
        const Color(0xFF7AD7FF),
      );
    }
  }

  /// **T04 Pulau Kabut (Pagi Sejuk Berkabut):**
  /// Kabin kayu pinus beratap curam + cerobong & dermaga danau, pegunungan
  /// 3 tingkat, hutan pinus beragam tinggi, air terjun & danau toska.
  static void _lukisStatisT04PulauKabut(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    ElemenLatarBersama.lukisMatahariSurya(
      canvas,
      Offset(w * 0.78 + px * 0.3, h * 0.13),
      38 * s,
      warnaInti: const Color(0xFFFFFBE8),
      warnaHalo: const Color(0x66DCEFF5),
    );

    // Pegunungan 3 tingkat.
    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.56,
      0.14,
      const Color(0xFF8EB8C4),
      px * 0.2,
      warnaBawah: const Color(0xFF6B99A8),
      puncakKiri: 0.26,
      puncakKanan: 0.74,
    );
    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.64,
      0.13,
      const Color(0xFF6394A0),
      px * 0.35,
      warnaBawah: const Color(0xFF477884),
      puncakKiri: 0.18,
      puncakKanan: 0.82,
    );
    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.72,
      0.10,
      const Color(0xFF487E7D),
      px * 0.5,
      warnaBawah: const Color(0xFF356468),
      puncakKiri: 0.32,
      puncakKanan: 0.72,
    );

    // Air terjun di tebing kanan + danau toska.
    final terjunX = w * 0.83 + px * 0.45;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(terjunX, h * 0.57, 26 * s, h * 0.24),
        Radius.circular(10 * s),
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xCCD8FBFF), Color(0x997BE3EE)],
        ).createShader(Rect.fromLTWH(terjunX, h * 0.57, 26 * s, h * 0.24)),
    );
    ElemenLatarBersama.lukisPerairanPantulan(
      canvas,
      w,
      h,
      0.75,
      const Color(0xFF5AB6BD),
      const Color(0xFF3B8D98),
      pusatPantulanX: terjunX + 12 * s,
      warnaPantulan: const Color(0xFFD6FAFF),
    );

    // Daratan pinus kiri-kanan & dermaga danau.
    ElemenLatarBersama.lukisDaratanBawah(
      canvas,
      w,
      h,
      0.83,
      const Color(0xFF4B9177),
      const Color(0xFF326B5C),
      garisTepi: const Color(0x66B8E8D8),
    );

    // Bingkai kiri: kabin kayu pinus beratap curam + cerobong + dermaga kecil.
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.16 : 0.20) + px * 0.45, h * 0.83),
      (lanskap ? 0.94 : 0.72) * s,
      warnaDinding: const Color(0xFF9C6948),
      warnaDindingGelap: const Color(0xFF754A30),
      warnaAtap: const Color(0xFF34565E),
      warnaAtapTerang: const Color(0xFF4D7780),
      warnaJendela: const Color(0xFFFFE585),
      adaCerobong: true,
      jendelaMenyalaKuat: true,
    );
    // Dermaga danau mungil.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * (lanskap ? 0.24 : 0.30), h * 0.80, 48 * s, 7 * s),
        Radius.circular(3 * s),
      ),
      Paint()..color = const Color(0xFF8C5B3C),
    );

    // Hutan pinus beragam tinggi kiri & kanan.
    for (final p in [
      (rx: 0.04, t: 122.0, l: 54.0),
      (rx: 0.10, t: 96.0, l: 44.0),
      (rx: 0.89, t: 118.0, l: 52.0),
      (rx: 0.95, t: 138.0, l: 58.0),
      (rx: 0.77, t: 88.0, l: 40.0),
    ]) {
      ElemenLatarBersama.lukisPohonPinus(
        canvas,
        Offset(w * p.rx + px * 0.35, h * 0.86),
        p.t * (lanskap ? 1.0 : 0.82) * s,
        p.l * (lanskap ? 1.0 : 0.82) * s,
        const Color(0xFF245D52),
        const Color(0xFF418A79),
      );
    }

    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.07, h * 0.92),
      28 * s,
      const Color(0xFF2D7060),
      const Color(0xFF4EA088),
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.93, h * 0.92),
      28 * s,
      const Color(0xFF2D7060),
      const Color(0xFF4EA088),
    );
  }

  static void _lukisAmbientT04PulauKabut(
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
      warnaAwan: const Color(0x88EDF8FA),
    );
    _lukisPitaKabut(canvas, w, h, fase);
    ElemenLatarBersama.lukisRiakPerairan(
      canvas,
      w,
      h,
      0.77,
      0.83,
      fase,
      const Color(0x66E4FCFF),
      jumlah: 6,
    );

    // Asap cerobong halus dari kabin pinus kiri.
    final cx = w * (lanskap ? 0.16 : 0.20) + px * 0.45 + 18 * s;
    final cy = h * 0.83 - (lanskap ? 82 : 64) * s;
    final asap = Paint()..color = const Color(0x66FFFFFF);
    for (var i = 0; i < 3; i++) {
      final t = ((fase / (2 * math.pi)) + i * 0.33) % 1.0;
      canvas.drawCircle(
        Offset(cx + math.sin(fase + i) * 6 * s + t * 8 * s, cy - t * 34 * s),
        (5.5 + t * 6.5) * s,
        asap,
      );
    }
  }

  /// **T05 Pulau Semangka (Siang Kebun Segar):**
  /// Pondok kebun berpagar kayu + lumbung kecil, pohon buah rimbun,
  /// semak & sulur semangka, buah utuh & irisan.
  static void _lukisStatisT05PulauSemangka(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    final lanskap = ElemenLatarBersama.adalahLanskap(w, h);

    ElemenLatarBersama.lukisMatahariSurya(
      canvas,
      Offset(w * 0.82 + px * 0.35, h * 0.12),
      44 * s,
      adaSinar: true,
    );
    ElemenLatarBersama.lukisBukitLatar(
      canvas,
      w,
      h,
      0.66,
      0.11,
      const Color(0xFF6CC76A),
      px * 0.3,
      warnaBawah: const Color(0xFF4AA855),
      puncakKiri: 0.20,
      puncakKanan: 0.80,
    );
    ElemenLatarBersama.lukisDaratanBawah(
      canvas,
      w,
      h,
      0.80,
      const Color(0xFF81DB6E),
      const Color(0xFF4CA453),
      garisTepi: const Color(0x88E2FFB8),
    );

    // Bingkai kiri: pohon buah rimbun + pondok kebun + pagar kayu.
    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * 0.04 + px * 0.35, h * 0.82),
      (lanskap ? 168 : 130) * s,
      warnaDaunUtama: const Color(0xFF47A95A),
      warnaDaunTerang: const Color(0xFF7FD978),
      warnaDaunGelap: const Color(0xFF2F7E44),
      warnaBunga: const Color(0xFFFF686B),
      miring: 0.45,
    );
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.15 : 0.18) + px * 0.45, h * 0.82),
      (lanskap ? 0.92 : 0.72) * s,
      warnaDinding: const Color(0xFFFFF4DC),
      warnaDindingGelap: const Color(0xFFE7D3B2),
      warnaAtap: const Color(0xFFD65159),
      warnaAtapTerang: const Color(0xFFEF7479),
      warnaJendela: const Color(0xFFFFE585),
    );
    _lukisPagarKayuKebun(
      canvas,
      Offset(w * (lanskap ? 0.23 : 0.28), h * 0.83),
      56 * s,
      s,
    );

    // Bingkai kanan: lumbung kecil merah-kayu + pohon buah.
    ElemenLatarBersama.lukisPohonRimbun(
      canvas,
      Offset(w * 0.96 + px * 0.35, h * 0.82),
      (lanskap ? 164 : 128) * s,
      warnaDaunUtama: const Color(0xFF47A95A),
      warnaDaunTerang: const Color(0xFF7FD978),
      warnaDaunGelap: const Color(0xFF2F7E44),
      warnaBunga: const Color(0xFFFFD15C),
      miring: -0.45,
    );
    ElemenLatarBersama.lukisGubukKayu(
      canvas,
      Offset(w * (lanskap ? 0.85 : 0.81) + px * 0.45, h * 0.82),
      (lanskap ? 0.82 : 0.64) * s,
      warnaDinding: const Color(0xFFD96459),
      warnaDindingGelap: const Color(0xFFB34942),
      warnaAtap: const Color(0xFF7B4A2D),
      warnaAtapTerang: const Color(0xFF9F6540),
      warnaJendela: const Color(0xFFFFEE9E),
    );

    // Semak & sulur semangka + buah utuh & irisan di bingkai bawah.
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.06, h * 0.91),
      28 * s,
      const Color(0xFF3E9E52),
      const Color(0xFF71CE72),
      warnaBunga: const [Color(0xFFFFE066)],
    );
    ElemenLatarBersama.lukisSemakBerbunga(
      canvas,
      Offset(w * 0.94, h * 0.91),
      28 * s,
      const Color(0xFF3E9E52),
      const Color(0xFF71CE72),
      warnaBunga: const [Color(0xFFFFE066)],
    );
    _lukisSemangkaLatar(canvas, Offset(w * 0.14, h * 0.91), 28 * s);
    _lukisIrisanSemangkaLatar(canvas, Offset(w * 0.25, h * 0.94), 22 * s);
    _lukisSemangkaLatar(canvas, Offset(w * 0.85, h * 0.91), 30 * s);
    _lukisIrisanSemangkaLatar(canvas, Offset(w * 0.74, h * 0.94), 20 * s);
  }

  static void _lukisPagarKayuKebun(
    Canvas canvas,
    Offset awal,
    double lebar,
    double s,
  ) {
    final cat = Paint()..color = const Color(0xFFD7A870);
    final palang = Paint()..color = const Color(0xFFB8844D);
    canvas.drawRect(
      Rect.fromLTWH(awal.dx, awal.dy - 14 * s, lebar, 3.5 * s),
      palang,
    );
    canvas.drawRect(
      Rect.fromLTWH(awal.dx, awal.dy - 7 * s, lebar, 3.5 * s),
      palang,
    );
    for (var x = 0.0; x <= lebar; x += 14 * s) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(awal.dx + x, awal.dy - 20 * s, 5.5 * s, 22 * s),
          Radius.circular(2 * s),
        ),
        cat,
      );
    }
  }

  static void _lukisAmbientT05PulauSemangka(
    Canvas canvas,
    double w,
    double h,
    double fase,
    double px,
  ) {
    final s = ElemenLatarBersama.skalaAdaptif(w, h);
    ElemenLatarBersama.lukisAwanMelayang(canvas, w, h, fase, px);
    // 3 lebah kecil terbang di tepi kebun.
    for (var i = 0; i < 3; i++) {
      final bx = w * (0.16 + i * 0.34) + math.sin(fase * 1.8 + i * 2.0) * 20;
      final by = h * (0.28 + (i % 2) * 0.22) + math.cos(fase * 2.4 + i) * 10;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(bx - 3 * s, by - 4 * s),
          width: 6 * s,
          height: 4 * s,
        ),
        Paint()..color = const Color(0xCCFFFFFF),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(bx, by),
          width: 10 * s,
          height: 6.5 * s,
        ),
        Paint()..color = const Color(0xFFFFD447),
      );
      canvas.drawLine(
        Offset(bx, by - 3 * s),
        Offset(bx, by + 3 * s),
        Paint()
          ..color = const Color(0xFF3E2D1C)
          ..strokeWidth = 2.0 * s,
      );
    }
  }

  // ---- Helper bersama Wilayah Teluk Pagi ----

  static void _lukisBatangPalemStatis(
    Canvas canvas,
    Offset dasar,
    double tinggi, {
    required bool keKanan,
    double tebal = 14,
  }) {
    final arah = keKanan ? 1.0 : -1.0;
    final pucuk = Offset(dasar.dx + arah * tinggi * 0.24, dasar.dy - tinggi);
    final batang = Path()
      ..moveTo(dasar.dx, dasar.dy)
      ..quadraticBezierTo(
        dasar.dx + arah * tinggi * 0.04,
        dasar.dy - tinggi * 0.55,
        pucuk.dx,
        pucuk.dy,
      );
    canvas.drawPath(
      batang,
      Paint()
        ..color = const Color(0xFF8C5332)
        ..style = PaintingStyle.stroke
        ..strokeWidth = tebal
        ..strokeCap = StrokeCap.round,
    );
    final kelapa = Paint()..color = const Color(0xFF6B3E22);
    canvas.drawCircle(pucuk.translate(arah * 6, 10), 7.5, kelapa);
    canvas.drawCircle(pucuk.translate(-arah * 5, 12), 7.0, kelapa);
  }

  static void _lukisDaunPalemGoyang(
    Canvas canvas,
    Offset dasar,
    double tinggi,
    double fase, {
    required bool keKanan,
    double skala = 1.0,
  }) {
    final arah = keKanan ? 1.0 : -1.0;
    final pucuk = Offset(dasar.dx + arah * tinggi * 0.24, dasar.dy - tinggi);
    final daun = Paint()..color = const Color(0xFF3FA04C);
    for (final s in const [-2.5, -1.8, -1.1, -0.3, 0.4, 1.0]) {
      canvas.save();
      canvas.translate(pucuk.dx, pucuk.dy);
      canvas.rotate(s + math.sin(fase + s) * 0.045);
      canvas.drawOval(Rect.fromLTWH(0, -9 * skala, 58 * skala, 18 * skala), daun);
      canvas.restore();
    }
  }

  static void _lukisPelangiBesar(
    Canvas canvas,
    double w,
    double h,
    double px,
  ) {
    final rect = Rect.fromCenter(
      center: Offset(w * 0.5 + px * 0.5, h * 0.68),
      width: math.min(w * 1.15, 760),
      height: h * 0.92,
    );
    const warna = [
      Color(0x66FF6B6B),
      Color(0x66FFB443),
      Color(0x66FFE65B),
      Color(0x665AD47A),
      Color(0x665AC2FF),
    ];
    for (var i = 0; i < warna.length; i++) {
      canvas.drawArc(
        rect.deflate(i * 14.0),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = warna[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14.5,
      );
    }
  }

  static void _lukisPadangBunga(Canvas canvas, double w, double h) {
    const palet = [
      Color(0xFFFF6E87),
      Color(0xFFFFD147),
      Color(0xFFFFFFFF),
      Color(0xFFFF9B54),
      Color(0xFFB388FF),
    ];
    for (var i = 0; i < 12; i++) {
      final bx = w * (0.06 + i * 0.082);
      final by = h * (0.87 + (i % 3) * 0.032);
      final cat = Paint()..color = palet[i % palet.length];
      for (var k = 0; k < 4; k++) {
        final a = k * math.pi / 2;
        canvas.drawCircle(
          Offset(bx + math.cos(a) * 4.5, by + math.sin(a) * 4.5),
          3.8,
          cat,
        );
      }
      canvas.drawCircle(
        Offset(bx, by),
        2.8,
        Paint()..color = const Color(0xFFFFF5B8),
      );
    }
  }

  static void _lukisPitaKabut(
    Canvas canvas,
    double w,
    double h,
    double fase,
  ) {
    final cat = Paint()..color = Colors.white.withValues(alpha: 0.30);
    for (var i = 0; i < 3; i++) {
      final dx = math.sin(fase * 0.8 + i * 1.4) * 26;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(
              w * (0.25 + i * 0.26) + dx,
              h * (0.74 + (i % 2) * 0.07),
            ),
            width: w * 0.42,
            height: 24,
          ),
          const Radius.circular(16),
        ),
        cat,
      );
    }
  }

  static void _lukisSemangkaLatar(Canvas canvas, Offset p, double r) {
    canvas.drawCircle(p, r, Paint()..color = const Color(0xFF2D7D3C));
    for (var dx = -r * 0.45; dx <= r * 0.45; dx += r * 0.45) {
      canvas.drawArc(
        Rect.fromCenter(
          center: p.translate(dx * 0.3, 0),
          width: r * 0.9,
          height: r * 1.85,
        ),
        -1.2,
        2.4,
        false,
        Paint()
          ..color = const Color(0xFF6CD96E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0,
      );
    }
  }

  static void _lukisIrisanSemangkaLatar(Canvas canvas, Offset p, double r) {
    canvas.drawArc(
      Rect.fromCircle(center: p, radius: r),
      0,
      math.pi,
      true,
      Paint()..color = const Color(0xFF338A42),
    );
    canvas.drawArc(
      Rect.fromCircle(center: p, radius: r * 0.82),
      0,
      math.pi,
      true,
      Paint()..color = const Color(0xFFEF5D66),
    );
  }
}
