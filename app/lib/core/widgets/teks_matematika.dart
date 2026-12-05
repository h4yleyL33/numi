import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Menampilkan kalimat matematika. Token dipisah spasi; token berbentuk `a/b`
/// digambar sebagai pecahan bersusun, dan ☐ digambar sebagai kotak kosong.
class TeksMatematika extends StatelessWidget {
  const TeksMatematika(this.kalimat, {super.key, this.ukuran = 40, this.kotak, this.warna});

  final String kalimat;
  final double ukuran;

  /// Pengganti kotak kosong, misalnya DragTarget di soal seret ke kotak.
  final Widget? kotak;
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    final token = kalimat.split(' ').where((t) => t.isNotEmpty).toList();
    final deretAngka =
        token.length >= 4 &&
        token.every((t) => t == '☐' || _angkaSaja.hasMatch(t));
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: deretAngka ? ukuran * 0.32 : ukuran * 0.25,
      runSpacing: 8,
      children: [
        for (var i = 0; i < token.length; i++) ...[
          _bangunToken(
            token[i],
            pakaiKoma: deretAngka && i < token.length - 1,
          ),
        ],
      ],
    );
  }

  Widget _bangunToken(String t, {required bool pakaiKoma}) {
    final isi = t == '☐'
        ? (kotak ?? KotakKosong(ukuran: ukuran))
        : _pecahan.hasMatch(t)
        ? TeksPecahan(t, ukuran: ukuran, warna: warna)
        : Text(
            t,
            style: TextStyle(
              fontSize: ukuran,
              fontWeight: FontWeight.w900,
              color: warna ?? NumiWarna.tinta,
            ),
          );
    if (!pakaiKoma) return isi;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        isi,
        Padding(
          padding: EdgeInsets.only(left: ukuran * 0.06),
          child: Text(
            ',',
            style: TextStyle(
              fontSize: ukuran * 0.85,
              fontWeight: FontWeight.w900,
              color: warna ?? NumiWarna.tintaPudar,
            ),
          ),
        ),
      ],
    );
  }

  static final _pecahan = RegExp(r'^\d+/\d+$');
  static final _angkaSaja = RegExp(r'^\d+$');
}

class KotakKosong extends StatelessWidget {
  const KotakKosong({super.key, required this.ukuran, this.isi, this.sorot = false});

  final double ukuran;
  final String? isi;
  final bool sorot;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      constraints: BoxConstraints(
        minWidth: ukuran * 1.5,
        minHeight: ukuran * 1.55,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: ukuran * 0.22,
        vertical: ukuran * 0.14,
      ),
      decoration: BoxDecoration(
        color: sorot ? NumiWarna.cahayaMuda : (isi == null ? Colors.white : NumiWarna.cahayaMuda.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(ukuran * 0.3),
        border: Border.all(
          color: sorot ? NumiWarna.cahaya : NumiWarna.tintaPudar.withValues(alpha: 0.5),
          width: 3,
          strokeAlign: BorderSide.strokeAlignInside,
        ),
      ),
      child: Center(
        widthFactor: 1,
        child: isi == null
            ? Text('?', style: TextStyle(fontSize: ukuran * 0.8, color: NumiWarna.tintaPudar.withValues(alpha: 0.5), fontWeight: FontWeight.w900))
            : TeksPecahanAtauAngka(isi!, ukuran: ukuran),
      ),
    );
  }
}

/// Satu nilai jawaban, bisa angka biasa atau pecahan.
class TeksPecahanAtauAngka extends StatelessWidget {
  const TeksPecahanAtauAngka(this.teks, {super.key, required this.ukuran, this.warna});

  final String teks;
  final double ukuran;
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    if (TeksMatematika._pecahan.hasMatch(teks)) return TeksPecahan(teks, ukuran: ukuran, warna: warna);
    return Text(
      teks,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: ukuran, fontWeight: FontWeight.w900, color: warna ?? NumiWarna.tinta),
    );
  }
}

class TeksPecahan extends StatelessWidget {
  const TeksPecahan(this.teks, {super.key, required this.ukuran, this.warna});

  final String teks;
  final double ukuran;
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    final bagian = teks.split('/');
    final gaya = TextStyle(
      fontSize: ukuran * 0.62,
      fontWeight: FontWeight.w900,
      height: 1.05,
      color: warna ?? NumiWarna.tinta,
    );
    return Semantics(
      label: '${bagian[0]} per ${bagian[1]}',
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(bagian[0], textAlign: TextAlign.center, style: gaya),
            Container(height: ukuran * 0.07, color: warna ?? NumiWarna.tinta, margin: const EdgeInsets.symmetric(vertical: 2)),
            Text(bagian[1], textAlign: TextAlign.center, style: gaya),
          ],
        ),
      ),
    );
  }
}
