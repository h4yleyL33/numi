import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'numi_mascot_contract.dart';

/// Tier-2 Ultra-Low-End 2.5D fallback adapter behind the EXACT same `NumiMascotStage` seam.
///
/// Proves Ticket 06 requirement #4: feature screens never import `flutter_scene` and can
/// transparently degrade to a lightweight layered 2.5D Numi using `assets/krayon/atlas.png`.
class Tier2LayeredNumiAdapter extends StatefulWidget {
  const Tier2LayeredNumiAdapter({
    super.key,
    required this.ekspresi,
    required this.lemari,
    this.onTapNumi,
    this.onTelemetry,
  });

  final EkspresiMaskot ekspresi;
  final NumiWardrobeState lemari;
  final ValueChanged<NumiTapEvent>? onTapNumi;
  final ValueChanged<NumiStageTelemetry>? onTelemetry;

  @override
  State<Tier2LayeredNumiAdapter> createState() =>
      _Tier2LayeredNumiAdapterState();
}

class _Tier2LayeredNumiAdapterState extends State<Tier2LayeredNumiAdapter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  double _bounce = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _emitTelemetry());
  }

  @override
  void didUpdateWidget(covariant Tier2LayeredNumiAdapter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ekspresi != widget.ekspresi) {
      _emitTelemetry();
    }
  }

  void _emitTelemetry([String? hit]) {
    widget.onTelemetry?.call(
      NumiStageTelemetry(
        backendLabel: 'Tier-2 Fallback (2.5D Krayon)',
        loadMs: 2,
        ready: true,
        lastHitNode: hit,
        memorySummary: '0 GPU 3D targets (2D Canvas)',
        activeAnimation: '2d_idle_${widget.ekspresi.name}',
        faceUvCell: 'krayon_col_${_kolomAtlas(widget.ekspresi)}',
      ),
    );
  }

  int _kolomAtlas(EkspresiMaskot e) => switch (e) {
    EkspresiMaskot.senang => 0,
    EkspresiMaskot.berpikir => 1,
    EkspresiMaskot.semangat => 2,
    EkspresiMaskot.mengantuk => 3,
    EkspresiMaskot.bangga => 0,
    EkspresiMaskot.sedih => 1,
  };

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final col = _kolomAtlas(widget.ekspresi);
    final auraColor = switch (widget.lemari.tema) {
      TemaPakaian.telukPagi => const Color(0xFF238FA0),
      TemaPakaian.pulauPelangi => const Color(0xFFF27660),
      TemaPakaian.lautanBintang => const Color(0xFF4A5FC1),
    };

    return Center(
      child: GestureDetector(
        onTap: () {
          setState(() => _bounce = 1.0);
          Future.delayed(const Duration(milliseconds: 220), () {
            if (mounted) setState(() => _bounce = 0.0);
          });
          widget.onTapNumi?.call(
            const NumiTapEvent(hitNodeName: 'tier2_numi_krayon', distance: 0),
          );
          _emitTelemetry('tier2_numi_krayon');
        },
        child: AnimatedBuilder(
          animation: _idle,
          builder: (context, _) {
            final dy = math.sin(_idle.value * 2 * math.pi) * 8.0;
            return AnimatedScale(
              scale: _bounce > 0 ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              child: Transform.translate(
                offset: Offset(0, dy),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: auraColor.withValues(alpha: 0.35),
                            blurRadius: 36,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                      child: SizedBox(
                        width: 210,
                        height: 210,
                        child: ClipRect(
                          child: OverflowBox(
                            alignment: Alignment.topLeft,
                            minWidth: 210 * 4,
                            maxWidth: 210 * 4,
                            minHeight: 210 * 3,
                            maxHeight: 210 * 3,
                            child: Transform.translate(
                              offset: Offset(-210.0 * col, 0),
                              child: Image.asset(
                                'assets/krayon/atlas.png',
                                fit: BoxFit.fill,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        _MiniTag(
                          widget.lemari.siluet == SiluetPakaian.vestExplorer
                              ? 'Rompi'
                              : 'Ponco',
                        ),
                        if (widget.lemari.pakaiTopiBintang)
                          const _MiniTag('Topi'),
                        if (widget.lemari.pakaiRanselPeta)
                          const _MiniTag('Ransel'),
                        if (widget.lemari.pakaiLenteraPijar)
                          const _MiniTag('Pijar'),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xDDFFFDF5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFCBBDA1)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Color(0xFF244D51),
        ),
      ),
    );
  }
}
