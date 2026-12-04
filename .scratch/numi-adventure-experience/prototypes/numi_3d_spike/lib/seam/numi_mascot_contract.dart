import 'package:flutter/foundation.dart';

/// Canonical mascot expressions matching `app/lib/data/models/companion_message.dart`.
enum EkspresiMaskot { senang, berpikir, semangat, sedih, mengantuk, bangga }

/// Modular `Set Pakaian` silhouettes embedded as skinned meshes in `numi_base.glb`.
enum SiluetPakaian { vestExplorer, coatPoncho }

/// External 512x512 painterly `Set Pakaian` colorways swapped at runtime (`baseColorTexture`).
enum TemaPakaian { telukPagi, pulauPelangi, lautanBintang }

/// 3D runtime backend behind the `NumiMascotStage` seam (Ticket 06 requirement #4).
enum NumiRenderBackend { flutterScene3d, tier2Layered25d }

/// Shading strategy benchmarked on Impeller OpenGL ES (Ticket 06 requirement #1).
enum NumiShadingMode { unlitPainterly, pbrNoShadow }

/// Asset loading mode compared in Ticket 06 requirement #3.
enum NumiAssetLoadMode { precompiledFsceneb, runtimeGlb }

/// Active `Lemari Petualang` equipment state (in-memory only for throwaway spike).
@immutable
class NumiWardrobeState {
  const NumiWardrobeState({
    this.siluet = SiluetPakaian.vestExplorer,
    this.tema = TemaPakaian.telukPagi,
    this.pakaiTopiBintang = true,
    this.pakaiRanselPeta = true,
    this.pakaiLenteraPijar = true,
  });

  final SiluetPakaian siluet;
  final TemaPakaian tema;
  final bool pakaiTopiBintang;
  final bool pakaiRanselPeta;
  final bool pakaiLenteraPijar;

  NumiWardrobeState copyWith({
    SiluetPakaian? siluet,
    TemaPakaian? tema,
    bool? pakaiTopiBintang,
    bool? pakaiRanselPeta,
    bool? pakaiLenteraPijar,
  }) => NumiWardrobeState(
    siluet: siluet ?? this.siluet,
    tema: tema ?? this.tema,
    pakaiTopiBintang: pakaiTopiBintang ?? this.pakaiTopiBintang,
    pakaiRanselPeta: pakaiRanselPeta ?? this.pakaiRanselPeta,
    pakaiLenteraPijar: pakaiLenteraPijar ?? this.pakaiLenteraPijar,
  );

  @override
  bool operator ==(Object other) =>
      other is NumiWardrobeState &&
      other.siluet == siluet &&
      other.tema == tema &&
      other.pakaiTopiBintang == pakaiTopiBintang &&
      other.pakaiRanselPeta == pakaiRanselPeta &&
      other.pakaiLenteraPijar == pakaiLenteraPijar;

  @override
  int get hashCode => Object.hash(
    siluet,
    tema,
    pakaiTopiBintang,
    pakaiRanselPeta,
    pakaiLenteraPijar,
  );
}

/// Engine tuning knobs surfaced by the Ticket 06 benchmark prototype.
@immutable
class NumiStageConfig {
  const NumiStageConfig({
    this.backend = NumiRenderBackend.flutterScene3d,
    this.shadingMode = NumiShadingMode.unlitPainterly,
    this.assetLoadMode = NumiAssetLoadMode.precompiledFsceneb,
    this.renderScale = 0.75,
    this.disableAntiAliasing = true,
  });

  final NumiRenderBackend backend;
  final NumiShadingMode shadingMode;
  final NumiAssetLoadMode assetLoadMode;
  final double renderScale;
  final bool disableAntiAliasing;

  NumiStageConfig copyWith({
    NumiRenderBackend? backend,
    NumiShadingMode? shadingMode,
    NumiAssetLoadMode? assetLoadMode,
    double? renderScale,
    bool? disableAntiAliasing,
  }) => NumiStageConfig(
    backend: backend ?? this.backend,
    shadingMode: shadingMode ?? this.shadingMode,
    assetLoadMode: assetLoadMode ?? this.assetLoadMode,
    renderScale: renderScale ?? this.renderScale,
    disableAntiAliasing: disableAntiAliasing ?? this.disableAntiAliasing,
  );

  @override
  bool operator ==(Object other) =>
      other is NumiStageConfig &&
      other.backend == backend &&
      other.shadingMode == shadingMode &&
      other.assetLoadMode == assetLoadMode &&
      other.renderScale == renderScale &&
      other.disableAntiAliasing == disableAntiAliasing;

  @override
  int get hashCode => Object.hash(
    backend,
    shadingMode,
    assetLoadMode,
    renderScale,
    disableAntiAliasing,
  );
}

/// Live diagnostic snapshot emitted by whichever adapter sits behind the seam.
@immutable
class NumiStageTelemetry {
  const NumiStageTelemetry({
    required this.backendLabel,
    required this.loadMs,
    required this.ready,
    this.error,
    this.lastHitNode,
    this.memorySummary = '',
    this.activeAnimation = 'anim_idle',
    this.faceUvCell = '(0,0)',
  });

  final String backendLabel;
  final int loadMs;
  final bool ready;
  final String? error;
  final String? lastHitNode;
  final String memorySummary;
  final String activeAnimation;
  final String faceUvCell;
}

/// Information reported when the user taps on `Numi` (raycast hit in 3D).
@immutable
class NumiTapEvent {
  const NumiTapEvent({required this.hitNodeName, this.distance});

  final String hitNodeName;
  final double? distance;
}
