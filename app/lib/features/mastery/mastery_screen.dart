import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/layanan_audio_numi.dart';
import '../../core/audio/tombol_audio_anak.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/latar_samudra_hidup.dart';
import '../../core/widgets/permukaan_kontras.dart';
import '../../core/widgets/pulau_hias.dart';
import '../../core/widgets/tombol_numi.dart';
import '../../data/content/generator_soal.dart';
import '../../data/models/catatan_belajar.dart';
import '../../data/models/companion_message.dart';
import '../../data/models/soal.dart';
import '../../data/models/sesi_mastery.dart';
import '../../data/content/daftar_topik.dart';
import '../../data/models/topik.dart';
import '../../domain/katalog_lemari_petualang.dart';
import '../../state/numi_controller.dart';
import '../adventure/perayaan_peta_tertunda.dart';
import '../lesson/hasil_sesi_view.dart';
import '../mascot/mascot_bubble.dart';
import '../quiz/pemutar_soal.dart';
import '../quiz/pembahasan_sesi.dart';

enum _Tahap { pembuka, soal, menyimpan, gagal, hasil }

/// UC-005. Lima respons benar tanpa bantuan menjadi bukti awal pada sampel.
class MasteryScreen extends ConsumerStatefulWidget {
  const MasteryScreen({
    super.key,
    required this.topik,
    this.periksaUlang = false,
  });

  final Topik topik;
  final bool periksaUlang;

  @override
  ConsumerState<MasteryScreen> createState() => _MasteryScreenState();
}

class _MasteryScreenState extends ConsumerState<MasteryScreen> {
  _Tahap _tahap = _Tahap.pembuka;
  List<Soal>? _soalBaru;
  SesiMastery? _sesi;
  RingkasanSesi? _ringkasan;
  List<ItemLemari> _hadiahLemariBaru = const [];
  Future<void> Function()? _cobaLagi;

  @override
  void initState() {
    super.initState();
    _sesi = ref.read(numiControllerProvider).sesiMastery[widget.topik.id];
    final hasil = _sesi?.hasil;
    if (!widget.periksaUlang && hasil != null) {
      _ringkasan = RingkasanSesi.fromJson(hasil);
      _tahap = _Tahap.hasil;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref.read(layananAudioProvider).putarBgmWilayah(widget.topik.wilayah),
      );
    });
  }

  Future<void> _mulai() async {
    setState(() => _tahap = _Tahap.menyimpan);
    try {
      _soalBaru ??= (_sesi != null && !_sesi!.selesai)
          ? _sesi!.soal
          : GeneratorSoal().buat(
              widget.topik.id,
              AppConfig.soalMastery,
              tingkat: 2,
              hindariButir: [
                for (final sesi in ref.read(numiControllerProvider).sesiLesson.values)
                  if (sesi.topikId == widget.topik.id) ...sesi.soal,
                ...?ref
                    .read(numiControllerProvider)
                    .sesiMastery[widget.topik.id]
                    ?.soal,
              ],
              hindari: {
                for (final soal
                    in ref
                            .read(numiControllerProvider)
                            .sesiMastery[widget.topik.id]
                            ?.soal ??
                        const <Soal>[])
                  soal.id,
              },
            );
      final sesi = await ref
          .read(numiControllerProvider.notifier)
          .mulaiMastery(widget.topik.id, _soalBaru!);
      if (!mounted) return;
      _sesi = sesi;
      if (sesi.lengkap) {
        await _selesai(sesi.jawaban);
      } else {
        setState(() => _tahap = _Tahap.soal);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cobaLagi = _mulai;
          _tahap = _Tahap.gagal;
        });
      }
    }
  }

  Future<void> _selesai(List<Jawaban> jawaban) async {
    setState(() => _tahap = _Tahap.menyimpan);
    try {
      final sebelum = ref.read(numiControllerProvider);
      final r = await ref
          .read(numiControllerProvider.notifier)
          .finalisasiMastery(widget.topik.id, _sesi!.id);
      if (!mounted) return;
      final sesudah = ref.read(numiControllerProvider);
      final sesiTerbaru = sesudah.sesiMastery[widget.topik.id];
      if (r.lulus) {
        unawaited(
          ref.read(layananAudioProvider).putarSfx(SfxNumi.mercusuarNyala),
        );
        final rekBaru = ref.read(learningPathProvider).rekomendasi(sesudah);
        final topikBaru = rekBaru?.topik;
        final semuaNyala = daftarTopik.every(
          (item) => sesudah.statusTopik(item.id) == StatusTopik.mastered,
        );
        ref
            .read(perayaanPetaTertundaProvider.notifier)
            .jadwalkan(
              PerayaanPetaTertunda(
                topikLulusId: widget.topik.id,
                topikTujuanBaruId: topikBaru?.id,
                gantiWilayah:
                    topikBaru != null && topikBaru.wilayah != widget.topik.wilayah,
                semuaMercusuarMenyala: semuaNyala,
              ),
            );
      }
      setState(() {
        if (sesiTerbaru != null) _sesi = sesiTerbaru;
        _ringkasan = r;
        _hadiahLemariBaru = KatalogLemariPetualang.hadiahBaruDariPerubahan(
          sebelum,
          sesudah,
        );
        _tahap = _Tahap.hasil;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _cobaLagi = () => _selesai(jawaban);
          _tahap = _Tahap.gagal;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.topik;
    return Scaffold(
      body: LatarSamudraHidup(
        topikId: t.id,
        scrimKontras: _tahap == _Tahap.soal,
        mercusuarMenyala: _tahap == _Tahap.hasil && (_ringkasan?.lulus ?? false),
        child: switch (_tahap) {
          _Tahap.pembuka => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TombolTutupKontras(
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const TombolMuteAnak(),
                    ],
                  ),
                  const Spacer(),
                  const PulauHias(menyala: false, ukuran: 130),
                  const SizedBox(height: 8),
                  KartuPertanyaanKontras(
                    child: Text(
                      widget.periksaUlang
                          ? 'Periksa ulang ${t.namaPulau}'
                          : 'Mercusuar ${t.namaPulau}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: NumiWarna.tinta,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_sesi != null && !_sesi!.selesai) ...[
                    PilKontras(
                      child: Text(
                        '${_sesi!.jawaban.length}/5 jawaban tersimpan di perangkat ini.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: NumiWarna.tinta,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const MascotBubble(
                    ekspresi: EkspresiMaskot.semangat,
                    teks:
                        'Jawab ${AppConfig.soalMastery} soal sendiri. '
                        'Hasil 5 dari 5 memberi bukti awal pada sampel ini.',
                  ),
                  const Spacer(),
                  TombolNumi(
                    label: _sesi != null && !_sesi!.selesai
                        ? 'Lanjutkan test'
                        : 'Nyalakan!',
                    lebar: double.infinity,
                    onTap: _mulai,
                  ),
                ],
              ),
            ),
          ),
          _Tahap.soal => SafeArea(
            child: PemutarSoal(
              soal: _sesi!.soal,
              jawabanAwal: _sesi!.jawaban,
              konteks: KonteksJawaban.mastery,
              simpanJawaban: (j) {
                final indeks = _sesi!.soal.indexWhere((s) => s.id == j.soalId);
                return ref
                    .read(numiControllerProvider.notifier)
                    .jawabMastery(t.id, _sesi!.id, _sesi!.commandId(indeks), j);
              },
              judul: 'Mastery Test · ${t.namaPulau}',
              onSelesai: _selesai,
            ),
          ),
          _Tahap.menyimpan => const Center(child: CircularProgressIndicator()),
          _Tahap.gagal => SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const KartuPertanyaanKontras(
                        child: Text(
                          'Sesi belum berhasil disimpan. Coba lagi. '
                          'Jika tetap gagal, buka ulang profil untuk memuat data terbaru.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: NumiWarna.tinta,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TombolNumi(
                        label: 'Coba simpan lagi',
                        lebar: double.infinity,
                        onTap: _cobaLagi,
                      ),
                      const SizedBox(height: 10),
                      TombolNumi(
                        label: 'Kembali ke Peta',
                        warna: NumiWarna.kartu,
                        lebar: double.infinity,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _Tahap.hasil => HasilSesiView(
            pembahasan: PembahasanSesi(blok: [_sesi!]),
            hadiahLemariBaru: _hadiahLemariBaru,
            catatan:
                'Hasil dan XP sesi ini sudah tersimpan di perangkat ini. '
                'Membuka hasil kembali tidak menambah XP.',
            ringkasan: _ringkasan!,
            hiasan: PulauHias(menyala: _ringkasan!.lulus, ukuran: 110),
            judul: _ringkasan!.lulus ? 'Mercusuar menyala!' : 'Belum menyala',
            tombolUtama: 'Kembali ke Peta',
            onUtama: () => Navigator.of(context).pop(),
            tombolKedua: 'Mulai test baru',
            onKedua: () {
              _soalBaru = null;
              _sesi = null;
              _mulai();
            },
          ),
        },
      ),
    );
  }
}
