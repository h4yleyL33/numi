import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/teks_matematika.dart';
import '../../core/widgets/tombol_numi.dart';
import '../../data/models/companion_message.dart';
import '../../data/models/soal.dart';
import '../mascot/numi_mascot.dart';

/// Umpan balik langsung setelah siswa mengecek jawaban (FR-005, UC-004).
/// Kalau salah, penjelasan dan jawaban yang benar ikut ditampilkan.
class BannerUmpanBalik extends StatelessWidget {
  const BannerUmpanBalik({
    super.key,
    required this.benar,
    required this.soal,
    required this.onLanjut,
    this.tampilkanXp = true,
    this.labelLanjut = 'Lanjut',
    this.ringkasInteraktif = false,
  });

  final bool benar;
  final Soal soal;
  final VoidCallback onLanjut;
  final bool tampilkanXp;
  final String labelLanjut;

  /// Bila `true`, panggung atas sudah menampilkan `Penjelasan Interaktif`
  /// visual, sehingga banner bawah tidak mengulang paragraf penjelasan.
  final bool ringkasInteraktif;

  static const _pujian = [
    'Hebat!',
    'Tepat sekali!',
    'Keren!',
    'Pintar!',
    'Mantap!',
  ];

  @override
  Widget build(BuildContext context) {
    final warna = benar ? NumiWarna.benar : NumiWarna.salah;
    final judul = benar
        ? _pujian[soal.id.hashCode.abs() % _pujian.length]
        : (ringkasInteraktif ? 'Yuk lihat caranya!' : 'Belum tepat, tidak apa-apa');

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) =>
          Transform.translate(offset: Offset(0, v * 220), child: child),
      child: Container(
        padding: EdgeInsets.fromLTRB(
          20,
          ringkasInteraktif ? 12 : 16,
          20,
          ringkasInteraktif ? 14 : 18,
        ),
        decoration: BoxDecoration(
          color: benar ? NumiWarna.benarMuda : const Color(0xFFFFEFE9),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(
            top: BorderSide(
              color: benar ? NumiWarna.benar : NumiWarna.salah,
              width: 2.5,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  NumiMascot(
                    ukuran: ringkasInteraktif ? 50 : 60,
                    ekspresi: benar
                        ? EkspresiMaskot.senang
                        : EkspresiMaskot.berpikir,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          judul,
                          style: TextStyle(
                            fontSize: ringkasInteraktif ? 19 : 21,
                            fontWeight: FontWeight.w900,
                            color: Color.lerp(warna, Colors.black, 0.25),
                          ),
                        ),
                        if (!benar &&
                            ringkasInteraktif &&
                            soal.jenis != JenisSoal.pasangkan)
                          Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                'Jawaban:',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: NumiWarna.tintaPudar,
                                ),
                              ),
                              TeksPecahanAtauAngka(
                                soal.jawabanBenar,
                                ukuran: 19,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (benar && tampilkanXp)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: NumiWarna.cahaya,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '+${AppConfig.xpPerBenar} XP',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                ],
              ),
              if (!benar && !ringkasInteraktif) ...[
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Jawaban yang benar: ',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (soal.jenis == JenisSoal.pasangkan)
                      const SizedBox.shrink()
                    else
                      TeksPecahanAtauAngka(soal.jawabanBenar, ukuran: 22),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  soal.penjelasan,
                  style: const TextStyle(fontSize: 15.5, height: 1.38),
                ),
              ],
              SizedBox(height: ringkasInteraktif ? 10 : 14),
              TombolNumi(label: labelLanjut, onTap: onLanjut),
            ],
          ),
        ),
      ),
    );
  }
}
