import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/audio/layanan_audio_numi.dart';
import '../../core/audio/tombol_audio_anak.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/penjelasan_interaktif.dart';
import '../../data/models/topik.dart';
import 'pola_jalur_lompat.dart';
import 'pola_meja_benda.dart';
import 'pola_papan_kelompok.dart';
import 'pola_papan_nilai_tempat.dart';
import 'pola_papan_pecahan.dart';

/// Mode penyajian panggung `Penjelasan Interaktif`.
enum ModePenjelasanInteraktif { kenalan, pembahasanSalah, ringkasanSesi }

/// Satu *seam* UI tunggal untuk seluruh **`Penjelasan Interaktif`** di
/// `Kenalan`, pembahasan salah (*In-Place Stage Swap*), dan `PembahasanSesi`.
///
/// Nol `switch (topikId)` — seluruh render dipilih secara deklaratif dari
/// sealed class [SpecManipulatif] dengan profil `Fase A` vs `Fase B–C`.
class PanggungPenjelasanInteraktif extends StatefulWidget {
  const PanggungPenjelasanInteraktif({
    super.key,
    required this.langkah,
    required this.fase,
    required this.mode,
    this.onAksiKetuk,
    this.onStatusTuntas,
    this.onPutarSuara,
  });

  final LangkahPenjelasan langkah;
  final Fase fase;
  final ModePenjelasanInteraktif mode;
  final VoidCallback? onAksiKetuk;
  final ValueChanged<bool>? onStatusTuntas;
  final ValueChanged<LangkahPenjelasan>? onPutarSuara;

  @override
  State<PanggungPenjelasanInteraktif> createState() =>
      _PanggungPenjelasanInteraktifState();
}

class _PanggungPenjelasanInteraktifState
    extends State<PanggungPenjelasanInteraktif> {
  late int _tahapAksi =
      widget.mode == ModePenjelasanInteraktif.ringkasanSesi ? _maksTahap : 0;

  bool get _hitungSatuPerSatu {
    final spec = widget.langkah.spec;
    return widget.mode == ModePenjelasanInteraktif.kenalan &&
        spec is SpecMejaBenda &&
        spec.mode == ModeMejaBenda.hitungUrut;
  }

  int get _maksTahap {
    final spec = widget.langkah.spec;
    if (_hitungSatuPerSatu && spec is SpecMejaBenda) {
      return spec.jumlahA.clamp(1, 20);
    }
    if (spec is SpecPapanPecahan &&
        spec.mode == ModePapanPecahan.samakanLaluGabung) {
      return 2;
    }
    return 1;
  }

  int get _langkahTombolAksi {
    final spec = widget.langkah.spec;
    if (_hitungSatuPerSatu && spec is SpecMejaBenda && spec.jumlahA > 5) {
      return (spec.jumlahA / 3).ceil();
    }
    return 1;
  }

  bool get _sudahTuntas => _tahapAksi >= _maksTahap;

  @override
  void didUpdateWidget(covariant PanggungPenjelasanInteraktif oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.langkah != widget.langkah) {
      _tahapAksi = widget.mode == ModePenjelasanInteraktif.ringkasanSesi
          ? _maksTahap
          : 0;
    }
  }

  void _ketukAksi({int loncat = 1}) {
    unawaited(
      AudioNumiScope.mungkinDari(context)?.putarSfx(SfxNumi.langkahManipulatif),
    );
    setState(() {
      if (_tahapAksi >= _maksTahap) {
        // Setelah tuntas, ketukan berikutnya mengulang dari awal (0) agar
        // anak selalu melihat perubahan visual yang jelas saat mencoba ulang.
        _tahapAksi = 0;
      } else {
        _tahapAksi = (_tahapAksi + loncat).clamp(0, _maksTahap);
      }
    });
    widget.onAksiKetuk?.call();
    widget.onStatusTuntas?.call(_sudahTuntas);
  }

  @override
  Widget build(BuildContext context) {
    final faseA = widget.fase == Fase.a;
    final ringkas = widget.mode == ModePenjelasanInteraktif.ringkasanSesi;
    final spec = widget.langkah.spec;

    final panggung = switch (spec) {
      SpecMejaBenda s => PolaMejaBenda(
        spec: s,
        tahapAksi: _tahapAksi,
        besarFaseA: faseA,
        hitungSatuPerSatu: _hitungSatuPerSatu,
        onKetukAksi: () => _ketukAksi(loncat: _langkahTombolAksi),
        onKetukBenda: () => _ketukAksi(loncat: 1),
      ),
      SpecPapanNilaiTempat s => PolaPapanNilaiTempat(
        spec: s,
        tahapAksi: _tahapAksi,
        besarFaseA: faseA,
        onKetukAksi: _ketukAksi,
      ),
      SpecJalurLompat s => PolaJalurLompat(
        spec: s,
        tahapAksi: _tahapAksi,
        besarFaseA: faseA,
        onKetukAksi: _ketukAksi,
      ),
      SpecPapanKelompok s => PolaPapanKelompok(
        spec: s,
        tahapAksi: _tahapAksi,
        besarFaseA: faseA,
        onKetukAksi: _ketukAksi,
      ),
      SpecPapanPecahan s => PolaPapanPecahan(
        spec: s,
        tahapAksi: _tahapAksi,
        besarFaseA: faseA,
        onKetukAksi: _ketukAksi,
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!ringkas)
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.langkah.teksPendek,
                  style: TextStyle(
                    fontSize: faseA ? 18 : 15.5,
                    fontWeight: FontWeight.w800,
                    color: NumiWarna.tinta,
                    height: 1.35,
                  ),
                ),
              ),
              if (widget.onPutarSuara != null)
                IconButton(
                  tooltip: 'Dengarkan panduan',
                  onPressed: () => widget.onPutarSuara!(widget.langkah),
                  icon: const Icon(
                    Icons.volume_up_rounded,
                    color: NumiWarna.malam,
                  ),
                )
              else
                TombolBacaTeks(
                  label: 'Dengar',
                  onTekan: () {
                    final audio = AudioNumiScope.mungkinDari(context);
                    final teks = widget.langkah.teksPendek;
                    unawaited(
                      audio?.bacakanTeks(
                        teks,
                        fase: widget.fase,
                        paksaManual: true,
                      ),
                    );
                  },
                ),
            ],
          ),
        if (!ringkas) const SizedBox(height: 10),
        panggung,
        if (!ringkas && widget.langkah.labelAksi != null) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: faseA ? 56 : 48,
            child: FilledButton.tonalIcon(
              onPressed: () => _ketukAksi(loncat: _langkahTombolAksi),
              style: FilledButton.styleFrom(
                backgroundColor: _sudahTuntas
                    ? NumiWarna.benarMuda
                    : NumiWarna.cahayaMuda,
                foregroundColor: NumiWarna.tinta,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: Icon(
                _sudahTuntas
                    ? Icons.check_circle_rounded
                    : Icons.touch_app_rounded,
              ),
              label: Text(
                widget.langkah.labelAksi!,
                style: TextStyle(
                  fontSize: faseA ? 17 : 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
        if (widget.mode == ModePenjelasanInteraktif.kenalan &&
            _sudahTuntas) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: NumiWarna.benarMuda.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Hebat! Tekan tombol di bawah untuk lanjut, atau ketuk lagi untuk mengulang.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: NumiWarna.tinta,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
