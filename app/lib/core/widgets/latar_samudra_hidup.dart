import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tiga `Wilayah` atmosferik di `Samudra Angka`.
enum WilayahSamudra {
  /// `T01`–`T05`: Teluk Pagi hangat & cerah.
  telukPagi,

  /// `T06`–`T09`: Selat Ramai cerah & semarak.
  selatRamai,

  /// `T10`–`T12`: Lautan Bintang senja menuju malam berbintang.
  lautanBintang,
}

/// Menurunkan `Wilayah` dari `topikId` (`T01`–`T12`).
WilayahSamudra wilayahDariTopikId(String? topikId) {
  final id = topikId?.toUpperCase();
  return switch (id) {
    'T06' || 'T07' || 'T08' || 'T09' => WilayahSamudra.selatRamai,
    'T10' || 'T11' || 'T12' => WilayahSamudra.lautanBintang,
    _ => WilayahSamudra.telukPagi,
  };
}

/// Latar 2.5D ber-animasi untuk `Samudra Angka` dan **12 suasana daratan khas
/// tiap `Pulau`** (`T01`–`T12`).
///
/// - Bila `topikId == null`: menampilkan samudra tenang (untuk `Splash`,
///   `Onboarding`, `Lemari Petualang`, dan `Progres`).
/// - Bila `topikId != null`: menampilkan suasana penuh daratan, langit, dan
///   landmark khas pulau tempat anak sedang berpetualang (pantai kerikil, kebun
///   kelapa, bukit pelangi, lembah kabut pinus, kebun semangka, laguna karang,
///   padang kupu-kupu, kanal pasar apung, bukit kue pastel, dermaga pelabuhan,
///   ladang gandum kincir angin, atau tebing Mercusuar Agung).
class LatarSamudraHidup extends StatefulWidget {
  const LatarSamudraHidup({
    super.key,
    required this.child,
    this.topikId,
    this.ilustrasi,
    this.scrimKontras = false,
    this.mercusuarMenyala = false,
    this.animasiAktif = true,
    this.intensitasPijar = 0.78,
  });

  final Widget child;
  final String? topikId;
  final String? ilustrasi;
  final bool scrimKontras;
  final bool mercusuarMenyala;
  final bool animasiAktif;
  final double intensitasPijar;

  @override
  State<LatarSamudraHidup> createState() => _LatarSamudraHidupState();
}

class _LatarSamudraHidupState extends State<LatarSamudraHidup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );
  bool _animasiBerjalan = false;
  double _parallaxX = 0.0;
  Offset? _tapRipple;
  double _rippleProgress = 1.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selaraskanAnimasi();
  }

  @override
  void didUpdateWidget(covariant LatarSamudraHidup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animasiAktif != widget.animasiAktif) {
      _selaraskanAnimasi();
    }
  }

  void _selaraskanAnimasi() {
    final aktif =
        widget.animasiAktif && !MediaQuery.disableAnimationsOf(context);
    if (aktif == _animasiBerjalan) return;
    _animasiBerjalan = aktif;
    if (aktif) {
      _loop.repeat();
    } else {
      _loop.stop();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  void _catatSentuhan(PointerDownEvent e, Size ukuran) {
    if (!_animasiBerjalan || ukuran.width <= 0) return;
    final normX = ((e.localPosition.dx / ukuran.width) * 2.0 - 1.0).clamp(
      -1.0,
      1.0,
    );
    setState(() {
      _parallaxX = normX;
      _tapRipple = e.localPosition;
      _rippleProgress = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final topik = widget.topikId?.toUpperCase();
    final wilayah = wilayahDariTopikId(topik);

    return LayoutBuilder(
      builder: (context, batas) {
        final ukuran = Size(
          batas.hasBoundedWidth ? batas.maxWidth : 400,
          batas.hasBoundedHeight ? batas.maxHeight : 800,
        );
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) => _catatSentuhan(e, ukuran),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Lapisan 1 (STATIS, ter-cache di RepaintBoundary tersendiri: 0 repaint/detik!).
              Positioned.fill(
                child: RepaintBoundary(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _LangitLatar(wilayah: wilayah, topikId: topik),
                      ExcludeSemantics(
                        child: CustomPaint(
                          isComplex: true,
                          painter: PelukisLatarStatisPulau(
                            wilayah: wilayah,
                            topikId: topik,
                            parallaxX: _parallaxX,
                            mercusuarMenyala: widget.mercusuarMenyala,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Lapisan 2 (ANIMASI AMBIENT RINGAN: awan, Pijar, riak, gerak khas tipis).
              Positioned.fill(
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _loop,
                        builder: (context, _) {
                          if (_rippleProgress < 1.0) {
                            _rippleProgress = (_rippleProgress + 0.035).clamp(
                              0.0,
                              1.0,
                            );
                          }
                          return CustomPaint(
                            painter: PelukisLapisanAmbientPulau(
                              fase: _loop.value * 2 * math.pi,
                              wilayah: wilayah,
                              topikId: topik,
                              parallaxX: _parallaxX,
                              mercusuarMenyala: widget.mercusuarMenyala,
                              intensitasPijar: widget.intensitasPijar,
                              tapRipple: _rippleProgress < 1.0
                                  ? _tapRipple
                                  : null,
                              rippleProgress: _rippleProgress,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              // Scrim lembut hanya di zona tengah konten (agar langit, tepi
              // daratan, dan landmark khas pulau tetap terlihat jelas!).
              if (widget.scrimKontras)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.center,
                          radius: 0.92,
                          colors: topik == 'T12'
                              ? [
                                  NumiWarna.krem.withValues(alpha: 0.78),
                                  NumiWarna.krem.withValues(alpha: 0.52),
                                  NumiWarna.krem.withValues(alpha: 0.16),
                                ]
                              : [
                                  NumiWarna.krem.withValues(alpha: 0.68),
                                  NumiWarna.krem.withValues(alpha: 0.36),
                                  NumiWarna.krem.withValues(alpha: 0.06),
                                ],
                          stops: const [0.0, 0.58, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
              widget.child,
            ],
          ),
        );
      },
    );
  }
}

class _LangitLatar extends StatelessWidget {
  const _LangitLatar({required this.wilayah, required this.topikId});

  final WilayahSamudra wilayah;
  final String? topikId;

  @override
  Widget build(BuildContext context) {
    final warna = switch (topikId) {
      // T01 Pulau Kerikil: langit pantai pagi cerah hangat
      'T01' => const [Color(0xFFBFF0FA), Color(0xFFFFF2D1), Color(0xFFF6D98E)],
      // T02 Pulau Kelapa: langit tropis biru-krem cerah
      'T02' => const [Color(0xFF9BE7F5), Color(0xFFE7FAEA), Color(0xFFF5DB92)],
      // T03 Pulau Pelangi: langit biru pastel lembut pasca hujan
      'T03' => const [Color(0xFFA9E4FF), Color(0xFFE8FAFF), Color(0xFFD6F5C4)],
      // T04 Pulau Kabut: langit sejuk perak-toska berkabut
      'T04' => const [Color(0xFF94C5D4), Color(0xFFD2EBF0), Color(0xFFAED5CE)],
      // T05 Pulau Semangka: langit kebun cerah kuning-hijau segar
      'T05' => const [Color(0xFFB7EEFF), Color(0xFFFFF8D6), Color(0xFFCFF0A8)],
      // T06 Pulau Karang: langit tropis koral & toska cerah
      'T06' => const [Color(0xFF8BE2ED), Color(0xFFFFECD2), Color(0xFF7ADBE3)],
      // T07 Pulau Kupu-kupu: langit taman bunga pastel lavender-persik
      'T07' => const [Color(0xFFD9C7FA), Color(0xFFFFE4F1), Color(0xFFF7D5EA)],
      // T08 Pulau Pasar Apung: langit sore hangat di atas kanal
      'T08' => const [Color(0xFFA0DFED), Color(0xFFFFECC4), Color(0xFF6BC9D4)],
      // T09 Pulau Kue: langit manis krem-stroberi pastel
      'T09' => const [Color(0xFFFFD8E6), Color(0xFFFFF5E1), Color(0xFFFFE3EC)],
      // T10 Pulau Pelabuhan: senja emas lembut di tepi dermaga
      'T10' => const [Color(0xFF4F7FA8), Color(0xFFF5C79B), Color(0xFF5D99B5)],
      // T11 Pulau Roti: senja keemasan ladang gandum hangat
      'T11' => const [Color(0xFF89C5E6), Color(0xFFFFDF9E), Color(0xFFF3C669)],
      // T12 Pulau Mercusuar: malam berbintang Lautan Bintang
      'T12' => const [Color(0xFF15294D), Color(0xFF234A78), Color(0xFF346796)],
      // Default samudra (tanpa topikId)
      _ => switch (wilayah) {
        WilayahSamudra.telukPagi => const [
          Color(0xFFCFF7FA),
          Color(0xFF7CD9E0),
          Color(0xFF4BBAC6),
        ],
        WilayahSamudra.selatRamai => const [
          Color(0xFFBEEEF7),
          Color(0xFF56B7CE),
          Color(0xFF318CAC),
        ],
        WilayahSamudra.lautanBintang => const [
          Color(0xFF1A355F),
          Color(0xFF285889),
          Color(0xFF37769F),
        ],
      },
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: warna,
          stops: const [0.0, 0.56, 1.0],
        ),
      ),
    );
  }
}

/// Melukis seluruh elemen **statis** suasana 12 `Pulau` (surya/rasi bintang,
/// bukit, pita air, daratan, pohon, bangunan, dan mercusuar statis).
///
/// Duduk di dalam `RepaintBoundary` tersendiri di luar `AnimatedBuilder`
/// sehingga tidak pernah dilukis ulang (0×/detik) saat lapisan ambient beranimasi.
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
        _lukisGarisRasiStatis(canvas, w, h, parallaxX * 10);
      } else {
        _lukisMatahariStatis(canvas, w, h, parallaxX * 12, const Color(0x66FFE299));
      }
      return;
    }

    final id = topikId!;
    final px = parallaxX * 12;

    if (id == 'T12') {
      _lukisGarisRasiStatis(canvas, w, h, px);
    } else {
      _lukisMatahariStatis(
        canvas,
        w,
        h,
        px,
        id == 'T10' || id == 'T11'
            ? const Color(0x99FFBE6B)
            : const Color(0x88FFE699),
      );
    }

    switch (id) {
      case 'T01':
        _lukisBukitLatar(canvas, w, h, 0.72, 0.08, const Color(0xFF7FC9A8), px * 0.4);
        _lukisPitaAir(canvas, w, h, 0.76, const Color(0xFF4EC2CE));
        _lukisDaratanBawah(canvas, w, h, 0.80, const Color(0xFFF5D88B), const Color(0xFFE7C26E));
        _lukisMenaraMercusuarStatis(canvas, Offset(w * 0.86 + px * 0.5, h * 0.72), 0.75, menyala: mercusuarMenyala);
        _lukisKerikilLatar(canvas, Offset(w * 0.12, h * 0.90), 34, const Color(0xFFD6A472));
        _lukisKerikilLatar(canvas, Offset(w * 0.21, h * 0.93), 24, const Color(0xFF9CB4C2));
        _lukisKerikilLatar(canvas, Offset(w * 0.84, h * 0.91), 38, const Color(0xFFE39A7E));
        _lukisKerikilLatar(canvas, Offset(w * 0.75, h * 0.94), 22, const Color(0xFFC7B28E));

      case 'T02':
        _lukisPitaAir(canvas, w, h, 0.74, const Color(0xFF53C9D4));
        _lukisBukitLatar(canvas, w, h, 0.78, 0.10, const Color(0xFF76C95E), px * 0.4);
        _lukisDaratanBawah(canvas, w, h, 0.84, const Color(0xFFF4D688), const Color(0xFF8CD668));
        _lukisBatangPalemStatis(canvas, Offset(w * 0.04, h * 0.96), h * 0.52, keKanan: true);
        _lukisBatangPalemStatis(canvas, Offset(w * 0.96, h * 0.96), h * 0.48, keKanan: false);

      case 'T03':
        _lukisPelangiBesar(canvas, w, h, px);
        _lukisBukitLatar(canvas, w, h, 0.74, 0.12, const Color(0xFF72CA6E), px * 0.35);
        _lukisDaratanBawah(canvas, w, h, 0.82, const Color(0xFF8EE06C), const Color(0xFF63BD59));
        _lukisPadangBunga(canvas, w, h);

      case 'T04':
        _lukisBukitLatar(canvas, w, h, 0.66, 0.14, const Color(0xFF739EAA), px * 0.3);
        _lukisBukitLatar(canvas, w, h, 0.74, 0.12, const Color(0xFF53868F), px * 0.55);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.80 + px * 0.5, h * 0.58, 28, h * 0.28),
            const Radius.circular(12),
          ),
          Paint()..color = const Color(0xAA7BEFFF),
        );
        _lukisDaratanBawah(canvas, w, h, 0.82, const Color(0xFF4F967B), const Color(0xFF3A7B67));
        _lukisDeretPinusLatar(canvas, w, h, 0.82);

      case 'T05':
        _lukisBukitLatar(canvas, w, h, 0.74, 0.13, const Color(0xFF59B35C), px * 0.4);
        _lukisDaratanBawah(canvas, w, h, 0.81, const Color(0xFF77D469), const Color(0xFF4CA453));
        _lukisSemangkaLatar(canvas, Offset(w * 0.14, h * 0.90), 34);
        _lukisSemangkaLatar(canvas, Offset(w * 0.86, h * 0.89), 38);
        _lukisIrisanSemangkaLatar(canvas, Offset(w * 0.28, h * 0.93), 26);

      case 'T06':
        _lukisPitaAir(canvas, w, h, 0.70, const Color(0xFF4FD0DF));
        _lukisDaratanBawah(canvas, w, h, 0.82, const Color(0xFFF6D59B), const Color(0xFF55D4E0));
        _lukisKarangTepi(canvas, Offset(w * 0.08, h * 0.94), 56, const Color(0xFFFF7A6B));
        _lukisKarangTepi(canvas, Offset(w * 0.18, h * 0.96), 40, const Color(0xFFFFB94D));
        _lukisKarangTepi(canvas, Offset(w * 0.91, h * 0.94), 60, const Color(0xFFB379EA));
        _lukisKarangTepi(canvas, Offset(w * 0.80, h * 0.96), 38, const Color(0xFFFF8899));

      case 'T07':
        _lukisBukitLatar(canvas, w, h, 0.74, 0.12, const Color(0xFFDC9CE0), px * 0.4);
        _lukisDaratanBawah(canvas, w, h, 0.82, const Color(0xFFF6B4DF), const Color(0xFFE393CC));
        _lukisPohonBungaTepi(canvas, Offset(w * 0.06, h * 0.92), 62, const Color(0xFFFF7FB9));
        _lukisPohonBungaTepi(canvas, Offset(w * 0.94, h * 0.92), 66, const Color(0xFFBC89F7));

      case 'T08':
        _lukisBukitLatar(canvas, w, h, 0.72, 0.09, const Color(0xFF6FB57C), px * 0.35);
        _lukisPitaAir(canvas, w, h, 0.75, const Color(0xFF47B7C9));
        _lukisKanopiPasarTepi(canvas, Offset(w * 0.02, h * 0.78), const Color(0xFFE95C4B), keKanan: true);
        _lukisKanopiPasarTepi(canvas, Offset(w * 0.98, h * 0.78), const Color(0xFF3E9ED6), keKanan: false);

      case 'T09':
        _lukisBenderaPestaAtas(canvas, w, h);
        _lukisBukitLatar(canvas, w, h, 0.74, 0.12, const Color(0xFFFFB2C8), px * 0.4);
        _lukisDaratanBawah(canvas, w, h, 0.81, const Color(0xFFFFD994), const Color(0xFFF5B77B));
        _lukisFrostingKrim(canvas, w, h * 0.81);

      case 'T10':
        _lukisPitaAir(canvas, w, h, 0.70, const Color(0xFF3C7C9E));
        _lukisDermagaBawah(canvas, w, h);

      case 'T11':
        _lukisBukitLatar(canvas, w, h, 0.74, 0.12, const Color(0xFFE3B14D), px * 0.35);
        _lukisDaratanBawah(canvas, w, h, 0.82, const Color(0xFFF2C85B), const Color(0xFFD9A33A));
        _lukisMenaraKincirStatis(canvas, Offset(w * 0.14 + px * 0.5, h * 0.79));
        _lukisPondokRotiStatis(canvas, Offset(w * 0.86 + px * 0.4, h * 0.80));

      default:
        _lukisBukitLatar(canvas, w, h, 0.76, 0.13, const Color(0xFF284775), px * 0.4);
        _lukisDaratanBawah(canvas, w, h, 0.84, const Color(0xFF365C8A), const Color(0xFF1F385C));
        _lukisMenaraMercusuarStatis(
          canvas,
          Offset(w * 0.84 + px * 0.4, h * 0.80),
          1.35,
          menyala: true,
        );
    }
  }

  void _lukisMatahariStatis(
    Canvas canvas,
    double w,
    double h,
    double px,
    Color warnaMatahari,
  ) {
    final surya = Offset(w * 0.84 + px * 0.4, h * 0.11);
    canvas.drawCircle(
      surya,
      58,
      Paint()
        ..shader = ui.Gradient.radial(surya, 58, [
          warnaMatahari,
          warnaMatahari.withValues(alpha: 0),
        ]),
    );
  }

  void _lukisGarisRasiStatis(Canvas canvas, double w, double h, double px) {
    final titik = <Offset>[];
    for (var i = 0; i < 6; i++) {
      final sx = w * (((i * 0.173 + 0.05) % 0.92) + 0.04);
      final sy = h * (0.05 + (i % 6) * 0.075);
      titik.add(Offset(sx + px * 0.3, sy));
    }
    final garis = Paint()
      ..color = const Color(0x36FFE6A8)
      ..strokeWidth = 1.1;
    for (var i = 0; i < titik.length - 1; i++) {
      canvas.drawLine(titik[i], titik[i + 1], garis);
    }
  }

  void _lukisBukitLatar(
    Canvas canvas,
    double w,
    double h,
    double rasioY,
    double tinggiRasio,
    Color warna,
    double geserX,
  ) {
    final y = h * rasioY;
    final t = h * tinggiRasio;
    final p = Path()
      ..moveTo(-40, h)
      ..lineTo(-40, y)
      ..quadraticBezierTo(w * 0.24 + geserX, y - t, w * 0.52 + geserX, y)
      ..quadraticBezierTo(w * 0.78 + geserX, y - t * 0.85, w + 40, y + 10)
      ..lineTo(w + 40, h)
      ..close();
    canvas.drawPath(p, Paint()..color = warna);
  }

  void _lukisPitaAir(Canvas canvas, double w, double h, double rasioY, Color warna) {
    canvas.drawRect(
      Rect.fromLTWH(0, h * rasioY, w, h * (1 - rasioY)),
      Paint()..color = warna,
    );
  }

  void _lukisDaratanBawah(
    Canvas canvas,
    double w,
    double h,
    double rasioY,
    Color atas,
    Color bawah,
  ) {
    final y = h * rasioY;
    final p = Path()
      ..moveTo(0, h)
      ..lineTo(0, y + 8)
      ..quadraticBezierTo(w * 0.30, y - 22, w * 0.62, y + 4)
      ..quadraticBezierTo(w * 0.85, y + 18, w, y - 6)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [atas, bawah],
        ).createShader(Rect.fromLTWH(0, y - 24, w, h - y + 24)),
    );
  }

  void _lukisKerikilLatar(Canvas canvas, Offset p, double r, Color warna) {
    canvas.drawOval(
      Rect.fromCenter(center: p, width: r * 1.9, height: r * 1.1),
      Paint()..color = warna,
    );
    canvas.drawOval(
      Rect.fromCenter(center: p.translate(-r * 0.25, -r * 0.18), width: r * 0.9, height: r * 0.45),
      Paint()..color = Color.lerp(warna, Colors.white, 0.35)!,
    );
  }

  void _lukisBatangPalemStatis(
    Canvas canvas,
    Offset dasar,
    double tinggi, {
    required bool keKanan,
  }) {
    final arah = keKanan ? 1.0 : -1.0;
    final pucuk = Offset(dasar.dx + arah * tinggi * 0.26, dasar.dy - tinggi);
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
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );
    final kelapa = Paint()..color = const Color(0xFF6B3E22);
    canvas.drawCircle(pucuk.translate(arah * 6, 10), 8, kelapa);
    canvas.drawCircle(pucuk.translate(-arah * 5, 12), 7.5, kelapa);
  }

  void _lukisPelangiBesar(Canvas canvas, double w, double h, double px) {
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

  void _lukisPadangBunga(Canvas canvas, double w, double h) {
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
        canvas.drawCircle(Offset(bx + math.cos(a) * 5, by + math.sin(a) * 5), 4.2, cat);
      }
      canvas.drawCircle(Offset(bx, by), 3.2, Paint()..color = const Color(0xFFFFF5B8));
    }
  }

  void _lukisDeretPinusLatar(Canvas canvas, double w, double h, double rasioY) {
    final y = h * rasioY;
    final cat = Paint()..color = const Color(0xFF2B6F57);
    for (final rx in [0.07, 0.14, 0.22, 0.78, 0.87, 0.94]) {
      final cx = w * rx;
      final t = Path()
        ..moveTo(cx - 22, y + 18)
        ..lineTo(cx, y - 44)
        ..lineTo(cx + 22, y + 18)
        ..close();
      canvas.drawPath(t, cat);
    }
  }

  void _lukisSemangkaLatar(Canvas canvas, Offset p, double r) {
    canvas.drawCircle(p, r, Paint()..color = const Color(0xFF2D7D3C));
    for (var dx = -r * 0.45; dx <= r * 0.45; dx += r * 0.45) {
      canvas.drawArc(
        Rect.fromCenter(center: p.translate(dx * 0.3, 0), width: r * 0.9, height: r * 1.85),
        -1.2,
        2.4,
        false,
        Paint()
          ..color = const Color(0xFF6CD96E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5,
      );
    }
  }

  void _lukisIrisanSemangkaLatar(Canvas canvas, Offset p, double r) {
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

  void _lukisKarangTepi(Canvas canvas, Offset p, double h, Color warna) {
    final cat = Paint()
      ..color = warna
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(p, p.translate(0, -h), cat);
    canvas.drawLine(p.translate(0, -h * 0.45), p.translate(-h * 0.38, -h * 0.78), cat);
    canvas.drawLine(p.translate(0, -h * 0.55), p.translate(h * 0.36, -h * 0.86), cat);
  }

  void _lukisPohonBungaTepi(Canvas canvas, Offset p, double r, Color warna) {
    canvas.drawRect(
      Rect.fromLTWH(p.dx - 7, p.dy - r * 0.9, 14, r),
      Paint()..color = const Color(0xFF7D4B34),
    );
    canvas.drawCircle(p.translate(0, -r), r * 0.65, Paint()..color = warna);
    canvas.drawCircle(
      p.translate(-r * 0.35, -r * 0.85),
      r * 0.42,
      Paint()..color = Color.lerp(warna, Colors.white, 0.25)!,
    );
    canvas.drawCircle(
      p.translate(r * 0.35, -r * 0.88),
      r * 0.45,
      Paint()..color = warna,
    );
  }

  void _lukisKanopiPasarTepi(
    Canvas canvas,
    Offset p,
    Color warna, {
    required bool keKanan,
  }) {
    final dx = keKanan ? 1.0 : -1.0;
    const lebar = 96.0;
    final x0 = keKanan ? p.dx : p.dx - lebar;
    canvas.drawRect(
      Rect.fromLTWH(x0 + (keKanan ? 68 : 18), p.dy, 8, 90),
      Paint()..color = const Color(0xFF8C5332),
    );
    final atap = Path()
      ..moveTo(x0, p.dy)
      ..lineTo(x0 + lebar, p.dy + (keKanan ? 10 : 0))
      ..lineTo(x0 + lebar - dx * 8, p.dy - 26)
      ..lineTo(x0, p.dy - 26)
      ..close();
    canvas.drawPath(atap, Paint()..color = warna);
    canvas.drawRect(
      Rect.fromLTWH(x0 + 24, p.dy - 24, 18, 28),
      Paint()..color = const Color(0xFFFFF4DC),
    );
  }

  void _lukisBenderaPestaAtas(Canvas canvas, double w, double h) {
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
    const warna = [Color(0xFFFF7AA2), Color(0xFFFFD15C), Color(0xFF7BE0AD), Color(0xFF7AC5FF)];
    for (var i = 1; i <= 8; i++) {
      final t = i / 9;
      final x = w * t;
      final y = h * (0.04 + 4 * t * (1 - t) * 0.04);
      final tri = Path()
        ..moveTo(x - 10, y)
        ..lineTo(x + 10, y)
        ..lineTo(x, y + 18)
        ..close();
      canvas.drawPath(tri, Paint()..color = warna[i % warna.length].withValues(alpha: 0.78));
    }
  }

  void _lukisFrostingKrim(Canvas canvas, double w, double y) {
    final cat = Paint()..color = const Color(0xFFFFFAF0);
    for (var x = 0.0; x <= w + 40; x += 38) {
      canvas.drawCircle(Offset(x, y + 4), 22, cat);
    }
  }

  void _lukisDermagaBawah(Canvas canvas, double w, double h) {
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
  }

  void _lukisMenaraKincirStatis(Canvas canvas, Offset p) {
    final menara = Path()
      ..moveTo(p.dx - 24, p.dy + 34)
      ..lineTo(p.dx - 12, p.dy - 46)
      ..lineTo(p.dx + 12, p.dy - 46)
      ..lineTo(p.dx + 24, p.dy + 34)
      ..close();
    canvas.drawPath(menara, Paint()..color = const Color(0xFFFFF4DC));
    final atap = Path()
      ..moveTo(p.dx - 16, p.dy - 44)
      ..lineTo(p.dx, p.dy - 64)
      ..lineTo(p.dx + 16, p.dy - 44)
      ..close();
    canvas.drawPath(atap, Paint()..color = const Color(0xFFD95B3D));
  }

  void _lukisPondokRotiStatis(Canvas canvas, Offset p) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(p.dx - 28, p.dy - 14, 56, 36),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFFFF3DA),
    );
    final atap = Path()
      ..moveTo(p.dx - 34, p.dy - 12)
      ..lineTo(p.dx, p.dy - 38)
      ..lineTo(p.dx + 34, p.dy - 12)
      ..close();
    canvas.drawPath(atap, Paint()..color = const Color(0xFFC95F38));
  }

  void _lukisMenaraMercusuarStatis(
    Canvas canvas,
    Offset dasar,
    double skala, {
    required bool menyala,
  }) {
    canvas.save();
    canvas.translate(dasar.dx, dasar.dy);
    canvas.scale(skala);
    final badan = Path()
      ..moveTo(-16, 20)
      ..lineTo(-10, -54)
      ..lineTo(10, -54)
      ..lineTo(16, 20)
      ..close();
    canvas.drawPath(badan, Paint()..color = const Color(0xFFFFF8EC));
    canvas.drawRect(
      const Rect.fromLTWH(-12.5, -34, 25, 13),
      Paint()..color = const Color(0xFFE05A47),
    );
    canvas.drawRect(
      const Rect.fromLTWH(-10, -68, 20, 14),
      Paint()..color = menyala ? const Color(0xFFFFE57F) : const Color(0xFF9BB4C2),
    );
    final atap = Path()
      ..moveTo(-14, -68)
      ..lineTo(0, -84)
      ..lineTo(14, -68)
      ..close();
    canvas.drawPath(atap, Paint()..color = const Color(0xFFD94C3D));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PelukisLatarStatisPulau old) =>
      old.wilayah != wilayah ||
      old.topikId != topikId ||
      old.parallaxX != parallaxX ||
      old.mercusuarMenyala != mercusuarMenyala;
}

/// Melukis lapisan **animasi ambient tipis** di atas [PelukisLatarStatisPulau]
/// (awan melayang / bintang berkedip, gerak mikro khas pulau, `Pijar`, dan riak sentuh).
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
        _lukisBintangBerkedip(canvas, w, h, parallaxX * 10);
      } else {
        _lukisAwanMelayang(canvas, w, h, px);
      }
      _lukisOmbakSamudra(canvas, size);
    } else {
      final id = topikId!;
      if (id == 'T12') {
        _lukisBintangBerkedip(canvas, w, h, px);
      } else {
        _lukisAwanMelayang(canvas, w, h, px);
      }
      _lukisGerakKhasPulau(canvas, w, h, id, px);
    }

    _lukisPijar(canvas, w, h);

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

  void _lukisGerakKhasPulau(
    Canvas canvas,
    double w,
    double h,
    String id,
    double px,
  ) {
    switch (id) {
      case 'T01':
        if (mercusuarMenyala) {
          _lukisSorotMercusuar(
            canvas,
            Offset(w * 0.86 + px * 0.5, h * 0.72),
            0.75,
          );
        }
      case 'T02':
        _lukisDaunPalemGoyang(canvas, Offset(w * 0.04, h * 0.96), h * 0.52, keKanan: true);
        _lukisDaunPalemGoyang(canvas, Offset(w * 0.96, h * 0.96), h * 0.48, keKanan: false);
      case 'T04':
        _lukisPitaKabut(canvas, w, h);
      case 'T07':
        _lukisKupuKupuTerbang(canvas, w, h);
      case 'T08':
        _lukisOmbakTipis(canvas, w, h, 0.84, const Color(0xFF339BB0));
        _lukisSampanLatar(canvas, Offset(w * 0.25 + math.sin(fase) * 8, h * 0.90));
        _lukisSampanLatar(canvas, Offset(w * 0.76 - math.sin(fase) * 8, h * 0.92));
      case 'T10':
        _lukisSiluetKapalLatar(canvas, Offset(w * 0.18 + math.sin(fase * 0.6) * 10, h * 0.68), 0.9);
        _lukisSiluetKapalLatar(canvas, Offset(w * 0.82 - math.sin(fase * 0.6) * 8, h * 0.69), 0.75);
      case 'T11':
        _lukisBilahKincirBerputar(canvas, Offset(w * 0.14 + px * 0.5, h * 0.79));
        _lukisAsapPondokRoti(canvas, Offset(w * 0.86 + px * 0.4, h * 0.80));
      case 'T12':
        _lukisSorotMercusuar(
          canvas,
          Offset(w * 0.84 + px * 0.4, h * 0.80),
          1.35,
        );
    }
  }

  void _lukisAwanMelayang(Canvas canvas, double w, double h, double px) {
    final catAwan = Paint()..color = Colors.white.withValues(alpha: 0.62);
    for (var i = 0; i < 3; i++) {
      final cx =
          ((w * (0.14 + i * 0.34) + fase * 6 * (0.6 + i * 0.2) + px) %
              (w + 160)) -
          80;
      final cy = h * (0.09 + (i % 2) * 0.06);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: 92, height: 22),
          const Radius.circular(14),
        ),
        catAwan,
      );
      canvas.drawCircle(Offset(cx - 14, cy - 8), 16, catAwan);
      canvas.drawCircle(Offset(cx + 12, cy - 10), 19, catAwan);
    }
  }

  void _lukisBintangBerkedip(Canvas canvas, double w, double h, double px) {
    final cat = Paint();
    for (var i = 0; i < 24; i++) {
      final sx = w * (((i * 0.173 + 0.05) % 0.92) + 0.04);
      final sy = h * (0.05 + (i % 6) * 0.075);
      final kedip = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(fase * 1.8 + i * 1.1));
      cat.color = Color.fromRGBO(255, 245, 206, 0.9 * kedip);
      canvas.drawCircle(Offset(sx + px * 0.3, sy), 1.5 + (i % 3) * 0.8, cat);
    }
  }

  void _lukisDaunPalemGoyang(
    Canvas canvas,
    Offset dasar,
    double tinggi, {
    required bool keKanan,
  }) {
    final arah = keKanan ? 1.0 : -1.0;
    final pucuk = Offset(dasar.dx + arah * tinggi * 0.26, dasar.dy - tinggi);
    final daun = Paint()..color = const Color(0xFF3FA04C);
    for (final s in const [-2.5, -1.8, -1.1, -0.3, 0.4, 1.0]) {
      canvas.save();
      canvas.translate(pucuk.dx, pucuk.dy);
      canvas.rotate(s + math.sin(fase + s) * 0.04);
      canvas.drawOval(const Rect.fromLTWH(0, -10, 62, 20), daun);
      canvas.restore();
    }
  }

  void _lukisPitaKabut(Canvas canvas, double w, double h) {
    final cat = Paint()..color = Colors.white.withValues(alpha: 0.34);
    for (var i = 0; i < 3; i++) {
      final dx = math.sin(fase * 0.8 + i * 1.4) * 28;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(w * (0.25 + i * 0.26) + dx, h * (0.76 + (i % 2) * 0.07)),
            width: w * 0.44,
            height: 28,
          ),
          const Radius.circular(18),
        ),
        cat,
      );
    }
  }

  void _lukisKupuKupuTerbang(Canvas canvas, double w, double h) {
    const warna = [Color(0xFFFFCE47), Color(0xFF5FE0FF), Color(0xFFFF7EB6)];
    for (var i = 0; i < 4; i++) {
      final bx = w * (0.12 + i * 0.24) + math.sin(fase + i * 1.7) * 20;
      final by = h * (0.20 + (i % 3) * 0.14) + math.cos(fase * 1.5 + i) * 14;
      final kepak = 0.65 + 0.35 * math.sin(fase * 5 + i * 1.3);
      final cat = Paint()..color = warna[i % warna.length].withValues(alpha: 0.85);
      canvas.drawOval(Rect.fromCenter(center: Offset(bx - 8 * kepak, by - 3), width: 14 * kepak, height: 10), cat);
      canvas.drawOval(Rect.fromCenter(center: Offset(bx + 8 * kepak, by - 3), width: 14 * kepak, height: 10), cat);
    }
  }

  void _lukisSampanLatar(Canvas canvas, Offset p) {
    final s = Path()
      ..moveTo(p.dx - 28, p.dy)
      ..quadraticBezierTo(p.dx, p.dy + 16, p.dx + 28, p.dy)
      ..lineTo(p.dx + 22, p.dy - 4)
      ..lineTo(p.dx - 22, p.dy - 4)
      ..close();
    canvas.drawPath(s, Paint()..color = const Color(0xFF9E5D34));
  }

  void _lukisSiluetKapalLatar(Canvas canvas, Offset p, double s) {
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

  void _lukisBilahKincirBerputar(Canvas canvas, Offset p) {
    final poros = Offset(p.dx, p.dy - 36);
    final bilah = Paint()
      ..color = const Color(0xFF8C5332)
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final a = fase * 0.5 + i * math.pi / 2;
      canvas.drawLine(poros, poros.translate(math.cos(a) * 44, math.sin(a) * 44), bilah);
    }
    canvas.drawCircle(poros, 6, Paint()..color = const Color(0xFFFFC95C));
  }

  void _lukisAsapPondokRoti(Canvas canvas, Offset p) {
    final asap = Paint()..color = Colors.white.withValues(alpha: 0.48);
    canvas.drawCircle(p.translate(14, -44 - math.sin(fase) * 4), 7, asap);
    canvas.drawCircle(p.translate(18, -58 - math.cos(fase) * 4), 10, asap);
  }

  void _lukisSorotMercusuar(Canvas canvas, Offset dasar, double skala) {
    canvas.save();
    canvas.translate(dasar.dx, dasar.dy);
    canvas.scale(skala);
    final ayun = math.sin(fase * 1.2) * 0.25;
    canvas.translate(0, -61);
    canvas.rotate(ayun);
    final sorotKiri = Path()
      ..moveTo(0, 0)
      ..lineTo(-180, -48)
      ..lineTo(-180, 26)
      ..close();
    canvas.drawPath(
      sorotKiri,
      Paint()
        ..shader = ui.Gradient.radial(Offset.zero, 185, const [
          Color(0x66FFE49E),
          Color(0x00FFE49E),
        ]),
    );
    canvas.restore();
  }

  void _lukisOmbakTipis(Canvas canvas, double w, double h, double rasioY, Color warna) {
    _lukisSatuOmbak(
      canvas,
      Size(w, h),
      baseY: h * rasioY,
      amplitudo: 6,
      panjang: 180,
      geser: fase,
      isi: warna.withValues(alpha: 0.72),
      puncak: Colors.white.withValues(alpha: 0.45),
    );
  }

  void _lukisOmbakSamudra(Canvas canvas, Size size) {
    final h = size.height;
    final gelap = wilayah == WilayahSamudra.lautanBintang;
    _lukisSatuOmbak(
      canvas,
      size,
      baseY: h * 0.78,
      amplitudo: 7,
      panjang: 200,
      geser: fase * 1.0 + parallaxX * 0.5,
      isi: gelap ? const Color(0x591B4965) : const Color(0x47238FA0),
      puncak: gelap ? const Color(0x55FFE09A) : const Color(0x70FFFDF5),
    );
    _lukisSatuOmbak(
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

  void _lukisSatuOmbak(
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

  void _lukisPijar(Canvas canvas, double w, double h) {
    final skalaCahaya = 0.4 + 0.7 * intensitasPijar.clamp(0.0, 1.0);
    final catHalo = Paint();
    final catInti = Paint();
    for (var i = 0; i < 7; i++) {
      final t = fase + i * 0.92;
      final fx = w * (0.08 + i * 0.13) + math.sin(t * 0.9) * 16;
      final fy = h * (0.24 + (i % 4) * 0.14) + math.cos(t * 1.15) * 12;
      final glow =
          (0.45 + 0.55 * (0.5 + 0.5 * math.sin(t * 2.1))) * skalaCahaya;
      catHalo.color = Color.fromRGBO(247, 183, 91, (0.22 * glow).clamp(0, 1));
      catInti.color = Color.fromRGBO(255, 246, 206, (0.85 * glow).clamp(0, 1));
      canvas.drawCircle(Offset(fx, fy), 8.0 * glow, catHalo);
      canvas.drawCircle(Offset(fx, fy), 2.6, catInti);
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
