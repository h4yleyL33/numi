import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';

/// Overlay VFX jawaban benar dan perayaan sesi yang **100% non-blocking**
/// (`IgnorePointer`) dan selesai dalam **≤ 1,5 detik** (`1350 ms`).
///
/// Menampilkan 3 elemen selaras:
/// 1. Percikan cahaya keemasan dari **Pijar**.
/// 2. Konfeti ringan (`≤ 24` partikel lembut, tanpa warna merah hukuman).
/// 3. Lencana `+10 XP` melayang lembut ke atas (bila `tampilkanXp` aktif).
class LapisanVfxNumi extends StatefulWidget {
  const LapisanVfxNumi({
    super.key,
    required this.pemicuEpoch,
    this.batalEpoch = 0,
    this.xp = AppConfig.xpPerBenar,
    this.tampilkanXp = true,
    this.autoPlay = false,
  });

  /// Varian otomatis sekali putar (≤ 1,5 dtk) untuk layar `HasilSesiView`.
  const LapisanVfxNumi.perayaanSesi({super.key})
    : pemicuEpoch = 1,
      batalEpoch = 0,
      xp = 0,
      tampilkanXp = false,
      autoPlay = true;

  /// Naikkan nilai ini setiap kali jawaban benar untuk memicu VFX baru.
  final int pemicuEpoch;

  /// Naikkan nilai ini saat anak langsung menekan `Lanjut` agar VFX dibersihkan.
  final int batalEpoch;

  final int xp;
  final bool tampilkanXp;
  final bool autoPlay;

  /// Durasi keras ≤ 1,5 detik sesuai kajian UI anak.
  static const durasiMaksimal = Duration(milliseconds: 1350);

  @override
  State<LapisanVfxNumi> createState() => _LapisanVfxNumiState();
}

class _LapisanVfxNumiState extends State<LapisanVfxNumi>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: LapisanVfxNumi.durasiMaksimal,
  );
  int _seed = 1;
  bool _tampil = false;

  static const _palet = [
    NumiWarna.cahaya,
    NumiWarna.cahayaMuda,
    NumiWarna.benar,
    NumiWarna.langit,
    NumiWarna.ungu,
  ];

  late List<_PartikelVfx> _partikel = _buatPartikel(_seed);

  List<_PartikelVfx> _buatPartikel(int seed) {
    final rng = math.Random(seed);
    // Dijaga <= 24 partikel agar ringan di Android API 26 RAM 2 GB.
    return List.generate(22, (i) {
      final sudut = -math.pi * 0.85 + (i / 21.0) * math.pi * 0.70;
      final laju = 0.55 + rng.nextDouble() * 0.65;
      return _PartikelVfx(
        sudut: sudut + (rng.nextDouble() - 0.5) * 0.25,
        laju: laju,
        tunda: rng.nextDouble() * 0.14,
        putar: (rng.nextDouble() - 0.5) * 8.0,
        ukuran: 6.0 + rng.nextDouble() * 5.0,
        warna: _palet[i % _palet.length],
        bintang: i % 4 == 0,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _c.addStatusListener(_statusBerubah);
    if (widget.autoPlay && widget.pemicuEpoch > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _putar(widget.pemicuEpoch);
      });
    }
  }

  void _statusBerubah(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() => _tampil = false);
    }
  }

  void _putar(int seed) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    setState(() {
      _seed = seed;
      _partikel = _buatPartikel(seed);
      _tampil = true;
    });
    _c.forward(from: 0);
  }

  void _bersihkan() {
    if (!_tampil && !_c.isAnimating) return;
    _c.stop();
    _c.reset();
    if (mounted) {
      setState(() => _tampil = false);
    }
  }

  @override
  void didUpdateWidget(covariant LapisanVfxNumi oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.batalEpoch != oldWidget.batalEpoch) {
      _bersihkan();
      return;
    }
    if (widget.pemicuEpoch != oldWidget.pemicuEpoch &&
        widget.pemicuEpoch > 0) {
      _putar(widget.pemicuEpoch);
    }
  }

  @override
  void dispose() {
    _c.removeStatusListener(_statusBerubah);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_tampil) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            return Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _PelukisVfxNumi(partikel: _partikel, t: t),
                ),
                if (widget.tampilkanXp && widget.xp > 0)
                  _LencanaXpMelayang(xp: widget.xp, t: t),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LencanaXpMelayang extends StatelessWidget {
  const _LencanaXpMelayang({required this.xp, required this.t});

  final int xp;
  final double t;

  @override
  Widget build(BuildContext context) {
    final masuk = Curves.easeOutBack.transform((t / 0.24).clamp(0.0, 1.0));
    final naik = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    final pudar = t < 0.68 ? 1.0 : (1.0 - (t - 0.68) / 0.32).clamp(0.0, 1.0);
    return Align(
      alignment: Alignment(0.0, 0.15 - naik * 0.55),
      child: Opacity(
        opacity: pudar,
        child: Transform.scale(
          scale: 0.55 + 0.45 * masuk,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: NumiWarna.cahaya,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: NumiWarna.cahaya.withValues(alpha: 0.45),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              '+$xp XP ✨',
              style: const TextStyle(
                color: NumiWarna.tinta,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PartikelVfx {
  const _PartikelVfx({
    required this.sudut,
    required this.laju,
    required this.tunda,
    required this.putar,
    required this.ukuran,
    required this.warna,
    required this.bintang,
  });

  final double sudut;
  final double laju;
  final double tunda;
  final double putar;
  final double ukuran;
  final Color warna;
  final bool bintang;
}

class _PelukisVfxNumi extends CustomPainter {
  const _PelukisVfxNumi({required this.partikel, required this.t});

  final List<_PartikelVfx> partikel;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final pusat = Offset(size.width * 0.5, size.height * 0.34);

    // 1. Cincin dan percikan cahaya Pijar (0.0 -> 0.65).
    if (t < 0.70) {
      final p = (t / 0.70).clamp(0.0, 1.0);
      final ease = Curves.easeOutCubic.transform(p);
      final alpha = (1.0 - p) * 0.65;
      canvas.drawCircle(
        pusat,
        24 + ease * 88,
        Paint()
          ..color = NumiWarna.cahayaMuda.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0 * (1.0 - p * 0.7),
      );
      for (var i = 0; i < 8; i++) {
        final ang = (i / 8.0) * math.pi * 2 + p * 0.5;
        final r = 20 + ease * 78;
        final pos = pusat + Offset(math.cos(ang) * r, math.sin(ang) * r);
        _gambarBintang(
          canvas,
          pos,
          5.5 * (1.0 - p * 0.5),
          NumiWarna.cahaya.withValues(alpha: alpha),
        );
      }
    }

    // 2. Konfeti ringan (<= 22 partikel) dengan busur gravitasi lembut.
    final rentang = math.min(size.width, size.height) * 0.42;
    for (final k in partikel) {
      final p = ((t - k.tunda) / (1.0 - k.tunda)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final dist = rentang * k.laju * Curves.easeOutCubic.transform(p);
      final dx = math.cos(k.sudut) * dist;
      final dy = math.sin(k.sudut) * dist + p * p * 150.0;
      final alpha = (1.0 - math.pow(p, 1.8)).clamp(0.0, 1.0).toDouble();

      canvas.save();
      canvas.translate(pusat.dx + dx, pusat.dy + dy);
      canvas.rotate(p * k.putar);
      final warna = k.warna.withValues(alpha: alpha);
      if (k.bintang) {
        _gambarBintang(canvas, Offset.zero, k.ukuran * 0.75, warna);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: k.ukuran,
              height: k.ukuran * 0.56,
            ),
            const Radius.circular(3),
          ),
          Paint()..color = warna,
        );
      }
      canvas.restore();
    }
  }

  void _gambarBintang(Canvas canvas, Offset c, double r, Color warna) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final ang = -math.pi * 0.5 + i * math.pi / 5.0;
      final rad = i.isEven ? r : r * 0.44;
      final pt = Offset(c.dx + math.cos(ang) * rad, c.dy + math.sin(ang) * rad);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = warna);
  }

  @override
  bool shouldRepaint(covariant _PelukisVfxNumi lama) => lama.t != t;
}
