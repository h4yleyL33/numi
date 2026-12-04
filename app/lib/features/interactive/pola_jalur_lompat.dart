import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/penjelasan_interaktif.dart';

/// Pola 3: **Jalur Lompat** (garis bilangan urut, lompat maju/mundur, dan
/// animasi 2 penanda ritme bertemu di KPK ≤ 1,2 dtk).
class PolaJalurLompat extends StatelessWidget {
  const PolaJalurLompat({
    super.key,
    required this.spec,
    required this.tahapAksi,
    required this.besarFaseA,
    required this.onKetukAksi,
  });

  final SpecJalurLompat spec;
  final int tahapAksi;
  final bool besarFaseA;
  final VoidCallback onKetukAksi;

  @override
  Widget build(BuildContext context) {
    final aktif = tahapAksi > 0;
    return InkWell(
      onTap: onKetukAksi,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: aktif ? NumiWarna.benar : NumiWarna.garis,
            width: aktif ? 2.2 : 1.4,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (spec.mode == ModeJalurLompat.duaPenandaKpk)
              _jalurKpk(aktif)
            else
              _jalurTunggal(aktif),
            if (spec.simbolAkhir != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: aktif ? NumiWarna.benarMuda : NumiWarna.krem,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  spec.simbolAkhir!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: besarFaseA ? 18 : 16,
                    fontWeight: FontWeight.w900,
                    color: NumiWarna.tinta,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _jalurTunggal(bool aktif) {
    final mundur = spec.mode == ModeJalurLompat.lompatMundur;
    final kiri = math.min(spec.mulai, spec.target);
    final kanan = math.max(spec.mulai, spec.target);
    final titik = <int>[
      for (var v = kiri; v <= kanan; v++) v,
    ];
    // Jaga agar tampilan tetap lapang bila rentang lebar.
    final tampil = titik.length <= 7
        ? titik
        : [
            kiri,
            kiri + (kanan - kiri) ~/ 3,
            kiri + 2 * (kanan - kiri) ~/ 3,
            kanan,
          ];
    return Column(
      children: [
        Text(
          mundur
              ? '⬅️ Lompat mundur ${spec.langkahA}'
              : '➡️ Lompat maju +${spec.langkahA}',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: NumiWarna.malam,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final v in tampil)
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                width: besarFaseA ? 44 : 38,
                height: besarFaseA ? 44 : 38,
                decoration: BoxDecoration(
                  color: aktif && v == spec.target
                      ? NumiWarna.benar
                      : v == spec.mulai
                      ? NumiWarna.cahaya
                      : NumiWarna.krem,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: v == spec.target ? NumiWarna.benar : NumiWarna.garis,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$v',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: aktif && v == spec.target
                        ? Colors.white
                        : NumiWarna.tinta,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _jalurKpk(bool aktif) {
    final a = math.max(1, spec.langkahA);
    final b = math.max(1, spec.langkahB);
    final target = math.max(a, spec.target);
    final kelA = [for (var v = a; v <= target; v += a) v];
    final kelB = [for (var v = b; v <= target; v += b) v];

    Widget baris(String label, List<int> angka, Color warna) => Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w900, color: warna),
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              for (final v in angka.take(8))
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: aktif && v == target
                        ? NumiWarna.cahaya
                        : warna.withValues(alpha: aktif ? 0.18 : 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: aktif && v == target ? NumiWarna.malam : warna,
                      width: aktif && v == target ? 2 : 1,
                    ),
                  ),
                  child: Text(
                    '$v',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: NumiWarna.tinta,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    return Column(
      children: [
        baris(spec.labelA ?? '+$a', kelA, NumiWarna.laut),
        const SizedBox(height: 8),
        baris(spec.labelB ?? '+$b', kelB, NumiWarna.ungu),
      ],
    );
  }
}
