import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Pil krem kontras tinggi untuk judul `Wilayah`/`Pulau`, penghitung soal
/// (`1/5`), dan teks instruksi singkat agar selalu memenuhi WCAG AA di atas
/// seluruh 12 latar `Pulau` (termasuk senja `T10` dan malam `T12`).
class PilKontras extends StatelessWidget {
  const PilKontras({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    this.warnaLatar,
    this.warnaGaris,
    this.radius = 999,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? warnaLatar;
  final Color? warnaGaris;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: warnaLatar ?? NumiWarna.kartu.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: warnaGaris ?? NumiWarna.garis, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0D2B38),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Tombol tutup (`×`) ber-kapsul krem kontras tinggi (`min 48×48`), selaras
/// dengan `TombolMuteAnak` dan tombol `Lewati` agar tajam di atas langit malam.
class TombolTutupKontras extends StatelessWidget {
  const TombolTutupKontras({
    super.key,
    required this.onPressed,
    this.tooltip = 'Keluar',
  });

  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: NumiWarna.kartu.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: NumiWarna.garis, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F0D2B38),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.close_rounded,
              size: 26,
              color: NumiWarna.tinta,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu krem solid untuk membungkus teks pertanyaan soal, judul sesi, atau
/// ringkasan hasil sehingga terbaca tajam di atas latar 2.5D tanpa menebalkan
/// scrim latar belakang.
class KartuPertanyaanKontras extends StatelessWidget {
  const KartuPertanyaanKontras({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFFEDE7DA), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E0D2B38),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
