import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 2.5D *painterly* animated loop backdrop behind transparent Rive `Numi`.
class AnimatedBackdrop25D extends StatefulWidget {
  const AnimatedBackdrop25D({
    super.key,
    required this.islandAsset,
    this.parallaxX = 0.0,
    this.pijarIntensity = 0.85,
    this.lastTapRipple,
  });

  final String islandAsset;
  final double parallaxX;
  final double pijarIntensity;
  final Offset? lastTapRipple;

  @override
  State<AnimatedBackdrop25D> createState() => _AnimatedBackdrop25DState();
}

class _AnimatedBackdrop25DState extends State<AnimatedBackdrop25D>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFFFFF8E9)),
          AnimatedBuilder(
            animation: _loop,
            builder: (context, child) {
              final drift = math.sin(_loop.value * 2 * math.pi) * 6.0;
              return Transform.scale(
                scale: 1.06,
                child: Transform.translate(
                  offset: Offset(drift + widget.parallaxX * 14.0, 0),
                  child: child,
                ),
              );
            },
            child: Image.asset(
              widget.islandAsset,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
            ),
          ),
          AnimatedBuilder(
            animation: _loop,
            builder: (context, _) => CustomPaint(
              painter: _PainterlyOceanWavesPainter(
                phase: _loop.value * 2 * math.pi,
                parallaxX: widget.parallaxX,
                pijarIntensity: widget.pijarIntensity,
                tapRipple: widget.lastTapRipple,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PainterlyOceanWavesPainter extends CustomPainter {
  _PainterlyOceanWavesPainter({
    required this.phase,
    required this.parallaxX,
    required this.pijarIntensity,
    this.tapRipple,
  });

  final double phase;
  final double parallaxX;
  final double pijarIntensity;
  final Offset? tapRipple;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final cloudPaint = Paint()..color = const Color(0x66FFFDF5);
    for (var i = 0; i < 4; i++) {
      final speed = 0.25 + i * 0.08;
      final cx =
          ((w * (0.15 + i * 0.28) + phase * 36 * speed + parallaxX * 22) %
              (w + 180)) -
          90;
      final cy = h * (0.11 + (i % 2) * 0.06);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: 118, height: 34),
        cloudPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + 26, cy - 10),
          width: 72,
          height: 30,
        ),
        cloudPaint,
      );
    }

    _drawWave(
      canvas,
      size,
      baseY: h * 0.72,
      amplitude: 8,
      wavelength: 190,
      phaseShift: phase * 1.0 + parallaxX * 0.5,
      fill: const Color(0x4D238FA0),
      crest: const Color(0x77FFFDF5),
    );
    _drawWave(
      canvas,
      size,
      baseY: h * 0.78,
      amplitude: 10,
      wavelength: 155,
      phaseShift: -phase * 1.4 + 1.2 + parallaxX * 1.0,
      fill: const Color(0x661C7A8A),
      crest: const Color(0x88FFFDF5),
    );
    _drawWave(
      canvas,
      size,
      baseY: h * 0.85,
      amplitude: 12,
      wavelength: 130,
      phaseShift: phase * 1.9 + 2.5 + parallaxX * 1.6,
      fill: const Color(0x88174951),
      crest: const Color(0x99FFD98A),
    );

    final glowScale = 0.4 + 0.8 * pijarIntensity.clamp(0.0, 1.0);
    for (var i = 0; i < 10; i++) {
      final t = phase + i * 0.83;
      final fx = w * (0.08 + (i * 0.095)) + math.sin(t * 0.9) * 18;
      final fy = h * (0.28 + (i % 4) * 0.13) + math.cos(t * 1.2) * 14;
      final glow = (0.45 + 0.55 * (0.5 + 0.5 * math.sin(t * 2.2))) * glowScale;
      canvas.drawCircle(
        Offset(fx, fy),
        9.0 * glow,
        Paint()..color = Color.fromRGBO(247, 183, 91, (0.25 * glow).clamp(0, 1)),
      );
      canvas.drawCircle(
        Offset(fx, fy),
        3.2,
        Paint()
          ..color = Color.fromRGBO(255, 245, 200, (0.85 * glow).clamp(0, 1)),
      );
    }

    if (tapRipple != null) {
      canvas.drawCircle(
        tapRipple!,
        22,
        Paint()
          ..color = const Color(0x99FFFDF5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  void _drawWave(
    Canvas canvas,
    Size size, {
    required double baseY,
    required double amplitude,
    required double wavelength,
    required double phaseShift,
    required Color fill,
    required Color crest,
  }) {
    final path = Path()..moveTo(0, size.height);
    final crestPath = Path();
    const step = 12.0;
    for (double x = 0; x <= size.width + step; x += step) {
      final y =
          baseY +
          math.sin((x / wavelength) * 2 * math.pi + phaseShift) * amplitude;
      if (x == 0) {
        path.lineTo(0, y);
        crestPath.moveTo(0, y);
      } else {
        path.lineTo(x, y);
        crestPath.lineTo(x, y);
      }
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      crestPath,
      Paint()
        ..color = crest
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
  }

  @override
  bool shouldRepaint(covariant _PainterlyOceanWavesPainter old) =>
      old.phase != phase ||
      old.parallaxX != parallaxX ||
      old.pijarIntensity != pijarIntensity ||
      old.tapRipple != tapRipple;
}
