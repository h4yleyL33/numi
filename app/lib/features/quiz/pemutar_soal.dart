import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/audio/layanan_audio_numi.dart';
import '../../core/audio/tombol_audio_anak.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bilah_progres.dart';
import '../../core/widgets/lapisan_vfx_numi.dart';
import '../../core/widgets/permukaan_kontras.dart';
import '../../core/widgets/tombol_numi.dart';
import '../../data/content/daftar_topik.dart';
import '../../data/models/catatan_belajar.dart';
import '../../data/models/soal.dart';
import '../../data/models/topik.dart';
import '../feedback/banner_umpan_balik.dart';
import '../interactive/panggung_penjelasan_interaktif.dart';
import 'tampilan_soal.dart';

/// Menjalankan serangkaian soal: tampilkan, cek, beri umpan balik, lanjut.
class PemutarSoal extends StatefulWidget {
  const PemutarSoal({
    super.key,
    required this.soal,
    required this.konteks,
    required this.onSelesai,
    this.umpanBalik = true,
    this.judul,
    this.nomorAwal = 0,
    this.perkiraanTotal,
    this.onJawab,
    this.simpanJawaban,
    this.jawabanAwal = const [],
    this.menungguLanjut = false,
    this.simpanLanjut,
  });

  final List<Soal> soal;
  final KonteksJawaban konteks;
  final ValueChanged<List<Jawaban>> onSelesai;

  /// Hanya berlaku pada lesson. Tes selalu menunda pembahasan sampai blok selesai.
  final bool umpanBalik;
  final String? judul;
  final int nomorAwal;
  final int? perkiraanTotal;
  final ValueChanged<Jawaban>? onJawab;
  final Future<void> Function(Jawaban)? simpanJawaban;
  final List<Jawaban> jawabanAwal;
  final bool menungguLanjut;
  final Future<void> Function(int indeks)? simpanLanjut;

  @override
  State<PemutarSoal> createState() => _PemutarSoalState();
}

class _PemutarSoalState extends State<PemutarSoal> {
  late final _jawaban = [...widget.jawabanAwal];
  late int _indeks = _jawaban.length - (widget.menungguLanjut ? 1 : 0);
  String? _pilihan;
  late bool _sudahCek = widget.menungguLanjut;
  bool _tuntas = false;
  bool _menyimpan = false;
  bool _gagalSimpan = false;
  bool _gagalLanjut = false;
  Jawaban? _tertunda;
  int _vfxBenarEpoch = 0;
  int _vfxBatalEpoch = 0;
  int _benarBeruntun = 0;
  LayananAudioNumi? _audioTerakhir;

  bool get _umpanBalik =>
      widget.konteks == KonteksJawaban.lesson && widget.umpanBalik;

  Soal get _soal => widget.soal[_indeks];

  Fase get _faseSoal =>
      daftarTopik
          .where((t) => t.id.toUpperCase() == _soal.topikId.toUpperCase())
          .firstOrNull
          ?.fase ??
      Fase.a;

  String get _teksBacaanSoal {
    final kalimat = _soal.kalimat;
    if (kalimat == null || kalimat.trim().isEmpty) return _soal.pertanyaan;
    return '${_soal.pertanyaan}. $kalimat';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bacaSoalOtomatisJikaSesuai();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioTerakhir = AudioNumiScope.mungkinDari(context);
  }

  @override
  void dispose() {
    unawaited(_audioTerakhir?.hentikanSuara());
    super.dispose();
  }

  void _bacaSoalOtomatisJikaSesuai() {
    if (_sudahCek || _tuntas) return;
    final audio = AudioNumiScope.mungkinDari(context);
    if (audio == null) return;
    unawaited(
      audio.bacakanTeks(
        _teksBacaanSoal,
        fase: _faseSoal,
        dariDiagnostic: widget.konteks == KonteksJawaban.diagnostic,
      ),
    );
  }

  Future<void> _cek() async {
    final pilihan = _pilihan;
    if (pilihan == null || _sudahCek || _tuntas || _menyimpan) return;
    final audio = AudioNumiScope.mungkinDari(context);
    unawaited(audio?.hentikanSuara());
    final jawaban =
        _tertunda ??
        Jawaban(
          soalId: _soal.id,
          skillId: _soal.skillId,
          versiButir: _soal.versi,
          topikId: _soal.topikId,
          jawaban: pilihan,
          benar: _soal.periksa(pilihan),
          waktu: DateTime.now(),
          konteks: widget.konteks,
        );
    final simpan = widget.simpanJawaban;
    if (simpan != null) {
      setState(() {
        _tertunda = jawaban;
        _menyimpan = true;
        _gagalSimpan = false;
      });
      try {
        await simpan(jawaban);
      } catch (_) {
        if (mounted) {
          setState(() {
            _menyimpan = false;
            _gagalSimpan = true;
          });
        }
        return;
      }
      if (!mounted) return;
      _menyimpan = false;
      _tertunda = null;
    }
    _jawaban.add(jawaban);
    widget.onJawab?.call(jawaban);
    if (_umpanBalik) {
      if (jawaban.benar) {
        _benarBeruntun++;
        unawaited(
          audio?.putarSfx(
            _benarBeruntun >= 2 ? SfxNumi.comboPijar : SfxNumi.jawabanBenar,
          ),
        );
      } else {
        _benarBeruntun = 0;
        unawaited(audio?.putarSfx(SfxNumi.jawabanSalahLembut));
      }
      setState(() {
        _sudahCek = true;
        if (jawaban.benar) _vfxBenarEpoch++;
      });
    } else {
      unawaited(audio?.putarSfx(SfxNumi.tombolKetuk));
      _lanjut();
    }
  }

  Future<void> _lanjut() async {
    if (_tuntas || _menyimpan) return;
    unawaited(AudioNumiScope.mungkinDari(context)?.hentikanSuara());
    final simpan = widget.simpanLanjut;
    if (simpan != null) {
      setState(() {
        _menyimpan = true;
        _gagalLanjut = false;
      });
      try {
        await simpan(_indeks);
      } catch (_) {
        if (mounted) {
          setState(() {
            _menyimpan = false;
            _gagalLanjut = true;
          });
        }
        return;
      }
      if (!mounted) return;
      _menyimpan = false;
    }
    if (_indeks == widget.soal.length - 1) {
      _tuntas = true;
      widget.onSelesai(List.unmodifiable(_jawaban));
      return;
    }
    setState(() {
      _vfxBatalEpoch++;
      _indeks++;
      _pilihan = null;
      _sudahCek = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bacaSoalOtomatisJikaSesuai();
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.perkiraanTotal ?? widget.soal.length;
    final nomor = widget.nomorAwal + _indeks + 1;
    final benarTerakhir =
        _sudahCek && _jawaban.isNotEmpty && _jawaban.last.benar;

    return Stack(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
          child: Row(
            children: [
              TombolTutupKontras(
                onPressed: () {
                  unawaited(
                    AudioNumiScope.mungkinDari(context)?.hentikanSuara(),
                  );
                  Navigator.of(context).maybePop();
                },
              ),
              const SizedBox(width: 10),
              Expanded(
                child: BilahProgres(
                  nilai: nomor / total,
                  tinggi: 12,
                  latar: NumiWarna.kartu,
                ),
              ),
              const SizedBox(width: 10),
              PilKontras(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Text(
                  '$nomor/$total',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: NumiWarna.tinta,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const TombolMuteAnak(),
            ],
          ),
        ),
        if (widget.judul != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: PilKontras(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Text(
                widget.judul!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: NumiWarna.tinta,
                ),
              ),
            ),
          ),
        if (_gagalLanjut)
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: PilKontras(
              warnaLatar: NumiWarna.salahMuda,
              warnaGaris: NumiWarna.salah,
              radius: 14,
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                'Posisi belum berhasil disimpan. Coba lagi. '
                'Jika tetap gagal, buka ulang profil.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: NumiWarna.tinta,
                ),
              ),
            ),
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            layoutBuilder: (aktif, sebelumnya) => Stack(
              alignment: Alignment.topCenter,
              children: [...sebelumnya, ?aktif],
            ),
            transitionBuilder: (child, anim) =>
                FadeTransition(opacity: anim, child: child),
            child: _umpanBalik &&
                    _sudahCek &&
                    !benarTerakhir &&
                    _soal.penjelasanInteraktif != null &&
                    _soal.penjelasanInteraktif!.langkah.isNotEmpty
                ? SingleChildScrollView(
                    key: ValueKey('swap-${_soal.id}-$_indeks'),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: NumiWarna.kartu,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: NumiWarna.garis),
                          ),
                          child: Text(
                            '${_soal.pertanyaan}  ·  ${_soal.penjelasanInteraktif!.judulRingkas}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: NumiWarna.tinta,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        PanggungPenjelasanInteraktif(
                          langkah: _soal.penjelasanInteraktif!.langkah.first,
                          fase: daftarTopik
                                  .where(
                                    (t) =>
                                        t.id.toUpperCase() ==
                                        _soal.topikId.toUpperCase(),
                                  )
                                  .firstOrNull
                                  ?.fase ??
                              Fase.a,
                          mode: ModePenjelasanInteraktif.pembahasanSalah,
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    key: ValueKey('${_soal.id}-$_indeks'),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: TombolBacaTeks(
                            label: 'Bacakan soal',
                            onTekan: () {
                              unawaited(
                                AudioNumiScope.mungkinDari(context)?.bacakanTeks(
                                  _teksBacaanSoal,
                                  fase: _faseSoal,
                                  paksaManual: true,
                                  dariDiagnostic:
                                      widget.konteks ==
                                      KonteksJawaban.diagnostic,
                                ),
                              );
                            },
                          ),
                        ),
                        TampilanSoal(
                          soal: _soal,
                          pilihanAwal: _sudahCek
                              ? _jawaban[_indeks].jawaban
                              : null,
                          terkunci:
                              _sudahCek || _tertunda != null || _menyimpan,
                          tampilkanKunci: _umpanBalik && _sudahCek,
                          onPilih: (p) {
                            final audio = AudioNumiScope.mungkinDari(context);
                            unawaited(audio?.hentikanSuara());
                            if (p != null) {
                              unawaited(audio?.putarSfx(SfxNumi.pilihanPilih));
                            }
                            setState(() => _pilihan = p);
                          },
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _menyimpan
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Semantics(
                    label: 'Menyimpan jawaban',
                    child: const CircularProgressIndicator(),
                  ),
                )
              : _sudahCek
              ? ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.52,
                  ),
                  child: SingleChildScrollView(
                    child: BannerUmpanBalik(
                      key: ValueKey('umpan-$_indeks'),
                      benar: benarTerakhir,
                      soal: _soal,
                      onLanjut: _lanjut,
                      labelLanjut: _gagalLanjut ? 'Coba simpan lagi' : 'Lanjut',
                      tampilkanXp: widget.konteks != KonteksJawaban.diagnostic,
                      ringkasInteraktif:
                          _umpanBalik &&
                          !benarTerakhir &&
                          _soal.penjelasanInteraktif != null &&
                          _soal.penjelasanInteraktif!.langkah.isNotEmpty,
                    ),
                  ),
                )
              : _pilihan == null
              ? const Padding(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: TombolNumi(
                    label: 'Pilih jawaban dulu',
                    lebar: double.infinity,
                    onTap: null,
                  ),
                )
              : Padding(
                  key: const ValueKey('cek'),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_gagalSimpan)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: PilKontras(
                              warnaLatar: NumiWarna.salahMuda,
                              warnaGaris: NumiWarna.salah,
                              radius: 14,
                              padding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Text(
                                'Jawaban belum berhasil disimpan. '
                                'Coba simpan lagi. Jika tetap gagal, buka ulang profil.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: NumiWarna.tinta,
                                ),
                              ),
                            ),
                          ),
                        TombolNumi(
                          label: _gagalSimpan
                              ? 'Coba simpan lagi'
                              : (_umpanBalik ? 'Cek Jawaban' : 'Kirim'),
                          lebar: double.infinity,
                          onTap: _cek,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: LapisanVfxNumi(
            pemicuEpoch: _vfxBenarEpoch,
            batalEpoch: _vfxBatalEpoch,
            tampilkanXp: widget.konteks != KonteksJawaban.diagnostic,
          ),
        ),
      ],
    );
  }
}
