import 'package:flutter/material.dart';

import '../../data/models/companion_message.dart';
import 'numi_mascot_contract.dart';
import 'numi_mascot_stage.dart';

/// Karakter **Numi** (gaya Bell-Chibi Dinamis) bersama kunang-kunang **Pijar**.
///
/// Membungkus satu *seam* tunggal [NumiMascotStage] agar seluruh layar
/// eksisting tetap kompatibel tanpa perlu mengubah pemanggilnya.
class NumiMascot extends StatelessWidget {
  const NumiMascot({
    super.key,
    this.ekspresi = EkspresiMaskot.senang,
    this.ukuran = 120,
    this.melayang = true,
    this.sedangBicara = false,
    this.modeDiam = false,
    this.interaktif,
    this.lemari,
    this.jumpTriggerEpoch = 0,
    this.onTap,
  });

  final EkspresiMaskot ekspresi;
  final double ukuran;
  final bool melayang;
  final bool sedangBicara;
  final bool modeDiam;
  final bool? interaktif;
  final NumiWardrobeState? lemari;
  final int jumpTriggerEpoch;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pakaiIdle =
        modeDiam || (!melayang && ekspresi == EkspresiMaskot.senang);
    final pose = ekspresiNumiDariMaskot(ekspresi, modeDiam: pakaiIdle);
    final intensitasPijar = switch (pose) {
      EkspresiNumi.mengantuk => 0.35,
      EkspresiNumi.sedih => 0.5,
      EkspresiNumi.senang || EkspresiNumi.semangat || EkspresiNumi.bangga =>
        1.0,
      _ => 0.85,
    };
    final bisaDisentuh = interaktif ?? (ukuran >= 72);

    return Semantics(
      label: 'Numi teman petualang',
      child: SizedBox.square(
        dimension: ukuran,
        child: NumiMascotStage(
          ekspresi: pose,
          lemari: lemari,
          jumpTriggerEpoch: jumpTriggerEpoch,
          config: NumiStageConfig(
            sedangBicara: sedangBicara,
            intensitasPijar: intensitasPijar,
            interaktif: bisaDisentuh,
          ),
          onTapNumi: onTap == null ? null : (_) => onTap!(),
        ),
      ),
    );
  }
}
