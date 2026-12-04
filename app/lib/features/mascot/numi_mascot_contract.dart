import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../data/models/companion_message.dart';

/// Tujuh status ekspresi kanonik panggung `Numi` (`idle` + 6 `EkspresiMaskot`).
enum EkspresiNumi {
  idle,
  senang,
  berpikir,
  semangat,
  sedih,
  mengantuk,
  bangga,
}

/// Memetakan [EkspresiMaskot] domain ke [EkspresiNumi] panggung.
EkspresiNumi ekspresiNumiDariMaskot(
  EkspresiMaskot ekspresi, {
  bool modeDiam = false,
}) {
  if (modeDiam) return EkspresiNumi.idle;
  return switch (ekspresi) {
    EkspresiMaskot.senang => EkspresiNumi.senang,
    EkspresiMaskot.berpikir => EkspresiNumi.berpikir,
    EkspresiMaskot.semangat => EkspresiNumi.semangat,
    EkspresiMaskot.sedih => EkspresiNumi.sedih,
    EkspresiMaskot.mengantuk => EkspresiNumi.mengantuk,
    EkspresiMaskot.bangga => EkspresiNumi.bangga,
  };
}

/// Tema `Set Pakaian` aktif yang dapat ditukar di `Lemari Petualang`.
enum TemaPakaian { telukPagi, pulauPelangi, lautanBintang }

/// Backend perender di balik satu *seam* `NumiMascotStage`.
///
/// Layar fitur hanya berbicara dengan `NumiMascotStage` + kontrak ini, sehingga
/// aset `assets/rive/numi_mascot.riv` dapat dipasang nanti tanpa menyentuh
/// layar fitur satu pun.
enum NumiRenderBackend {
  /// Rig vektor dinamis Bell-Chibi (2-Bone IK + pegas orde-2 + gravitasi).
  bellChibiDinamis,

  /// Slot *drop-in* untuk `assets/rive/numi_mascot.riv` bila tersedia.
  riveCustomNumi,
}

/// Konfigurasi kostum aktif `Numi` dari `Lemari Petualang`.
@immutable
class NumiWardrobeState {
  const NumiWardrobeState({
    this.tema = TemaPakaian.telukPagi,
    this.pakaiTopiBintang = true,
    this.pakaiRanselPeta = true,
    this.pakaiLenteraPijar = true,
    this.aksesorisPulauId,
  });

  final TemaPakaian tema;
  final bool pakaiTopiBintang;
  final bool pakaiRanselPeta;
  final bool pakaiLenteraPijar;
  final String? aksesorisPulauId;

  NumiWardrobeState copyWith({
    TemaPakaian? tema,
    bool? pakaiTopiBintang,
    bool? pakaiRanselPeta,
    bool? pakaiLenteraPijar,
    String? aksesorisPulauId,
    bool hapusAksesorisPulau = false,
  }) => NumiWardrobeState(
    tema: tema ?? this.tema,
    pakaiTopiBintang: pakaiTopiBintang ?? this.pakaiTopiBintang,
    pakaiRanselPeta: pakaiRanselPeta ?? this.pakaiRanselPeta,
    pakaiLenteraPijar: pakaiLenteraPijar ?? this.pakaiLenteraPijar,
    aksesorisPulauId: hapusAksesorisPulau
        ? null
        : (aksesorisPulauId ?? this.aksesorisPulauId),
  );

  Map<String, dynamic> toJson() => {
    'tema': tema.name,
    'pakaiTopiBintang': pakaiTopiBintang,
    'pakaiRanselPeta': pakaiRanselPeta,
    'pakaiLenteraPijar': pakaiLenteraPijar,
    'aksesorisPulauId': aksesorisPulauId,
  };

  factory NumiWardrobeState.fromJson(Map<String, dynamic> json) {
    final temaRaw = json['tema'] as String?;
    final tema = TemaPakaian.values.firstWhere(
      (t) => t.name == temaRaw,
      orElse: () => TemaPakaian.telukPagi,
    );
    return NumiWardrobeState(
      tema: tema,
      pakaiTopiBintang: json['pakaiTopiBintang'] as bool? ?? true,
      pakaiRanselPeta: json['pakaiRanselPeta'] as bool? ?? true,
      pakaiLenteraPijar: json['pakaiLenteraPijar'] as bool? ?? true,
      aksesorisPulauId: json['aksesorisPulauId'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is NumiWardrobeState &&
      other.tema == tema &&
      other.pakaiTopiBintang == pakaiTopiBintang &&
      other.pakaiRanselPeta == pakaiRanselPeta &&
      other.pakaiLenteraPijar == pakaiLenteraPijar &&
      other.aksesorisPulauId == aksesorisPulauId;

  @override
  int get hashCode => Object.hash(
    tema,
    pakaiTopiBintang,
    pakaiRanselPeta,
    pakaiLenteraPijar,
    aksesorisPulauId,
  );
}

/// InheritedWidget ringan agar setiap [NumiMascot] mewarisi `Set Pakaian` aktif
/// tanpa mewajibkan `ProviderScope` di tes widget mandiri.
class NumiWardrobeScope extends InheritedWidget {
  const NumiWardrobeScope({
    super.key,
    required this.lemari,
    this.sedangBicara,
    required super.child,
  });

  final NumiWardrobeState lemari;
  final ValueListenable<bool>? sedangBicara;

  static NumiWardrobeScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NumiWardrobeScope>();

  static NumiWardrobeState lemariOf(BuildContext context) =>
      maybeOf(context)?.lemari ?? const NumiWardrobeState();

  @override
  bool updateShouldNotify(covariant NumiWardrobeScope oldWidget) =>
      oldWidget.lemari != lemari || oldWidget.sedangBicara != sedangBicara;
}

/// Konfigurasi runtime panggung `Numi`.
@immutable
class NumiStageConfig {
  const NumiStageConfig({
    this.backend = NumiRenderBackend.bellChibiDinamis,
    this.sedangBicara = false,
    this.intensitasPijar = 0.85,
    this.interaktif = true,
    this.animasiAktif = true,
  });

  final NumiRenderBackend backend;
  final bool sedangBicara;
  final double intensitasPijar;
  final bool interaktif;
  final bool animasiAktif;

  NumiStageConfig copyWith({
    NumiRenderBackend? backend,
    bool? sedangBicara,
    double? intensitasPijar,
    bool? interaktif,
    bool? animasiAktif,
  }) => NumiStageConfig(
    backend: backend ?? this.backend,
    sedangBicara: sedangBicara ?? this.sedangBicara,
    intensitasPijar: intensitasPijar ?? this.intensitasPijar,
    interaktif: interaktif ?? this.interaktif,
    animasiAktif: animasiAktif ?? this.animasiAktif,
  );

  @override
  bool operator ==(Object other) =>
      other is NumiStageConfig &&
      other.backend == backend &&
      other.sedangBicara == sedangBicara &&
      other.intensitasPijar == intensitasPijar &&
      other.interaktif == interaktif &&
      other.animasiAktif == animasiAktif;

  @override
  int get hashCode => Object.hash(
    backend,
    sedangBicara,
    intensitasPijar,
    interaktif,
    animasiAktif,
  );
}

/// Peristiwa sentuhan anak pada karakter `Numi`.
@immutable
class NumiTapEvent {
  const NumiTapEvent({required this.source});

  final String source;
}
