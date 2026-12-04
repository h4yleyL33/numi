import 'package:flutter/material.dart';

import 'numi_interactive_25d_rig.dart';
import 'numi_mascot_contract.dart';

/// Satu *deep-module seam* tunggal untuk merender karakter **Numi** dan
/// kunang-kunang **Pijar** di seluruh layar (`Samudra Angka`, `Intro Pulau`,
/// `Kenalan`, `Lesson`, `Mastery`, dan `Lemari Petualang`).
///
/// Layar fitur hanya bergantung pada widget ini dan [NumiWardrobeState],
/// bukan langsung ke perender vektor maupun runtime Rive.
class NumiMascotStage extends StatelessWidget {
  const NumiMascotStage({
    super.key,
    this.ekspresi = EkspresiNumi.idle,
    this.lemari,
    this.config = const NumiStageConfig(),
    this.jumpTriggerEpoch = 0,
    this.onTapNumi,
  });

  final EkspresiNumi ekspresi;
  final NumiWardrobeState? lemari;
  final NumiStageConfig config;
  final int jumpTriggerEpoch;
  final ValueChanged<NumiTapEvent>? onTapNumi;

  @override
  Widget build(BuildContext context) {
    final lemariAktif = lemari ?? NumiWardrobeScope.lemariOf(context);
    final sumberBicara = NumiWardrobeScope.maybeOf(context)?.sedangBicara;

    Widget bangunRig(bool bicaraGlobal) {
      final cfg = bicaraGlobal && !config.sedangBicara
          ? config.copyWith(sedangBicara: true)
          : config;
      // Saat `assets/rive/numi_mascot.riv` tersedia kelak, cabang
      // `NumiRenderBackend.riveCustomNumi` dapat diarahkan ke adaptor Rive
      // tanpa mengubah satu pun layar pemanggil.
      return NumiInteractive25DRig(
        ekspresi: ekspresi,
        lemari: lemariAktif,
        config: cfg,
        jumpTriggerEpoch: jumpTriggerEpoch,
        onTapNumi: onTapNumi,
      );
    }

    if (sumberBicara != null) {
      return ValueListenableBuilder<bool>(
        valueListenable: sumberBicara,
        builder: (context, bicara, _) => bangunRig(bicara),
      );
    }
    return bangunRig(false);
  }
}
