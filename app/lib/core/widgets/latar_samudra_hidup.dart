import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'latar/pelukis_latar_pulau.dart';

export 'latar/pelukis_latar_pulau.dart'
    show PelukisLapisanAmbientPulau, PelukisLatarStatisPulau;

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

/// *Seam* tunggal latar 2.5D ber-animasi untuk `Samudra Angka` dan **12 suasana
/// daratan khas tiap `Pulau`** (`T01`–`T12`).
///
/// - Lapisan statis ([PelukisLatarStatisPulau]) diisolasi di `RepaintBoundary`
///   tersendiri (0 repaint/detik saat ambient beranimasi).
/// - Lapisan ambient tipis ([PelukisLapisanAmbientPulau]) terpisah di atasnya.
/// - `scrimKontras: false` menampilkan latar jernih penuh (0% scrim);
///   `scrimKontras: true` menambahkan scrim tengah tipis (~24% pulau terang,
///   ~34% malam `T12`) sehingga bingkai rumah, pohon, semak, dan langit tetap
///   jelas di sekeliling kartu soal solid WCAG AA.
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
              // Lapisan 2 (ANIMASI AMBIENT RINGAN: awan, camar, kupu-kupu, sorot, Pijar, riak).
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
              // Scrim tengah tipis (~24% terang, ~34% malam T12) agar rumah,
              // pohon, semak, dan langit di tepi tetap jernih & hidup.
              if (widget.scrimKontras)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.center,
                          radius: 0.78,
                          colors: topik == 'T12'
                              ? [
                                  NumiWarna.krem.withValues(alpha: 0.34),
                                  NumiWarna.krem.withValues(alpha: 0.16),
                                  NumiWarna.krem.withValues(alpha: 0.0),
                                ]
                              : [
                                  NumiWarna.krem.withValues(alpha: 0.24),
                                  NumiWarna.krem.withValues(alpha: 0.10),
                                  NumiWarna.krem.withValues(alpha: 0.0),
                                ],
                          stops: const [0.0, 0.56, 1.0],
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
    final palet = paletLangitPulau(wilayah, topikId);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: palet.warna,
          stops: palet.stops,
        ),
      ),
    );
  }
}
