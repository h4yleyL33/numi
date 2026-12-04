import 'package:flutter/foundation.dart';

/// Canonical mascot expressions (7 states: `idle` + 6 `EkspresiMaskot`).
enum EkspresiMaskot {
  idle,
  senang,
  berpikir,
  semangat,
  sedih,
  mengantuk,
  bangga,
}

/// External `Set Pakaian` themes swapped at runtime (`Lemari Petualang`).
enum TemaPakaian { telukPagi, pulauPelangi, lautanBintang }

/// Renderer backend hidden behind the single `NumiMascotStage` Dart seam.
enum NumiRenderBackend {
  /// Live `rive ^0.14.11` State Machine + Skins probe (`probe_skins_state_machine.riv`).
  riveSkinsProbe,

  /// Live `rive ^0.14.11` Data Binding `ViewModelInstanceAssetImage` probe
  /// (`probe_databinding_image.riv`) swapping real `Numi` PNG bytes at runtime!
  riveDataBindProbe,

  /// User's custom exported `assets/rive/numi_mascot.riv` bound to `NumiViewModel`.
  riveCustomNumi,

  /// Live side-by-side comparison (`Gacha Life 15-Part` vs `Bell-Chibi IK`).
  compareGachaVsBell,

  /// Precision 15-part modular Gacha Life 2D articulated rig (`NumiGachaLifeRig`).
  gachaLifeRig,

  /// Interactive dynamic Bell-Chibi 2.5D rig (`NumiInteractive25DRig`).
  layered25dPreview,
}

/// Rive rendering factory selector (`Factory.flutter` default safe for API 26 RAM 2 GB).
enum NumiRiveFactoryMode { flutterSafe, riveNative }

/// Active `Lemari Petualang` equipment state (in-memory only for throwaway spike).
@immutable
class NumiWardrobeState {
  const NumiWardrobeState({
    this.tema = TemaPakaian.telukPagi,
    this.pakaiTopiBintang = true,
    this.pakaiRanselPeta = true,
    this.pakaiLenteraPijar = true,
  });

  final TemaPakaian tema;
  final bool pakaiTopiBintang;
  final bool pakaiRanselPeta;
  final bool pakaiLenteraPijar;

  NumiWardrobeState copyWith({
    TemaPakaian? tema,
    bool? pakaiTopiBintang,
    bool? pakaiRanselPeta,
    bool? pakaiLenteraPijar,
  }) => NumiWardrobeState(
    tema: tema ?? this.tema,
    pakaiTopiBintang: pakaiTopiBintang ?? this.pakaiTopiBintang,
    pakaiRanselPeta: pakaiRanselPeta ?? this.pakaiRanselPeta,
    pakaiLenteraPijar: pakaiLenteraPijar ?? this.pakaiLenteraPijar,
  );

  @override
  bool operator ==(Object other) =>
      other is NumiWardrobeState &&
      other.tema == tema &&
      other.pakaiTopiBintang == pakaiTopiBintang &&
      other.pakaiRanselPeta == pakaiRanselPeta &&
      other.pakaiLenteraPijar == pakaiLenteraPijar;

  @override
  int get hashCode => Object.hash(
    tema,
    pakaiTopiBintang,
    pakaiRanselPeta,
    pakaiLenteraPijar,
  );
}

/// Runtime stage configuration for the Ticket 13 Rive benchmark prototype.
@immutable
class NumiStageConfig {
  const NumiStageConfig({
    this.backend = NumiRenderBackend.compareGachaVsBell,
    this.factoryMode = NumiRiveFactoryMode.flutterSafe,
    this.sedangBicara = false,
    this.intensitasPijar = 0.85,
    this.explodeGachaParts = false,
  });

  final NumiRenderBackend backend;
  final NumiRiveFactoryMode factoryMode;
  final bool sedangBicara;
  final double intensitasPijar;
  final bool explodeGachaParts;

  NumiStageConfig copyWith({
    NumiRenderBackend? backend,
    NumiRiveFactoryMode? factoryMode,
    bool? sedangBicara,
    double? intensitasPijar,
    bool? explodeGachaParts,
  }) => NumiStageConfig(
    backend: backend ?? this.backend,
    factoryMode: factoryMode ?? this.factoryMode,
    sedangBicara: sedangBicara ?? this.sedangBicara,
    intensitasPijar: intensitasPijar ?? this.intensitasPijar,
    explodeGachaParts: explodeGachaParts ?? this.explodeGachaParts,
  );

  @override
  bool operator ==(Object other) =>
      other is NumiStageConfig &&
      other.backend == backend &&
      other.factoryMode == factoryMode &&
      other.sedangBicara == sedangBicara &&
      other.intensitasPijar == intensitasPijar &&
      other.explodeGachaParts == explodeGachaParts;

  @override
  int get hashCode => Object.hash(
    backend,
    factoryMode,
    sedangBicara,
    intensitasPijar,
    explodeGachaParts,
  );
}

/// Diagnostic snapshot reported by whichever adapter sits behind `NumiMascotStage`.
@immutable
class NumiStageTelemetry {
  const NumiStageTelemetry({
    required this.backendLabel,
    required this.loadMs,
    required this.ready,
    this.error,
    this.activeState = 'idle',
    this.factoryLabel = 'Factory.flutter',
    this.decodedImageSwaps = 0,
    this.note = '',
  });

  final String backendLabel;
  final int loadMs;
  final bool ready;
  final String? error;
  final String activeState;
  final String factoryLabel;
  final int decodedImageSwaps;
  final String note;
}

/// Reported when the user taps on `Numi`.
@immutable
class NumiTapEvent {
  const NumiTapEvent({required this.source});

  final String source;
}
