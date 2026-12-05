import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/layanan_audio_numi.dart';
import '../../core/audio/tombol_audio_anak.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/latar_samudra_hidup.dart';
import '../../core/widgets/permukaan_kontras.dart';
import '../../core/widgets/teks_matematika.dart';
import '../../core/widgets/tombol_numi.dart';
import '../../data/content/daftar_topik.dart';
import '../../data/content/generator_soal.dart';
import '../../data/models/catatan_belajar.dart';
import '../../data/models/companion_message.dart';
import '../../data/models/lesson.dart';
import '../../data/models/soal.dart';
import '../../data/models/sesi_soal.dart';
import '../../data/models/topik.dart';
import '../../domain/katalog_lemari_petualang.dart';
import '../interactive/panggung_penjelasan_interaktif.dart';
import '../mascot/numi_mascot.dart';
import '../quiz/gagal_simpan_sesi.dart';
import '../../state/numi_controller.dart';
import '../mascot/mascot_bubble.dart';
import '../quiz/pemutar_soal.dart';
import 'hasil_sesi_view.dart';

enum _Tahap { kenalan, soal, menyimpan, gagal, hasil }

/// UC-003 dan UC-004. Lesson kenalan dimulai dari penjelasan maskot yang dibuka
/// satu per satu, lalu lima soal dengan umpan balik langsung.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.lesson, this.latihanUlang = false});

  final Lesson lesson;
  final bool latihanUlang;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  _Tahap _tahap = _Tahap.menyimpan;
  SesiSoal? _sesi;
  List<Soal>? _soalBaru;
  RingkasanSesi? _ringkasan;
  List<ItemLemari> _hadiahLemariBaru = const [];
  Future<void> Function()? _cobaLagi;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final topik = topikById(widget.lesson.topikId);
      unawaited(ref.read(layananAudioProvider).putarBgmWilayah(topik.wilayah));
      _siapkan();
    });
  }

  Future<void> _jalankan(Future<void> Function() aksi) async {
    if (!mounted) return;
    setState(() => _tahap = _Tahap.menyimpan);
    try {
      await aksi();
    } catch (_) {
      if (mounted) {
        setState(() {
          _tahap = _Tahap.gagal;
          _cobaLagi = () => _jalankan(aksi);
        });
      }
    }
  }

  Future<void> _siapkan() => _jalankan(() async {
    _sesi = ref.read(numiControllerProvider).sesiLesson[widget.lesson.id];
    if (widget.latihanUlang && _sesi?.selesai == true) {
      await _buatSesi();
    } else if (_sesi != null) {
      await _tampilkan();
    } else if (widget.lesson.tipe == TipeLesson.kenalan) {
      setState(() => _tahap = _Tahap.kenalan);
    } else {
      await _buatSesi();
    }
  });

  Future<void> _buatSesi() async {
    _soalBaru ??= GeneratorSoal().buat(
      widget.lesson.topikId,
      AppConfig.soalPerLesson,
      tingkat: widget.lesson.tipe == TipeLesson.kenalan ? 1 : 2,
    );
    final sesi = await ref
        .read(numiControllerProvider.notifier)
        .mulaiSesiLesson(widget.lesson, _soalBaru!);
    if (!mounted) return;
    _sesi = sesi;
    await _tampilkan();
  }

  Future<void> _tampilkan() async {
    if (_sesi!.hasil case final hasil?) {
      setState(() {
        _ringkasan = RingkasanSesi.fromJson(hasil);
        _tahap = _Tahap.hasil;
      });
    } else if (_sesi!.lengkap && !_sesi!.menungguLanjut) {
      await _finalisasi();
    } else {
      setState(() => _tahap = _Tahap.soal);
    }
  }

  Future<void> _finalisasi() async {
    final sebelum = ref.read(numiControllerProvider);
    final ringkasan = await ref
        .read(numiControllerProvider.notifier)
        .finalisasiLesson(widget.lesson.id, _sesi!.id);
    if (mounted) {
      final sesudah = ref.read(numiControllerProvider);
      if (ringkasan.lulus) {
        unawaited(ref.read(layananAudioProvider).putarSfx(SfxNumi.sesiLulus));
      }
      setState(() {
        _ringkasan = ringkasan;
        _hadiahLemariBaru = KatalogLemariPetualang.hadiahBaruDariPerubahan(
          sebelum,
          sesudah,
        );
        _tahap = _Tahap.hasil;
      });
    }
  }

  void _ulangi() {
    _soalBaru = null;
    _jalankan(_buatSesi);
  }

  @override
  Widget build(BuildContext context) {
    final topik = topikById(widget.lesson.topikId);
    final sesi = _sesi;
    return Scaffold(
      body: LatarSamudraHidup(
        topikId: topik.id,
        scrimKontras: _tahap == _Tahap.soal || _tahap == _Tahap.kenalan,
        mercusuarMenyala: _tahap == _Tahap.hasil && (_ringkasan?.lulus ?? false),
        child: switch (_tahap) {
          _Tahap.kenalan => _Kenalan(
            lesson: widget.lesson,
            namaPulau: topik.namaPulau,
            fase: topik.fase,
            sudahPernahSelesai: ref
                .read(numiControllerProvider)
                .lessonSelesai(widget.lesson.id),
            onMulai: () => _jalankan(_buatSesi),
          ),
          _Tahap.soal => SafeArea(
            child: PemutarSoal(
              key: ValueKey(sesi!.id),
              soal: sesi.soal,
              konteks: KonteksJawaban.lesson,
              jawabanAwal: sesi.jawaban,
              menungguLanjut: sesi.menungguLanjut,
              judul: '${topik.namaPulau} · ${widget.lesson.judul}',
              simpanJawaban: (j) => ref
                  .read(numiControllerProvider.notifier)
                  .jawabLesson(
                    widget.lesson.id,
                    sesi.id,
                    sesi.commandId(
                      sesi.soal.indexWhere((s) => s.id == j.soalId),
                    ),
                    j,
                  ),
              simpanLanjut: (i) => ref
                  .read(numiControllerProvider.notifier)
                  .lanjutLesson(
                    widget.lesson.id,
                    sesi.id,
                    '${sesi.id}/lanjut/$i',
                  ),
              onSelesai: (_) => _jalankan(_finalisasi),
            ),
          ),
          _Tahap.menyimpan => const Center(child: CircularProgressIndicator()),
          _Tahap.gagal => GagalSimpanSesi(onCobaLagi: _cobaLagi!),
          _Tahap.hasil => HasilSesiView(
            ringkasan: _ringkasan!,
            hadiahLemariBaru: _hadiahLemariBaru,
            catatan: 'Hasil dan XP tersimpan di perangkat ini. Membuka hasil kembali tidak menambah XP.',
            judul: _ringkasan!.lulus ? 'Lesson selesai!' : 'Sedikit lagi!',
            tombolUtama: _ringkasan!.lulus ? 'Kembali ke Peta' : 'Coba lagi',
            onUtama: _ringkasan!.lulus
                ? () => Navigator.of(context).pop()
                : _ulangi,
            tombolKedua: _ringkasan!.lulus ? 'Latihan lagi' : 'Kembali ke Peta',
            onKedua: _ringkasan!.lulus
                ? _ulangi
                : () => Navigator.of(context).pop(),
          ),
        },
      ),
    );
  }
}

class _Kenalan extends StatefulWidget {
  const _Kenalan({
    required this.lesson,
    required this.namaPulau,
    required this.fase,
    required this.sudahPernahSelesai,
    required this.onMulai,
  });

  final Lesson lesson;
  final String namaPulau;
  final Fase fase;
  final bool sudahPernahSelesai;
  final VoidCallback onMulai;

  @override
  State<_Kenalan> createState() => _KenalanState();
}

class _KenalanState extends State<_Kenalan> {
  int _indeks = 0;
  bool _langkahTuntas = false;
  LayananAudioNumi? _audioTerakhir;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _putarSuaraLangkah();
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

  void _putarSuaraLangkah() {
    final audio = AudioNumiScope.mungkinDari(context);
    if (audio == null) return;
    final langkahInteraktif = widget.lesson.langkahKenalan;
    if (langkahInteraktif.isEmpty || _indeks >= langkahInteraktif.length) return;
    final langkah = langkahInteraktif[_indeks];
    final teks = langkah.teksPendek;
    if (langkah.kunciAudio != null) {
      unawaited(
        audio.putarNarasiOgg(
          langkah.kunciAudio!,
          teksFallback: teks,
          fase: widget.fase,
        ),
      );
    } else {
      unawaited(audio.bacakanTeks(teks, fase: widget.fase));
    }
  }

  @override
  Widget build(BuildContext context) {
    final langkahInteraktif = widget.lesson.langkahKenalan;
    final pakaiInteraktif = langkahInteraktif.isNotEmpty;
    final total = pakaiInteraktif
        ? langkahInteraktif.length
        : widget.lesson.penjelasan.length;
    final habis = _indeks >= total - 1;
    final faseA = widget.fase == Fase.a;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TombolTutupKontras(
                  onPressed: () {
                    unawaited(
                      AudioNumiScope.mungkinDari(context)?.hentikanSuara(),
                    );
                    Navigator.of(context).pop();
                  },
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: PilKontras(
                      child: Text(
                        widget.namaPulau,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: NumiWarna.tinta,
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.sudahPernahSelesai) ...[
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: () {
                      unawaited(
                        AudioNumiScope.mungkinDari(context)?.hentikanSuara(),
                      );
                      widget.onMulai();
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: NumiWarna.kartu.withValues(alpha: 0.94),
                      foregroundColor: NumiWarna.tinta,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: NumiWarna.garis),
                      ),
                    ),
                    child: const Text(
                      'Langsung latihan',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                const TombolMuteAnak(),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < total; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _indeks ? 28 : 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: i <= _indeks ? NumiWarna.cahaya : NumiWarna.garis,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                children: [
                  Row(
                    children: [
                      NumiMascot(
                        ukuran: faseA ? 76 : 62,
                        ekspresi: habis
                            ? EkspresiMaskot.semangat
                            : EkspresiMaskot.senang,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.lesson.judul,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (pakaiInteraktif)
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: PanggungPenjelasanInteraktif(
                        key: ValueKey('${widget.lesson.id}-$_indeks'),
                        langkah: langkahInteraktif[_indeks],
                        fase: widget.fase,
                        mode: ModePenjelasanInteraktif.kenalan,
                        onStatusTuntas: (tuntas) {
                          if (_langkahTuntas != tuntas) {
                            setState(() => _langkahTuntas = tuntas);
                          }
                        },
                      ),
                    )
                  else ...[
                    if (widget.lesson.contoh != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 20,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: NumiWarna.cahaya, width: 3),
                        ),
                        child: TeksMatematika(widget.lesson.contoh!, ukuran: 34),
                      ),
                    const SizedBox(height: 12),
                    MascotBubble(
                      key: ValueKey(_indeks),
                      teks: widget.lesson.penjelasan[_indeks],
                      ukuranMaskot: 80,
                      ekspresi: habis
                          ? EkspresiMaskot.semangat
                          : EkspresiMaskot.senang,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            TombolNumi(
              label: habis ? 'Ayo latihan!' : 'Lanjut',
              lebar: double.infinity,
              tinggi: faseA ? 64 : 54,
              warna: _langkahTuntas ? NumiWarna.benar : NumiWarna.cahaya,
              warnaTeks: _langkahTuntas ? Colors.white : NumiWarna.tinta,
              ikon: _langkahTuntas ? Icons.arrow_forward_rounded : null,
              onTap: habis
                  ? () {
                      final audio = AudioNumiScope.mungkinDari(context);
                      unawaited(audio?.hentikanSuara());
                      unawaited(audio?.putarSfx(SfxNumi.kenalanSelesai));
                      widget.onMulai();
                    }
                  : () {
                      final audio = AudioNumiScope.mungkinDari(context);
                      unawaited(audio?.hentikanSuara());
                      unawaited(audio?.putarSfx(SfxNumi.tombolKetuk));
                      setState(() {
                        _indeks++;
                        _langkahTuntas = false;
                      });
                      _putarSuaraLangkah();
                    },
            ),
          ],
        ),
      ),
    );
  }
}
