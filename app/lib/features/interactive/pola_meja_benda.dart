import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/penjelasan_interaktif.dart';

/// Pola 1: **Meja Benda** (ketuk hitung, banding 2 kumpulan, gabung, ambil/coret, fokus 1 pasangan).
class PolaMejaBenda extends StatelessWidget {
  const PolaMejaBenda({
    super.key,
    required this.spec,
    required this.tahapAksi,
    required this.besarFaseA,
    required this.onKetukAksi,
    this.hitungSatuPerSatu = false,
    this.onKetukBenda,
  });

  final SpecMejaBenda spec;
  final int tahapAksi;
  final bool besarFaseA;
  final VoidCallback onKetukAksi;
  final bool hitungSatuPerSatu;
  final VoidCallback? onKetukBenda;

  @override
  Widget build(BuildContext context) {
    final aktif = tahapAksi > 0;
    final totalHitung = spec.jumlahA.clamp(1, 20);
    final modeUrutBertahap =
        spec.mode == ModeMejaBenda.hitungUrut && hitungSatuPerSatu;
    final terhitungBertahap = modeUrutBertahap
        ? tahapAksi.clamp(0, totalHitung)
        : (aktif ? totalHitung : 0);
    final tuntas = modeUrutBertahap
        ? terhitungBertahap >= totalHitung
        : aktif;
    final ukuranIkon = besarFaseA ? 30.0 : 24.0;

    return InkWell(
      onTap: modeUrutBertahap ? (onKetukBenda ?? onKetukAksi) : onKetukAksi,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: tuntas ? NumiWarna.benar : NumiWarna.garis,
            width: tuntas ? 2.2 : 1.4,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (modeUrutBertahap) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tuntas ? NumiWarna.benarMuda : NumiWarna.cahayaMuda,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$terhitungBertahap / $totalHitung',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: NumiWarna.tinta,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            switch (spec.mode) {
              ModeMejaBenda.hitungUrut => _gridBenda(
                spec.jumlahA,
                spec.ikonBenda,
                ukuranIkon,
                terhitung: terhitungBertahap,
                bendaInteraktif: modeUrutBertahap,
                onTapBenda: onKetukBenda ?? onKetukAksi,
              ),
              ModeMejaBenda.bandingDuaKumpulan => _bandingDua(
                ukuranIkon,
                aktif,
              ),
              ModeMejaBenda.gabungDuaKelompok => _gabung(ukuranIkon, aktif),
              ModeMejaBenda.ambilCoret => _ambilCoret(ukuranIkon, aktif),
              ModeMejaBenda.ambilLaluBanding => _ambilLaluBanding(
                ukuranIkon,
                aktif,
              ),
              ModeMejaBenda.fokusPasangan => _fokusPasangan(ukuranIkon, aktif),
            },
            if (spec.simbolAkhir != null) ...[
              const SizedBox(height: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tuntas ? NumiWarna.benarMuda : NumiWarna.krem,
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

  Widget _gridBenda(
    int jumlah,
    String ikon,
    double ukuran, {
    int terhitung = 0,
    int dicoret = 0,
    bool bendaInteraktif = false,
    VoidCallback? onTapBenda,
  }) {
    final tampil = jumlah.clamp(0, 20);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < tampil; i++)
          GestureDetector(
            onTap: bendaInteraktif ? onTapBenda : null,
            child: AnimatedScale(
              scale: bendaInteraktif
                  ? (i < terhitung ? 1.06 : 0.94)
                  : 1.0,
              duration: const Duration(milliseconds: 220),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: EdgeInsets.all(bendaInteraktif ? 6 : 4),
                decoration: BoxDecoration(
                  color: i >= tampil - dicoret
                      ? NumiWarna.salahMuda
                      : (i < terhitung ? NumiWarna.cahayaMuda : NumiWarna.krem),
                  borderRadius: BorderRadius.circular(12),
                  border: bendaInteraktif
                      ? Border.all(
                          color: i < terhitung
                              ? NumiWarna.cahaya
                              : NumiWarna.garis,
                          width: i < terhitung ? 2 : 1.2,
                        )
                      : null,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: i >= tampil - dicoret ? 0.35 : 1.0,
                      child: Text(ikon, style: TextStyle(fontSize: ukuran)),
                    ),
                    if (i < terhitung && i < tampil - dicoret)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: NumiWarna.malam,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    if (i >= tampil - dicoret)
                      const Icon(
                        Icons.close_rounded,
                        color: NumiWarna.tintaPudar,
                        size: 22,
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _bandingDua(double ukuran, bool aktif) {
    final a = spec.jumlahA;
    final b = spec.jumlahB;
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: aktif && a >= b
                  ? NumiWarna.benarMuda.withValues(alpha: 0.7)
                  : NumiWarna.krem,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  '$a',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                _gridBenda(a, spec.ikonBenda, ukuran * 0.78),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: AnimatedScale(
            scale: aktif ? 1.2 : 0.95,
            duration: const Duration(milliseconds: 280),
            child: CircleAvatar(
              radius: 20,
              backgroundColor: aktif ? NumiWarna.cahaya : NumiWarna.garis,
              child: Text(
                spec.tandaBanding ?? '?',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: NumiWarna.tinta,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: aktif && b >= a
                  ? NumiWarna.benarMuda.withValues(alpha: 0.7)
                  : NumiWarna.krem,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  '$b',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                _gridBenda(b, spec.ikonBenda, ukuran * 0.78),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _gabung(double ukuran, bool aktif) {
    if (aktif) {
      return _gridBenda(
        spec.jumlahA + spec.jumlahB,
        spec.ikonBenda,
        ukuran * 0.9,
        terhitung: spec.jumlahA + spec.jumlahB,
      );
    }
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: NumiWarna.krem,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  '${spec.jumlahA}',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                _gridBenda(spec.jumlahA, spec.ikonBenda, ukuran * 0.8),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '+',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: NumiWarna.krem,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(
                  '${spec.jumlahB}',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                _gridBenda(spec.jumlahB, spec.ikonBenda, ukuran * 0.8),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _ambilCoret(double ukuran, bool aktif) => _gridBenda(
    spec.jumlahA,
    spec.ikonBenda,
    ukuran * 0.9,
    terhitung: aktif ? (spec.jumlahA - spec.jumlahB).clamp(0, spec.jumlahA) : 0,
    dicoret: aktif ? spec.jumlahB : 0,
  );

  Widget _ambilLaluBanding(double ukuran, bool aktif) {
    final sisa = (spec.jumlahA - spec.jumlahB).clamp(0, 20);
    return Column(
      children: [
        _ambilCoret(ukuran * 0.82, aktif),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Chip(label: Text('Sisa: $sisa')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                spec.tandaBanding ?? '=',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Chip(label: Text('Banding: ${spec.jumlahC}')),
          ],
        ),
      ],
    );
  }

  Widget _fokusPasangan(double ukuran, bool aktif) => Column(
    children: [
      _gridBenda(
        spec.jumlahA,
        spec.ikonBenda,
        ukuran * 0.9,
        terhitung: aktif ? spec.jumlahA : 0,
      ),
      if (spec.ringkasanPasangan.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final (i, teks) in spec.ringkasanPasangan.indexed)
              Chip(
                backgroundColor: i == 0
                    ? NumiWarna.cahayaMuda
                    : NumiWarna.krem,
                label: Text(
                  teks,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
          ],
        ),
      ],
    ],
  );
}
