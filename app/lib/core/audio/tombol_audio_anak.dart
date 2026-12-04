import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'layanan_audio_numi.dart';

/// Tombol mute/unmute cepat ramah anak (`🔊`/`🔇`) yang non-destruktif terhadap
/// setelan 3 slider Ruang Wali.
class TombolMuteAnak extends StatelessWidget {
  const TombolMuteAnak({super.key, this.layanan});

  final LayananAudioNumi? layanan;

  @override
  Widget build(BuildContext context) {
    final audio = layanan ?? AudioNumiScope.mungkinDari(context);
    if (audio == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final bisu = audio.preferensi.muteAnak;
        return Tooltip(
          message: bisu ? 'Nyalakan suara' : 'Bisukan suara',
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => unawaited(audio.toggleMuteAnak()),
            child: Container(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: bisu
                    ? NumiWarna.kartu.withValues(alpha: 0.78)
                    : NumiWarna.kartu.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: bisu ? NumiWarna.garis : NumiWarna.cahaya,
                  width: 1.5,
                ),
              ),
              child: Icon(
                bisu ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                size: 24,
                color: bisu ? NumiWarna.tintaPudar : NumiWarna.tinta,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tombol 1-ketuk opsional untuk membacakan soal/langkah lewat TTS offline `id-ID`.
///
/// Sesuai `NFR-006`, otomatis tersembunyi diam-diam bila paket suara offline
/// `id-ID` tidak tersedia di perangkat.
class TombolBacaTeks extends StatelessWidget {
  const TombolBacaTeks({
    super.key,
    required this.onTekan,
    this.layanan,
    this.label = 'Bacakan',
  });

  final VoidCallback onTekan;
  final LayananAudioNumi? layanan;
  final String label;

  @override
  Widget build(BuildContext context) {
    final audio = layanan ?? AudioNumiScope.mungkinDari(context);
    if (audio == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: Listenable.merge([audio, audio.sedangBicara]),
      builder: (context, _) {
        if (!audio.ttsOfflineTersedia || audio.preferensi.suaraEfektif <= 0) {
          return const SizedBox.shrink();
        }
        final bicara = audio.sedangBicara.value;
        return InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () {
            if (bicara) {
              unawaited(audio.hentikanSuara());
            } else {
              onTekan();
            }
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: bicara ? NumiWarna.cahayaMuda : NumiWarna.kartu,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: bicara ? NumiWarna.cahaya : NumiWarna.garis,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  bicara ? Icons.stop_rounded : Icons.record_voice_over_rounded,
                  size: 18,
                  color: NumiWarna.tinta,
                ),
                const SizedBox(width: 6),
                Text(
                  bicara ? 'Hentikan' : label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: NumiWarna.tinta,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
