import 'package:flutter/material.dart';

import 'flutter_scene_numi_adapter.dart';
import 'numi_mascot_contract.dart';
import 'tier2_layered_numi_adapter.dart';

/// Single Dart **seam** (`NumiMascotStage`) for rendering `Numi` across `Peta`,
/// `Soal`, `Hasil`, and `Lemari Petualang`.
///
/// Feature screens depend ONLY on this widget and `numi_mascot_contract.dart`
/// — never on `package:flutter_scene` or `thermion_flutter`.
class NumiMascotStage extends StatelessWidget {
  const NumiMascotStage({
    super.key,
    required this.ekspresi,
    required this.lemari,
    this.config = const NumiStageConfig(),
    this.yawRadians = 0.0,
    this.onTapNumi,
    this.onTapEmpty,
    this.onTelemetry,
  });

  final EkspresiMaskot ekspresi;
  final NumiWardrobeState lemari;
  final NumiStageConfig config;
  final double yawRadians;
  final ValueChanged<NumiTapEvent>? onTapNumi;
  final ValueChanged<Offset>? onTapEmpty;
  final ValueChanged<NumiStageTelemetry>? onTelemetry;

  @override
  Widget build(BuildContext context) {
    return switch (config.backend) {
      NumiRenderBackend.flutterScene3d => FlutterSceneNumiAdapter(
        ekspresi: ekspresi,
        lemari: lemari,
        config: config,
        yawRadians: yawRadians,
        onTapNumi: onTapNumi,
        onTapEmpty: onTapEmpty,
        onTelemetry: onTelemetry,
      ),
      NumiRenderBackend.tier2Layered25d => Tier2LayeredNumiAdapter(
        ekspresi: ekspresi,
        lemari: lemari,
        onTapNumi: onTapNumi,
        onTelemetry: onTelemetry,
      ),
    };
  }
}
