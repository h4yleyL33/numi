import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/tanggal.dart';
import '../../data/models/penjelasan_interaktif.dart';

/// Pola 4: **Papan Kelompok & Bagi Rata** (array perkalian, bagi rata piring,
/// belanja Rupiah `n × harga`, dan paket buah sama rata FPB).
class PolaPapanKelompok extends StatelessWidget {
  const PolaPapanKelompok({
    super.key,
    required this.spec,
    required this.tahapAksi,
    required this.besarFaseA,
    required this.onKetukAksi,
  });

  final SpecPapanKelompok spec;
  final int tahapAksi;
  final bool besarFaseA;
  final VoidCallback onKetukAksi;

  @override
  Widget build(BuildContext context) {
    final aktif = tahapAksi > 0;
    final wadahTampil = spec.jumlahWadah.clamp(1, 6);
    final isiTampil = spec.isiPerWadah.clamp(1, 6);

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
            if (spec.mode == ModePapanKelompok.belanjaRupiah)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < wadahTampil; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: aktif ? NumiWarna.cahayaMuda : NumiWarna.krem,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: NumiWarna.cahaya),
                      ),
                      child: Column(
                        children: [
                          Text(
                            spec.ikonA,
                            style: const TextStyle(fontSize: 22),
                          ),
                          Text(
                            'Rp${formatAngka(spec.hargaSatuan)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              )
            else if (spec.mode == ModePapanKelompok.tautanBerulang)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (var i = 0; i < spec.jumlahWadah; i++) ...[
                    if (i > 0)
                      const Text(
                        '+',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: aktif ? NumiWarna.cahayaMuda : NumiWarna.krem,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${spec.isiPerWadah}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ],
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (var w = 0; w < wadahTampil; w++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: aktif && w == 0
                            ? NumiWarna.benarMuda
                            : NumiWarna.krem,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: aktif && w == 0
                              ? NumiWarna.benar
                              : NumiWarna.garis,
                          width: aktif && w == 0 ? 2 : 1.2,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${spec.labelWadah} ${w + 1}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: NumiWarna.tintaPudar,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (spec.mode == ModePapanKelompok.paketFpb)
                            Text(
                              '${spec.isiPerWadah}${spec.ikonA} + ${spec.isiKeduaPerWadah}${spec.ikonB ?? '🟡'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            )
                          else if (spec.isiPerWadah <= 6)
                            Text(
                              spec.ikonA * isiTampil,
                              style: TextStyle(fontSize: besarFaseA ? 18 : 15),
                            )
                          else
                            Text(
                              '${spec.isiPerWadah} ${spec.ikonA}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (spec.jumlahWadah > wadahTampil)
                    Chip(
                      label: Text(
                        '+${spec.jumlahWadah - wadahTampil} ${spec.labelWadah} lagi',
                      ),
                    ),
                ],
              ),
            if (spec.mode == ModePapanKelompok.arrayBolakBalik && aktif) ...[
              const SizedBox(height: 8),
              Text(
                '${spec.jumlahWadah} × ${spec.isiPerWadah} = ${spec.jumlahWadah * spec.isiPerWadah}   ↔   '
                '${spec.jumlahWadah * spec.isiPerWadah} : ${spec.jumlahWadah} = ${spec.isiPerWadah}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: NumiWarna.malam,
                ),
              ),
            ],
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
            if (spec.mode == ModePapanKelompok.paketFpb && !aktif)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Total: ${spec.jumlahWadah * math.max(1, spec.isiPerWadah)} ${spec.ikonA} & '
                  '${spec.jumlahWadah * math.max(1, spec.isiKeduaPerWadah)} ${spec.ikonB ?? '🟡'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: NumiWarna.tintaPudar,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
