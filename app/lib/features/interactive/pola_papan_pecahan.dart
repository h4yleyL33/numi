import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/penjelasan_interaktif.dart';

/// Pola 5: **Papan Potong Pecahan** (lingkaran potong, 2 pita banding,
/// belah pecahan senilai, samakan penyebut + gabung/ambil).
class PolaPapanPecahan extends StatelessWidget {
  const PolaPapanPecahan({
    super.key,
    required this.spec,
    required this.tahapAksi,
    required this.besarFaseA,
    required this.onKetukAksi,
  });

  final SpecPapanPecahan spec;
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
            switch (spec.mode) {
              ModePapanPecahan.potongLingkaran => _lingkaran(aktif),
              ModePapanPecahan.bandingDuaPita => _bandingPita(aktif, false),
              ModePapanPecahan.samakanLaluBanding => _bandingPita(aktif, true),
              ModePapanPecahan.belahSenilai => _belahSenilai(aktif),
              ModePapanPecahan.gabungPenyebutSama => _operasiPita(aktif, true),
              ModePapanPecahan.ambilPenyebutSama => _operasiPita(aktif, false),
              ModePapanPecahan.samakanLaluGabung => _samakanLaluGabung(aktif),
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

  Widget _lingkaran(bool aktif) => SizedBox.square(
    dimension: besarFaseA ? 132 : 112,
    child: CustomPaint(
      painter: _PelukisLingkaranPecahan(
        pembilang: spec.pembilangA,
        penyebut: math.max(1, spec.penyebutA),
        terpotong: aktif,
      ),
    ),
  );

  Widget _pita({
    required String label,
    required int pembilang,
    required int penyebut,
    required Color warna,
    int jumlahDiambil = 0,
  }) {
    final d = math.max(1, penyebut);
    return Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Row(
              children: [
                for (var i = 0; i < d; i++)
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      height: besarFaseA ? 34 : 28,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: i < pembilang - jumlahDiambil
                            ? warna
                            : (i < pembilang
                                  ? NumiWarna.salahMuda
                                  : NumiWarna.krem),
                        border: Border.all(color: NumiWarna.tinta, width: 1.1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _bandingPita(bool aktif, bool samakan) {
    final kA = samakan && aktif ? math.max(1, spec.penyebutB) : 1;
    final kB = samakan && aktif ? math.max(1, spec.penyebutA) : 1;
    final pA = spec.pembilangA * kA;
    final dA = math.max(1, spec.penyebutA) * kA;
    final pB = spec.pembilangB * kB;
    final dB = math.max(1, spec.penyebutB) * kB;
    return Column(
      children: [
        _pita(label: '$pA/$dA', pembilang: pA, penyebut: dA, warna: NumiWarna.cahaya),
        const SizedBox(height: 8),
        _pita(label: '$pB/$dB', pembilang: pB, penyebut: dB, warna: NumiWarna.langit),
      ],
    );
  }

  Widget _belahSenilai(bool aktif) {
    final k = aktif ? math.max(2, spec.faktorPengali) : 1;
    final p = spec.pembilangA * k;
    final d = math.max(1, spec.penyebutA) * k;
    return Column(
      children: [
        _pita(
          label: '${spec.pembilangA}/${spec.penyebutA}',
          pembilang: spec.pembilangA,
          penyebut: spec.penyebutA,
          warna: NumiWarna.cahaya,
        ),
        const SizedBox(height: 8),
        _pita(label: '$p/$d', pembilang: p, penyebut: d, warna: NumiWarna.benar),
      ],
    );
  }

  Widget _operasiPita(bool aktif, bool tambah) {
    final d = math.max(1, spec.penyebutA);
    if (tambah) {
      final total = aktif ? (spec.pembilangA + spec.pembilangB) : spec.pembilangA;
      return _pita(
        label: '$total/$d',
        pembilang: total.clamp(0, d),
        penyebut: d,
        warna: NumiWarna.benar,
      );
    }
    return _pita(
      label: aktif
          ? '${spec.pembilangA - spec.pembilangB}/$d'
          : '${spec.pembilangA}/$d',
      pembilang: spec.pembilangA.clamp(0, d),
      penyebut: d,
      warna: NumiWarna.cahaya,
      jumlahDiambil: aktif ? spec.pembilangB : 0,
    );
  }

  Widget _samakanLaluGabung(bool aktif) {
    final k = math.max(1, spec.faktorPengali);
    final d2 = math.max(1, spec.penyebutB);
    final pA2 = spec.pembilangA * k;
    final gabung = tahapAksi >= 2;
    return Column(
      children: [
        _pita(
          label: aktif ? '$pA2/$d2' : '${spec.pembilangA}/${spec.penyebutA}',
          pembilang: aktif ? pA2 : spec.pembilangA,
          penyebut: aktif ? d2 : spec.penyebutA,
          warna: NumiWarna.cahaya,
        ),
        const SizedBox(height: 8),
        if (gabung)
          _pita(
            label: '${pA2 + spec.pembilangB}/$d2',
            pembilang: (pA2 + spec.pembilangB).clamp(0, d2),
            penyebut: d2,
            warna: NumiWarna.benar,
          )
        else
          _pita(
            label: '${spec.pembilangB}/$d2',
            pembilang: spec.pembilangB,
            penyebut: d2,
            warna: NumiWarna.langit,
          ),
      ],
    );
  }
}

class _PelukisLingkaranPecahan extends CustomPainter {
  const _PelukisLingkaranPecahan({
    required this.pembilang,
    required this.penyebut,
    required this.terpotong,
  });

  final int pembilang;
  final int penyebut;
  final bool terpotong;

  @override
  void paint(Canvas canvas, Size size) {
    final pusat = size.center(Offset.zero);
    final r = size.width * 0.45;
    final kotak = Rect.fromCircle(center: pusat, radius: r);
    final sudut = 2 * math.pi / penyebut;

    for (var i = 0; i < penyebut; i++) {
      final mulai = -math.pi / 2 + i * sudut;
      final diwarnai = i < pembilang;
      canvas.drawArc(
        kotak,
        mulai,
        sudut,
        true,
        Paint()
          ..color = diwarnai
              ? (terpotong ? NumiWarna.benar : NumiWarna.cahaya)
              : NumiWarna.krem,
      );
      if (terpotong || penyebut > 1) {
        canvas.drawArc(
          kotak,
          mulai,
          sudut,
          true,
          Paint()
            ..color = NumiWarna.tinta
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PelukisLingkaranPecahan old) =>
      old.pembilang != pembilang ||
      old.penyebut != penyebut ||
      old.terpotong != terpotong;
}
