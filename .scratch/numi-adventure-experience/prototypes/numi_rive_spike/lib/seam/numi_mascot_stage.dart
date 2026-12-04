import 'package:flutter/material.dart';

import 'numi_gacha_life_rig.dart';
import 'numi_interactive_25d_rig.dart';
import 'numi_mascot_contract.dart';
import 'rive_numi_adapter.dart';

/// Single deep-module Flutter seam for rendering `Numi` across all screens
/// (`Samudra Angka`, `Intro Pulau`, `Kenalan`, `Lesson`, `Lemari Petualang`).
///
/// Feature screens import ONLY this seam + `numi_mascot_contract.dart`, never
/// `package:rive/rive.dart` directly — guaranteeing clean swaps between
/// `RiveNumiAdapter`, `NumiGachaLifeRig` (15-part modular Gacha Life),
/// `NumiInteractive25DRig` (Bell-Chibi IK), or live side-by-side comparison.
class NumiMascotStage extends StatelessWidget {
  const NumiMascotStage({
    super.key,
    required this.ekspresi,
    required this.lemari,
    required this.config,
    this.jumpTriggerEpoch = 0,
    this.onTapNumi,
    this.onTelemetry,
  });

  final EkspresiMaskot ekspresi;
  final NumiWardrobeState lemari;
  final NumiStageConfig config;
  final int jumpTriggerEpoch;
  final ValueChanged<NumiTapEvent>? onTapNumi;
  final ValueChanged<NumiStageTelemetry>? onTelemetry;

  @override
  Widget build(BuildContext context) {
    if (config.backend == NumiRenderBackend.compareGachaVsBell) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: _CompareCard(
                badge: config.explodeGachaParts
                    ? 'Gacha Life • Bedah 15 Part'
                    : 'Gacha Life • 15-Part Modular',
                accent: const Color(0xFF174951),
                child: NumiGachaLifeRig(
                  ekspresi: ekspresi,
                  lemari: lemari,
                  config: config,
                  jumpTriggerEpoch: jumpTriggerEpoch,
                  explodeParts: config.explodeGachaParts,
                  onTapNumi: onTapNumi,
                  onTelemetry: onTelemetry,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CompareCard(
                badge: 'Bell-Chibi • Tapered IK',
                accent: const Color(0xFF7B4C2E),
                child: NumiInteractive25DRig(
                  ekspresi: ekspresi,
                  lemari: lemari,
                  config: config,
                  jumpTriggerEpoch: jumpTriggerEpoch,
                  onTapNumi: onTapNumi,
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (config.backend == NumiRenderBackend.gachaLifeRig) {
      return NumiGachaLifeRig(
        ekspresi: ekspresi,
        lemari: lemari,
        config: config,
        jumpTriggerEpoch: jumpTriggerEpoch,
        explodeParts: config.explodeGachaParts,
        onTapNumi: onTapNumi,
        onTelemetry: onTelemetry,
      );
    }
    if (config.backend == NumiRenderBackend.layered25dPreview) {
      return NumiInteractive25DRig(
        ekspresi: ekspresi,
        lemari: lemari,
        config: config,
        jumpTriggerEpoch: jumpTriggerEpoch,
        onTapNumi: onTapNumi,
        onTelemetry: onTelemetry,
      );
    }
    return RiveNumiAdapter(
      ekspresi: ekspresi,
      lemari: lemari,
      config: config,
      onTapNumi: onTapNumi,
      onTelemetry: onTelemetry,
    );
  }
}

class _CompareCard extends StatelessWidget {
  const _CompareCard({
    required this.badge,
    required this.accent,
    required this.child,
  });

  final String badge;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x55FFFBF0),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.5),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  color: Color(0xFFFFE4A3),
                  fontWeight: FontWeight.w800,
                  fontSize: 10.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
