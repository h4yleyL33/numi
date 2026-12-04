import 'package:flutter/material.dart';

import '../latar_samudra_hidup.dart';
import 'elemen_latar_bersama.dart';
import 'latar_lautan_bintang.dart';
import 'latar_selat_ramai.dart';
import 'latar_teluk_pagi.dart';

/// Palet gradasi langit 12 `Pulau` (`T01`–`T12`) & samudra umum 3 `Wilayah`.
({List<Color> warna, List<double> stops}) paletLangitPulau(
  WilayahSamudra wilayah,
  String? topikId,
) {
  return switch (topikId) {
    // T01 Pulau Kerikil: fajar pirus–emas hangat cerah
    'T01' => (
      warna: const [
        Color(0xFF83D9F0),
        Color(0xFFC9F2FB),
        Color(0xFFFFEFC9),
        Color(0xFFFCD28A),
      ],
      stops: const [0.0, 0.36, 0.66, 1.0],
    ),
    // T02 Pulau Kelapa: langit tropis biru-krem cerah
    'T02' => (
      warna: const [Color(0xFF9BE7F5), Color(0xFFE7FAEA), Color(0xFFF5DB92)],
      stops: const [0.0, 0.56, 1.0],
    ),
    // T03 Pulau Pelangi: langit biru pastel lembut pasca hujan
    'T03' => (
      warna: const [Color(0xFFA9E4FF), Color(0xFFE8FAFF), Color(0xFFD6F5C4)],
      stops: const [0.0, 0.56, 1.0],
    ),
    // T04 Pulau Kabut: langit sejuk perak-toska berkabut
    'T04' => (
      warna: const [Color(0xFF94C5D4), Color(0xFFD2EBF0), Color(0xFFAED5CE)],
      stops: const [0.0, 0.56, 1.0],
    ),
    // T05 Pulau Semangka: langit kebun cerah kuning-hijau segar
    'T05' => (
      warna: const [Color(0xFFB7EEFF), Color(0xFFFFF8D6), Color(0xFFCFF0A8)],
      stops: const [0.0, 0.56, 1.0],
    ),
    // T06 Pulau Karang: langit tropis koral & toska cerah
    'T06' => (
      warna: const [Color(0xFF8BE2ED), Color(0xFFFFECD2), Color(0xFF7ADBE3)],
      stops: const [0.0, 0.56, 1.0],
    ),
    // T07 Pulau Kupu-kupu: siang taman pastel biru-lavender-persik
    'T07' => (
      warna: const [
        Color(0xFFB7E4FF),
        Color(0xFFE2D3FF),
        Color(0xFFFFE6F3),
        Color(0xFFFFF4DC),
      ],
      stops: const [0.0, 0.36, 0.70, 1.0],
    ),
    // T08 Pulau Pasar Apung: langit sore hangat di atas kanal
    'T08' => (
      warna: const [Color(0xFFA0DFED), Color(0xFFFFECC4), Color(0xFF6BC9D4)],
      stops: const [0.0, 0.56, 1.0],
    ),
    // T09 Pulau Kue: langit manis krem-stroberi pastel
    'T09' => (
      warna: const [Color(0xFFFFD8E6), Color(0xFFFFF5E1), Color(0xFFFFE3EC)],
      stops: const [0.0, 0.56, 1.0],
    ),
    // T10 Pulau Pelabuhan: senja emas lembut di tepi dermaga
    'T10' => (
      warna: const [Color(0xFF4F7FA8), Color(0xFFF5C79B), Color(0xFF5D99B5)],
      stops: const [0.0, 0.56, 1.0],
    ),
    // T11 Pulau Roti: senja keemasan ladang gandum hangat
    'T11' => (
      warna: const [Color(0xFF89C5E6), Color(0xFFFFDF9E), Color(0xFFF3C669)],
      stops: const [0.0, 0.56, 1.0],
    ),
    // T12 Pulau Mercusuar: malam aurora berbintang Lautan Bintang
    'T12' => (
      warna: const [
        Color(0xFF0A1736),
        Color(0xFF142B57),
        Color(0xFF1F4475),
        Color(0xFF2B5B89),
      ],
      stops: const [0.0, 0.36, 0.70, 1.0],
    ),
    // Default samudra (tanpa topikId)
    _ => switch (wilayah) {
      WilayahSamudra.telukPagi => (
        warna: const [Color(0xFFCFF7FA), Color(0xFF7CD9E0), Color(0xFF4BBAC6)],
        stops: const [0.0, 0.56, 1.0],
      ),
      WilayahSamudra.selatRamai => (
        warna: const [Color(0xFFBEEEF7), Color(0xFF56B7CE), Color(0xFF318CAC)],
        stops: const [0.0, 0.56, 1.0],
      ),
      WilayahSamudra.lautanBintang => (
        warna: const [Color(0xFF1A355F), Color(0xFF285889), Color(0xFF37769F)],
        stops: const [0.0, 0.56, 1.0],
      ),
    },
  };
}

/// Dispatcher lapisan **statis** 12 `Pulau` (surya/bulan/aurora, bukit,
/// perairan, daratan, rumah/bangunan, pohon, semak, dan landmark).
///
/// Duduk di dalam `RepaintBoundary` tersendiri di luar `AnimatedBuilder`
/// sehingga tidak pernah dilukis ulang (0×/detik) saat lapisan ambient melaju.
class PelukisLatarStatisPulau extends CustomPainter {
  const PelukisLatarStatisPulau({
    required this.wilayah,
    required this.topikId,
    required this.parallaxX,
    required this.mercusuarMenyala,
  });

  final WilayahSamudra wilayah;
  final String? topikId;
  final double parallaxX;
  final bool mercusuarMenyala;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (topikId == null) {
      if (wilayah == WilayahSamudra.lautanBintang) {
        ElemenLatarBersama.lukisGarisRasiStatis(canvas, w, h, parallaxX * 10);
      } else {
        ElemenLatarBersama.lukisMatahariSurya(
          canvas,
          Offset(w * 0.84 + parallaxX * 4.8, h * 0.11),
          42,
          warnaHalo: const Color(0x66FFE299),
        );
      }
      return;
    }

    final id = topikId!;
    final px = parallaxX * 12;

    switch (wilayahDariTopikId(id)) {
      case WilayahSamudra.telukPagi:
        LatarTelukPagi.lukisStatis(
          canvas,
          w,
          h,
          id,
          px,
          mercusuarMenyala: mercusuarMenyala,
        );
      case WilayahSamudra.selatRamai:
        LatarSelatRamai.lukisStatis(canvas, w, h, id, px);
      case WilayahSamudra.lautanBintang:
        LatarLautanBintang.lukisStatis(canvas, w, h, id, px);
    }
  }

  @override
  bool shouldRepaint(covariant PelukisLatarStatisPulau old) =>
      old.wilayah != wilayah ||
      old.topikId != topikId ||
      old.parallaxX != parallaxX ||
      old.mercusuarMenyala != mercusuarMenyala;
}

/// Dispatcher lapisan **animasi ambient tipis** di atas [PelukisLatarStatisPulau]
/// (awan melayang, camar/kupu-kupu/kelopak, bintang berkedip, sorot `Mercusuar`,
/// riak air, `Pijar`, dan riak sentuh).
class PelukisLapisanAmbientPulau extends CustomPainter {
  const PelukisLapisanAmbientPulau({
    required this.fase,
    required this.wilayah,
    required this.topikId,
    required this.parallaxX,
    required this.mercusuarMenyala,
    required this.intensitasPijar,
    required this.tapRipple,
    required this.rippleProgress,
  });

  final double fase;
  final WilayahSamudra wilayah;
  final String? topikId;
  final double parallaxX;
  final bool mercusuarMenyala;
  final double intensitasPijar;
  final Offset? tapRipple;
  final double rippleProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final px = parallaxX * 12;

    if (topikId == null) {
      if (wilayah == WilayahSamudra.lautanBintang) {
        ElemenLatarBersama.lukisBintangBerkedip(
          canvas,
          w,
          h,
          fase,
          parallaxX * 10,
        );
      } else {
        ElemenLatarBersama.lukisAwanMelayang(canvas, w, h, fase, px);
      }
      ElemenLatarBersama.lukisOmbakSamudra(
        canvas,
        size,
        fase,
        parallaxX,
        gelap: wilayah == WilayahSamudra.lautanBintang,
      );
    } else {
      final id = topikId!;
      switch (wilayahDariTopikId(id)) {
        case WilayahSamudra.telukPagi:
          LatarTelukPagi.lukisAmbient(
            canvas,
            w,
            h,
            id,
            fase,
            px,
            mercusuarMenyala: mercusuarMenyala,
          );
        case WilayahSamudra.selatRamai:
          LatarSelatRamai.lukisAmbient(canvas, w, h, id, fase, px);
        case WilayahSamudra.lautanBintang:
          LatarLautanBintang.lukisAmbient(canvas, w, h, id, fase, px);
      }
    }

    ElemenLatarBersama.lukisPijar(
      canvas,
      w,
      h,
      fase,
      intensitasPijar,
      jumlah: topikId == 'T12' ? 9 : 7,
    );

    if (tapRipple != null) {
      final p = Curves.easeOutCubic.transform(rippleProgress.clamp(0.0, 1.0));
      final alpha = (1.0 - p) * 0.55;
      canvas.drawCircle(
        tapRipple!,
        10 + p * 34,
        Paint()
          ..color = const Color(0xFFFFFDF5).withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 * (1.0 - p * 0.6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant PelukisLapisanAmbientPulau old) =>
      old.fase != fase ||
      old.wilayah != wilayah ||
      old.topikId != topikId ||
      old.parallaxX != parallaxX ||
      old.mercusuarMenyala != mercusuarMenyala ||
      old.intensitasPijar != intensitasPijar ||
      old.tapRipple != tapRipple ||
      old.rippleProgress != rippleProgress;
}
