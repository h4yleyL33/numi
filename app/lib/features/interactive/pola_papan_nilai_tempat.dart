import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/tanggal.dart';
import '../../data/models/penjelasan_interaktif.dart';

/// Pola 2: **Papan Nilai Tempat & Susun Kolom** (termasuk kulit Rupiah `modeUang`).
class PolaPapanNilaiTempat extends StatelessWidget {
  const PolaPapanNilaiTempat({
    super.key,
    required this.spec,
    required this.tahapAksi,
    required this.besarFaseA,
    required this.onKetukAksi,
  });

  final SpecPapanNilaiTempat spec;
  final int tahapAksi;
  final bool besarFaseA;
  final VoidCallback onKetukAksi;

  String _fmt(int n) => spec.modeUang ? 'Rp${formatAngka(n)}' : formatAngka(n);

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
            switch (spec.mode) {
              ModeNilaiTempat.ikatPuluhan => _ikatPuluhan(aktif),
              ModeNilaiTempat.balokPuluhanSatuan ||
              ModeNilaiTempat.uraiPuluhanSatuan => _balokPuluhanSatuan(aktif),
              ModeNilaiTempat.bandingPuluhan => _bandingPuluhan(aktif),
              ModeNilaiTempat.bandingEmpatBar => _bandingEmpatBar(aktif),
              ModeNilaiTempat.susunKolom ||
              ModeNilaiTempat.susunKali ||
              ModeNilaiTempat.susunLaluBanding => _susunKolom(aktif),
            },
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

  Widget _ikatPuluhan(bool aktif) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 350),
    child: aktif
        ? Column(
            key: const ValueKey('terikat'),
            children: [
              Container(
                width: 180,
                height: 36,
                decoration: BoxDecoration(
                  color: NumiWarna.cahaya,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: NumiWarna.tinta, width: 1.5),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '1 Batang Puluhan (10)',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: NumiWarna.tinta,
                  ),
                ),
              ),
            ],
          )
        : Wrap(
            key: const ValueKey('lepas'),
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < 10; i++)
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: NumiWarna.cahayaMuda,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: NumiWarna.cahaya),
                  ),
                  alignment: Alignment.center,
                  child: const Text('🥥', style: TextStyle(fontSize: 15)),
                ),
            ],
          ),
  );

  Widget _balokPuluhanSatuan(bool aktif) {
    final pul = (spec.angkaA ~/ 10).clamp(0, 9);
    final sat = spec.angkaA % 10;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: aktif ? NumiWarna.cahayaMuda.withValues(alpha: 0.6) : NumiWarna.krem,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  'Puluhan (${pul * 10})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  alignment: WrapAlignment.center,
                  children: [
                    for (var i = 0; i < pul; i++)
                      Container(
                        width: 14,
                        height: 44,
                        decoration: BoxDecoration(
                          color: NumiWarna.cahaya,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: NumiWarna.tinta),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: aktif ? NumiWarna.benarMuda.withValues(alpha: 0.6) : NumiWarna.krem,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  'Satuan ($sat)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  alignment: WrapAlignment.center,
                  children: [
                    for (var i = 0; i < sat; i++)
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: NumiWarna.benar,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _bandingPuluhan(bool aktif) {
    Widget sisi(int nilai, bool menonjol) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: menonjol ? NumiWarna.benarMuda : NumiWarna.krem,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              '$nilai',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            Text(
              '${nilai ~/ 10} puluhan · ${nilai % 10} satuan',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: NumiWarna.tintaPudar),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        sisi(spec.angkaA, aktif && spec.angkaA >= spec.angkaB),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: CircleAvatar(
            backgroundColor: aktif ? NumiWarna.cahaya : NumiWarna.garis,
            child: Text(
              spec.tandaBanding ?? '?',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 20,
                color: NumiWarna.tinta,
              ),
            ),
          ),
        ),
        sisi(spec.angkaB, aktif && spec.angkaB >= spec.angkaA),
      ],
    );
  }

  Widget _bandingEmpatBar(bool aktif) {
    final daftar = spec.daftarBar.isEmpty ? [spec.angkaA] : spec.daftarBar;
    final maks = daftar.reduce((a, b) => a > b ? a : b).clamp(1, 100);
    return Column(
      children: [
        for (final v in daftar)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    '$v',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                Expanded(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (v / maks).clamp(0.12, 1.0),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 22,
                      decoration: BoxDecoration(
                        color: aktif && v == spec.angkaA
                            ? NumiWarna.benar
                            : NumiWarna.cahayaMuda,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _susunKolom(bool aktif) {
    final hasil = switch (spec.operatorSimbol) {
      '-' => spec.angkaA - spec.angkaB,
      '×' => spec.angkaA * spec.angkaB,
      _ => spec.angkaA + spec.angkaB,
    };
    return Column(
      children: [
        if (spec.modeUang)
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text(
              '🪙 Susun Kolom Rupiah',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: NumiWarna.tintaPudar,
              ),
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: NumiWarna.krem,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _fmt(spec.angkaA),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              Text(
                '${spec.operatorSimbol} ${_fmt(spec.angkaB)}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              const Divider(thickness: 2, color: NumiWarna.tinta),
              AnimatedOpacity(
                opacity: aktif ? 1.0 : 0.45,
                duration: const Duration(milliseconds: 280),
                child: Text(
                  aktif ? _fmt(hasil) : '?',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                    color: aktif ? NumiWarna.benar : NumiWarna.tintaPudar,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (spec.mode == ModeNilaiTempat.susunLaluBanding) ...[
          const SizedBox(height: 8),
          Text(
            '${_fmt(hasil)}  ${spec.tandaBanding ?? '='}  ${_fmt(spec.angkaC)}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ],
      ],
    );
  }
}
