import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/layanan_audio_numi.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/transisi.dart';
import '../../data/content/daftar_lesson.dart';
import '../../data/content/daftar_topik.dart';
import '../../data/models/catatan_belajar.dart';
import '../../data/models/topik.dart';
import '../../domain/katalog_lemari_petualang.dart';
import '../../domain/learning_path_service.dart';
import '../../state/numi_controller.dart';
import '../../state/preferensi_petualangan_controller.dart';
import '../adventure/panggung_intro_pulau.dart';
import '../adventure/perayaan_peta_tertunda.dart';
import '../lesson/lesson_screen.dart';
import '../mascot/numi_mascot_contract.dart';
import '../mascot/numi_mascot_stage.dart';
import '../mastery/mastery_screen.dart';
import '../progress/progress_screen.dart';
import '../wardrobe/lemari_petualang_screen.dart';
import 'peta_kepulauan_25d.dart';
import 'topik_sheet.dart';

/// Peta tunggal **`Samudra Angka`** bergaya kepulauan 2.5D isometrik dengan
/// latar laut yang menyatu penuh dan adaptif untuk **Portrait** (gulir vertikal)
/// maupun **Landscape** (gulir horizontal).
class SkillMapScreen extends ConsumerStatefulWidget {
  const SkillMapScreen({super.key});

  @override
  ConsumerState<SkillMapScreen> createState() => _SkillMapScreenState();
}

class _SkillMapScreenState extends ConsumerState<SkillMapScreen>
    with TickerProviderStateMixin {
  static const _posisiS = [
    0.29,
    0.70,
    0.31,
    0.70,
    0.29,
    0.69,
    0.31,
    0.70,
    0.33,
    0.69,
    0.31,
    0.54,
  ];
  static const _posisiYHorizontal = [
    0.58,
    0.34,
    0.64,
    0.36,
    0.62,
    0.34,
    0.63,
    0.35,
    0.60,
    0.36,
    0.62,
    0.46,
  ];

  late final AnimationController _perayaanCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final AnimationController _ombakCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );
  final ScrollController _scrollCtrl = ScrollController();

  PerayaanPetaTertunda? _perayaanAktif;
  int _lompatNumiEpoch = 0;
  bool _animasiBerjalan = false;
  bool? _orientasiTerakhirHorizontal;

  @override
  void initState() {
    super.initState();
    _perayaanCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _perayaanAktif = null);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(layananAudioProvider).putarBgmWilayah(null));
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final aktif = !MediaQuery.disableAnimationsOf(context);
    if (aktif != _animasiBerjalan) {
      _animasiBerjalan = aktif;
      if (aktif) {
        _ombakCtrl.repeat();
      } else {
        _ombakCtrl.stop();
      }
    }
  }

  @override
  void dispose() {
    _perayaanCtrl.dispose();
    _ombakCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _mulaiPerayaanJikaAda(PerayaanPetaTertunda? tertunda) {
    if (tertunda == null) return;
    // Tunggu sampai layar peta benar-benar tampil paling atas (bukan tertutup
    // oleh layar hasil MasteryScreen) agar SFX tidak bunyi dobel dan animasi
    // perayaan baru mulai saat anak kembali ke peta.
    final ruteAktif = ModalRoute.of(context)?.isCurrent ?? true;
    if (!TickerMode.valuesOf(context).enabled || !ruteAktif) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final masihAktif = ModalRoute.of(context)?.isCurrent ?? true;
      if (!TickerMode.valuesOf(context).enabled || !masihAktif) return;
      final diambil = ref.read(perayaanPetaTertundaProvider.notifier).ambil();
      if (diambil == null) return;
      if (MediaQuery.disableAnimationsOf(context)) return;
      unawaited(
        ref.read(layananAudioProvider).putarSfx(SfxNumi.mercusuarNyala),
      );
      setState(() {
        _perayaanAktif = diambil;
        _lompatNumiEpoch++;
      });
      _perayaanCtrl.forward(from: 0);
    });
  }

  void _selesaikanPerayaanCepat() {
    if (_perayaanAktif == null) return;
    _perayaanCtrl.stop();
    setState(() => _perayaanAktif = null);
  }

  void _pusatkanKePulauAktif({
    required bool horizontal,
    required double targetOffset,
    required double ukuranViewport,
  }) {
    if (_orientasiTerakhirHorizontal == horizontal) return;
    _orientasiTerakhirHorizontal = horizontal;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollCtrl.hasClients) return;
      final posisi = (targetOffset - ukuranViewport * 0.48).clamp(
        0.0,
        _scrollCtrl.position.maxScrollExtent,
      );
      _scrollCtrl.jumpTo(posisi);
    });
  }

  Future<void> _jalankanMain(Rekomendasi rek) async {
    _selesaikanPerayaanCepat();
    final Widget tujuan;
    if (rek.jelajahUlang) {
      final lessons = lessonUntuk(rek.topik.id);
      tujuan = lessons.isNotEmpty
          ? LessonScreen(lesson: lessons.last, latihanUlang: true)
          : MasteryScreen(topik: rek.topik, periksaUlang: true);
    } else if (rek.lesson != null) {
      final data = ref.read(numiControllerProvider);
      tujuan = LessonScreen(
        lesson: rek.lesson!,
        latihanUlang: data.lessonSelesai(rek.lesson!.id),
      );
    } else {
      tujuan = MasteryScreen(topik: rek.topik);
    }
    await bukaSesiDenganIntro(context, ref, topik: rek.topik, tujuan: tujuan);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(numiControllerProvider);
    final pref = ref.watch(preferensiPetualanganProvider);
    final perayaanTertunda = ref.watch(perayaanPetaTertundaProvider);
    _mulaiPerayaanJikaAda(perayaanTertunda);

    final rekomendasi = ref.watch(learningPathProvider).rekomendasi(data);
    final progres = ref.watch(progressServiceProvider);
    final streak = progres.streak(data.streakLog, ref.read(jamProvider)());
    final level = progres.level(data.xp);
    final hadiahBaru = KatalogLemariPetualang.hadiahBaruBelumDilihat(
      data,
      pref.koleksiDilihat,
    );
    final topik = [...daftarTopik]
      ..sort((a, b) => a.urutan.compareTo(b.urutan));

    final faseAktif = rekomendasi?.topik.fase ?? Fase.a;
    final semuaTerang = topik.every(
      (t) => data.statusTopik(t.id) == StatusTopik.mastered,
    );
    final ekspresiNumi = _perayaanAktif != null || semuaTerang
        ? EkspresiNumi.bangga
        : streak.terancam
        ? EkspresiNumi.mengantuk
        : EkspresiNumi.idle;

    final idxAktif = rekomendasi == null
        ? 0
        : max(0, topik.indexWhere((t) => t.id == rekomendasi.topik.id));

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _selesaikanPerayaanCepat(),
      child: LayoutBuilder(
        builder: (context, viewport) {
          final horizontal =
              viewport.maxWidth >= viewport.maxHeight && viewport.maxWidth >= 560;
          final ukuranPulauW = horizontal
              ? (viewport.maxHeight * 0.44).clamp(158.0, 240.0)
              : (viewport.maxWidth * 0.44).clamp(152.0, 252.0);
          final ukuranPulauH = ukuranPulauW * (168.0 / 220.0);
          final jarakVertikal = ukuranPulauH * 1.44;
          final jarakHorizontal = ukuranPulauW * 1.32;

          final double kanvasW;
          final double kanvasH;
          Offset posisi(int i) {
            if (horizontal) {
              final x = ukuranPulauW * 0.72 + i * jarakHorizontal;
              final atasAman = viewport.maxHeight < 440 ? 78.0 : 100.0;
              final bawahAman = viewport.maxHeight < 440 ? 84.0 : 112.0;
              final rentangY = max(
                90.0,
                viewport.maxHeight - atasAman - bawahAman,
              );
              final y = atasAman + rentangY * _posisiYHorizontal[i];
              return Offset(x, y);
            }
            // Portrait: T01 di bawah, T12 di atas agar anak mendaki peta ke utara.
            final x = (viewport.maxWidth * _posisiS[i])
                .clamp(
                  ukuranPulauW * 0.56,
                  max(
                    ukuranPulauW * 0.56,
                    viewport.maxWidth - ukuranPulauW * 0.56,
                  ),
                )
                .toDouble();
            final totalH = topik.length * jarakVertikal + 290;
            final y = totalH - 196 - i * jarakVertikal;
            return Offset(x, y);
          }

          if (horizontal) {
            kanvasW = max(
              viewport.maxWidth,
              topik.length * jarakHorizontal + ukuranPulauW * 1.2,
            );
            kanvasH = viewport.maxHeight;
            _pusatkanKePulauAktif(
              horizontal: true,
              targetOffset: posisi(idxAktif).dx,
              ukuranViewport: viewport.maxWidth,
            );
          } else {
            kanvasW = viewport.maxWidth;
            kanvasH = max(
              viewport.maxHeight,
              topik.length * jarakVertikal + 290,
            );
            _pusatkanKePulauAktif(
              horizontal: false,
              targetOffset: posisi(idxAktif).dy,
              ukuranViewport: viewport.maxHeight,
            );
          }

          final daftarTitik = [for (var i = 0; i < topik.length; i++) posisi(i)];
          final daftarTerbuka = [
            for (final t in topik)
              data.statusTopik(t.id) != StatusTopik.terkunci &&
                  data.statusTopik(t.id) != StatusTopik.belumTersedia,
          ];

          return Stack(
            children: [
              // 0. Lapisan penyambung tepi laut (exact edge colors) agar latar
              // global (langit/ombak) tidak pernah bocor saat mentok atas/bawah.
              Positioned.fill(
                child: DecoratedBox(
                  key: const ValueKey('latar-penyambung-peta'),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: horizontal
                          ? Alignment.centerLeft
                          : Alignment.bottomCenter,
                      end: horizontal
                          ? Alignment.centerRight
                          : Alignment.topCenter,
                      colors: const [
                        PaletSamudraPeta.telukPagiAtas,
                        PaletSamudraPeta.telukPagiAtas,
                        PaletSamudraPeta.lautanBintangBawah,
                        PaletSamudraPeta.lautanBintangBawah,
                      ],
                      stops: const [0.0, 0.5, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
              // 1. Kanvas peta kepulauan 2.5D penuh layar (gulir vertikal / horizontal).
              Positioned.fill(
                child: SingleChildScrollView(
                  controller: _scrollCtrl,
                  scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
                  physics: const ClampingScrollPhysics(),
                  child: SizedBox(
                    width: kanvasW,
                    height: kanvasH,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // 1a. Lapisan laut & 11 jalur pelayaran Bézier STATIS (0 repaint/detik!).
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              isComplex: true,
                              painter: LatarLautStatisPetaPainter(
                                titikPulau: daftarTitik,
                                terbuka: daftarTerbuka,
                                horizontal: horizontal,
                                lebarPulau: ukuranPulauW,
                              ),
                            ),
                          ),
                        ),
                        // 1b. Lapisan ambient tipis (riak, bintang, awan) terisolasi dari 12 Pulau!
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: AnimatedBuilder(
                              animation: _ombakCtrl,
                              builder: (context, _) => CustomPaint(
                                painter: LatarLautAnimasiPetaPainter(
                                  horizontal: horizontal,
                                  faseOmbak: _ombakCtrl.value,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // 1c. Penanda tipis 3 Wilayah di batas zona (statis, 0 rebuild/detik).
                        for (final penanda in const [
                          (0, Wilayah.telukPagi),
                          (5, Wilayah.selatRamai),
                          (9, Wilayah.lautanBintang),
                        ])
                          Positioned(
                            left: horizontal
                                ? posisi(penanda.$1).dx - 64
                                : 0,
                            right: horizontal ? null : 0,
                            top: horizontal
                                ? (viewport.maxHeight < 440 ? 54 : 68)
                                : (penanda.$1 == 0
                                    ? posisi(0).dy - ukuranPulauH * 0.72
                                    : (posisi(penanda.$1).dy +
                                            posisi(penanda.$1 - 1).dy) /
                                        2 -
                                        12),
                            child: _PenandaWilayahRingkas(
                              wilayah: penanda.$2,
                            ),
                          ),
                        // 1d. 12 Pulau Isometrik 2.5D (statis, 0 rebuild saat ombak bergerak!).
                        for (final (i, t) in topik.indexed)
                          Positioned(
                            left: posisi(i).dx - (ukuranPulauW + 18) / 2,
                            top: posisi(i).dy - ukuranPulauH / 2 - 4,
                            width: ukuranPulauW + 18,
                            child: _perayaanAktif?.topikLulusId == t.id
                                ? AnimatedBuilder(
                                    animation: _perayaanCtrl,
                                    builder: (context, _) => PulauTopik(
                                      topik: t,
                                      status: data.statusTopik(t.id),
                                      lessonSelesai: lessonUntuk(t.id)
                                          .where((l) => data.lessonSelesai(l.id))
                                          .length,
                                      direkomendasikan:
                                          rekomendasi?.topik.id == t.id,
                                      sedangMenyalaBaru: true,
                                      progresMenyala: _perayaanCtrl.value,
                                      lebarPulau: ukuranPulauW,
                                      tinggiPulau: ukuranPulauH,
                                      onTap: () {
                                        _selesaikanPerayaanCepat();
                                        tampilkanTopikSheet(context, t);
                                      },
                                    ),
                                  )
                                : PulauTopik(
                                    topik: t,
                                    status: data.statusTopik(t.id),
                                    lessonSelesai: lessonUntuk(t.id)
                                        .where((l) => data.lessonSelesai(l.id))
                                        .length,
                                    direkomendasikan:
                                        rekomendasi?.topik.id == t.id,
                                    sedangMenyalaBaru: false,
                                    progresMenyala: 1.0,
                                    lebarPulau: ukuranPulauW,
                                    tinggiPulau: ukuranPulauH,
                                    onTap: () {
                                      _selesaikanPerayaanCepat();
                                      tampilkanTopikSheet(context, t);
                                    },
                                  ),
                          ),
                        // 1e. Perahu layar 2.5D — hanya posisi 1 widget ini yang bergerak 60 fps.
                        AnimatedBuilder(
                          animation: Listenable.merge([
                            _ombakCtrl,
                            _perayaanCtrl,
                          ]),
                          child: const IgnorePointer(child: PerahuLayar25D()),
                          builder: (context, perahu) {
                            final posPerahu = _hitungPosisiPerahu(
                              topik: topik,
                              posisi: posisi,
                              idxTujuanDefault: idxAktif,
                              perayaan: _perayaanAktif,
                              progres: _perayaanCtrl.value,
                              horizontal: horizontal,
                            );
                            final goyangPerahu =
                                sin(_ombakCtrl.value * 2 * pi) * 3.0;
                            return Positioned(
                              left: posPerahu.dx + ukuranPulauW * 0.30,
                              top:
                                  posPerahu.dy +
                                  ukuranPulauH * 0.08 +
                                  goyangPerahu,
                              child: perahu!,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 2. HUD Pojok Atas (hanya 2 kontrol bersih: Progres & Lemari).
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: _PilProgresAtas(
                            streak: streak.sekarang,
                            terancam: streak.terancam,
                            level: level,
                            onTap: () {
                              _selesaikanPerayaanCepat();
                              Navigator.of(context).push(
                                transisiPudar(const ProgressScreen()),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        _TombolLemariAtas(
                          adaHadiahBaru: hadiahBaru.isNotEmpty,
                          onTap: () {
                            _selesaikanPerayaanCepat();
                            Navigator.of(context).push(
                              transisiPudar(const LemariPetualangScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 3. Dermaga Aksi Bawah Melayang (Portrait: penuh bawah; Landscape: pod pojok kanan bawah).
              Positioned(
                left: horizontal ? null : 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: _DermagaMainMelayang(
                    horizontal: horizontal,
                    rekomendasi: rekomendasi,
                    faseAktif: faseAktif,
                    ekspresiNumi: ekspresiNumi,
                    lompatEpoch: _lompatNumiEpoch,
                    onTapNumi: () {
                      unawaited(
                        ref
                            .read(layananAudioProvider)
                            .putarSfx(SfxNumi.numiKetuk),
                      );
                      setState(() => _lompatNumiEpoch++);
                    },
                    onTapMain: rekomendasi == null
                        ? null
                        : () => _jalankanMain(rekomendasi),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Offset _hitungPosisiPerahu({
    required List<Topik> topik,
    required Offset Function(int) posisi,
    required int idxTujuanDefault,
    required PerayaanPetaTertunda? perayaan,
    required double progres,
    required bool horizontal,
  }) {
    if (perayaan == null || perayaan.topikTujuanBaruId == null) {
      return posisi(idxTujuanDefault);
    }
    final idxAsal = topik.indexWhere((t) => t.id == perayaan.topikLulusId);
    final idxTujuan = topik.indexWhere(
      (t) => t.id == perayaan.topikTujuanBaruId,
    );
    if (idxAsal < 0 || idxTujuan < 0 || idxAsal == idxTujuan) {
      return posisi(idxTujuanDefault);
    }
    final t = Curves.easeInOutCubic.transform(
      ((progres - 0.35) / 0.65).clamp(0.0, 1.0),
    );
    final a = posisi(idxAsal);
    final b = posisi(idxTujuan);
    final kendali = LatarLautPetaPainter.titikKendaliJalur(
      a,
      b,
      idxAsal,
      horizontal: horizontal,
    );
    final u = 1.0 - t;
    return Offset(
      u * u * a.dx + 2 * u * t * kendali.dx + t * t * b.dx,
      u * u * a.dy + 2 * u * t * kendali.dy + t * t * b.dy,
    );
  }
}

class _PilProgresAtas extends StatelessWidget {
  const _PilProgresAtas({
    required this.streak,
    required this.terancam,
    required this.level,
    required this.onTap,
  });

  final int streak;
  final bool terancam;
  final int level;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Buka Progres, streak $streak, Level $level',
    child: Material(
      color: Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(999),
      elevation: 3,
      shadowColor: const Color(0x330E3B4A),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: terancam ? NumiWarna.garis : NumiWarna.cahaya,
              width: 1.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${terancam ? '🕯️' : '🔥'}$streak',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: NumiWarna.tinta,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '⭐$level',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: NumiWarna.tinta,
                ),
              ),
              const SizedBox(width: 6),
              const Flexible(
                child: Text(
                  'Progres',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: NumiWarna.tintaPudar,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _TombolLemariAtas extends StatelessWidget {
  const _TombolLemariAtas({required this.adaHadiahBaru, required this.onTap});

  final bool adaHadiahBaru;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: adaHadiahBaru
        ? 'Lemari Petualang, ada hadiah baru'
        : 'Lemari Petualang',
    child: Material(
      color: Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(999),
      elevation: 3,
      shadowColor: const Color(0x330E3B4A),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: adaHadiahBaru ? NumiWarna.cahaya : NumiWarna.garis,
              width: adaHadiahBaru ? 2.2 : 1.5,
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🎒', style: TextStyle(fontSize: 18)),
                  SizedBox(width: 4),
                  Text(
                    'Lemari',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: NumiWarna.tinta,
                    ),
                  ),
                ],
              ),
              if (adaHadiahBaru)
                Positioned(
                  top: -4,
                  right: -6,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: NumiWarna.cahaya,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DermagaMainMelayang extends StatelessWidget {
  const _DermagaMainMelayang({
    required this.horizontal,
    required this.rekomendasi,
    required this.faseAktif,
    required this.ekspresiNumi,
    required this.lompatEpoch,
    required this.onTapNumi,
    required this.onTapMain,
  });

  final bool horizontal;
  final Rekomendasi? rekomendasi;
  final Fase faseAktif;
  final EkspresiNumi ekspresiNumi;
  final int lompatEpoch;
  final VoidCallback onTapNumi;
  final VoidCallback? onTapMain;

  @override
  Widget build(BuildContext context) {
    final faseA = faseAktif == Fase.a;
    final tinggiTombol = horizontal ? 58.0 : (faseA ? 68.0 : 56.0);
    final ukuranNumi = horizontal ? 64.0 : (faseA ? 76.0 : 62.0);
    final rek = rekomendasi;
    final judulUtama = rek?.jelajahUlang == true ? 'Jelajah Ulang' : 'MAIN';
    final namaPulauSingkat = rek?.topik.namaPulau ?? 'Samudra Angka';

    final tombol = Semantics(
      button: true,
      label: '$judulUtama, $namaPulauSingkat',
      child: Material(
        color: onTapMain == null ? NumiWarna.garis : NumiWarna.cahaya,
        borderRadius: BorderRadius.circular(26),
        elevation: 6,
        shadowColor: const Color(0x440D3240),
        child: InkWell(
          onTap: onTapMain,
          borderRadius: BorderRadius.circular(26),
          child: Container(
            height: tinggiTombol,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: const Color(0xFFD68D2E),
                width: 2.4,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.play_arrow_rounded,
                  size: 30,
                  color: NumiWarna.tinta,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        judulUtama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: horizontal ? 18 : (faseA ? 21 : 18),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.9,
                          color: NumiWarna.tinta,
                          height: 1.05,
                        ),
                      ),
                      Text(
                        namaPulauSingkat,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: NumiWarna.tinta.withValues(alpha: 0.78),
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (horizontal) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 14, 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox.square(
              dimension: ukuranNumi,
              child: NumiMascotStage(
                ekspresi: ekspresiNumi,
                jumpTriggerEpoch: lompatEpoch,
                onTapNumi: (_) => onTapNumi(),
              ),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 168, maxWidth: 230),
              child: tombol,
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox.square(
                dimension: ukuranNumi + 10,
                child: NumiMascotStage(
                  ekspresi: ekspresiNumi,
                  jumpTriggerEpoch: lompatEpoch,
                  onTapNumi: (_) => onTapNumi(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: tombol),
            ],
          ),
        ),
      ),
    );
  }
}

class _PenandaWilayahRingkas extends StatelessWidget {
  const _PenandaWilayahRingkas({required this.wilayah});

  final Wilayah wilayah;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
      ),
      child: Text(
        wilayah.nama,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          letterSpacing: 0.5,
          shadows: [Shadow(color: Color(0x550C2B3A), blurRadius: 4)],
        ),
      ),
    ),
  );
}

/// Satu `Pulau` interaktif pada `Samudra Angka` memakai `PulauIsometrik25D`
/// dengan label ringkas (tanpa kotak padat atau teks berlebih).
class PulauTopik extends StatefulWidget {
  const PulauTopik({
    super.key,
    required this.topik,
    required this.status,
    required this.lessonSelesai,
    required this.direkomendasikan,
    required this.onTap,
    this.sedangMenyalaBaru = false,
    this.progresMenyala = 1.0,
    this.lebarPulau = 138,
    this.tinggiPulau = 114,
  });

  final Topik topik;
  final StatusTopik status;
  final int lessonSelesai;
  final bool direkomendasikan;
  final VoidCallback onTap;
  final bool sedangMenyalaBaru;
  final double progresMenyala;
  final double lebarPulau;
  final double tinggiPulau;

  @override
  State<PulauTopik> createState() => _PulauTopikState();
}

class _PulauTopikState extends State<PulauTopik>
    with SingleTickerProviderStateMixin {
  late final AnimationController _denyut = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );
  bool _animasiBerjalan = false;
  bool _ditekan = false;

  bool get _perluDenyut {
    final terkunci =
        widget.status == StatusTopik.terkunci ||
        widget.status == StatusTopik.belumTersedia;
    return !terkunci && widget.direkomendasikan;
  }

  void _selaraskanDenyut() {
    final aktif = _perluDenyut && !MediaQuery.disableAnimationsOf(context);
    if (aktif != _animasiBerjalan) {
      _animasiBerjalan = aktif;
      if (aktif) {
        _denyut.repeat();
      } else {
        _denyut.stop();
        _denyut.value = 0.0;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selaraskanDenyut();
  }

  @override
  void didUpdateWidget(covariant PulauTopik oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.direkomendasikan != widget.direkomendasikan ||
        oldWidget.status != widget.status) {
      _selaraskanDenyut();
    }
  }

  @override
  void dispose() {
    _denyut.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    final terkunci =
        status == StatusTopik.terkunci || status == StatusTopik.belumTersedia;

    return Semantics(
      button: true,
      label: '${widget.topik.namaPulau}, ${status.label}',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _ditekan = true),
        onTapCancel: () => setState(() => _ditekan = false),
        onTapUp: (_) {
          setState(() => _ditekan = false);
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _ditekan ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: widget.lebarPulau,
                height: widget.tinggiPulau,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    if (_perluDenyut)
                      AnimatedBuilder(
                        animation: _denyut,
                        builder: (context, _) => PulauIsometrik25D(
                          topikId: widget.topik.id,
                          status: status,
                          lebar: widget.lebarPulau,
                          tinggi: widget.tinggiPulau,
                          direkomendasikan: widget.direkomendasikan,
                          denyut: _denyut.value,
                          kilauBaru: widget.sedangMenyalaBaru
                              ? widget.progresMenyala
                              : 0.0,
                        ),
                      )
                    else
                      PulauIsometrik25D(
                        topikId: widget.topik.id,
                        status: status,
                        lebar: widget.lebarPulau,
                        tinggi: widget.tinggiPulau,
                        direkomendasikan: false,
                        denyut: 0.0,
                        kilauBaru: widget.sedangMenyalaBaru
                            ? widget.progresMenyala
                            : 0.0,
                      ),
                    if (terkunci)
                      Positioned(
                        bottom: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Icon(
                            Icons.lock_rounded,
                            color: NumiWarna.tintaPudar,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: terkunci
                      ? const Color(0xAA1F485C)
                      : Colors.white.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x280B2B38),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  widget.topik.namaPulau,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: terkunci ? Colors.white : NumiWarna.tinta,
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
