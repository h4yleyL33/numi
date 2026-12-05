import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/layanan_audio_numi.dart';
import '../../core/audio/tombol_audio_anak.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/latar_samudra_hidup.dart';
import '../../core/widgets/permukaan_kontras.dart';
import '../../core/widgets/tombol_numi.dart';
import '../../core/widgets/transisi.dart';
import '../../data/content/daftar_topik.dart';
import '../../data/models/topik.dart';
import '../../state/numi_controller.dart';
import '../../state/preferensi_petualangan_controller.dart';
import '../mascot/numi_mascot_contract.dart';
import '../mascot/numi_mascot_stage.dart';
import '../skill_map/peta_kepulauan_25d.dart';
import 'daftar_intro_pulau.dart';

/// Satu *seam* pemutar **`Intro Pulau`** 2 ketukan singkat (~10–15 detik total).
///
/// - Tombol **`Lewati`** aktif di pojok kanan atas sejak detik ke-0 (non-blocking).
/// - Nama panggilan anak ditampilkan secara visual lewat `{nama}` pada teks layar,
///   sedangkan audio Ogg pra-rekam netral-nama dipicu lewat callback opsional.
class PanggungIntroPulau extends StatefulWidget {
  const PanggungIntroPulau({
    super.key,
    required this.spec,
    required this.namaPanggilan,
    required this.fase,
    required this.onSelesai,
    this.tombolAudioPojok,
    this.onPutarKetukan,
    this.onHentikanAudio,
  });

  final IntroPulauSpec spec;
  final String namaPanggilan;
  final Fase fase;
  final VoidCallback onSelesai;
  final Widget? tombolAudioPojok;
  final ValueChanged<LangkahIntro>? onPutarKetukan;
  final VoidCallback? onHentikanAudio;

  @override
  State<PanggungIntroPulau> createState() => _PanggungIntroPulauState();
}

class _PanggungIntroPulauState extends State<PanggungIntroPulau> {
  int _indeks = 0;
  int _lompatEpoch = 0;
  bool _sudahSelesai = false;

  LangkahIntro get _langkah => widget.spec.langkah[_indeks];
  bool get _terakhir => _indeks >= widget.spec.langkah.length - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onPutarKetukan?.call(_langkah);
    });
  }

  @override
  void didUpdateWidget(covariant PanggungIntroPulau oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec.topikId != widget.spec.topikId) {
      _indeks = 0;
      _sudahSelesai = false;
      _lompatEpoch++;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onPutarKetukan?.call(_langkah);
      });
    }
  }

  @override
  void dispose() {
    widget.onHentikanAudio?.call();
    super.dispose();
  }

  void _lanjut() {
    if (_sudahSelesai) return;
    widget.onHentikanAudio?.call();
    if (_terakhir) {
      _selesai();
      return;
    }
    setState(() {
      _indeks++;
      _lompatEpoch++;
    });
    widget.onPutarKetukan?.call(_langkah);
  }

  void _selesai() {
    if (_sudahSelesai) return;
    _sudahSelesai = true;
    widget.onHentikanAudio?.call();
    try {
      widget.onSelesai();
    } catch (_) {
      _sudahSelesai = false;
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final topik = topikById(widget.spec.topikId);
    final teks = _langkah.teksUntuk(widget.namaPanggilan);
    final tinggiTombol = widget.fase == Fase.a ? 64.0 : 54.0;

    return Scaffold(
      body: LatarSamudraHidup(
        topikId: widget.spec.topikId,
        intensitasPijar: _langkah.intensitasPijar,
        mercusuarMenyala: false,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
            child: Column(
              children: [
                // Maksimal 2 kontrol pojok atas: tombol audio opsional + Lewati (detik ke-0).
                Row(
                  children: [
                    widget.tombolAudioPojok ?? const SizedBox(width: 48),
                    Expanded(
                      child: Center(
                        child: PilKontras(
                          radius: 20,
                          warnaGaris: NumiWarna.cahaya.withValues(alpha: 0.55),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                topik.wilayah.nama,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: NumiWarna.tintaPudar,
                                ),
                              ),
                              Text(
                                topik.namaPulau,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(color: NumiWarna.tinta),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _selesai,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(64, 48),
                        backgroundColor: NumiWarna.kartu.withValues(alpha: 0.85),
                        foregroundColor: NumiWarna.tinta,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Text(
                        'Lewati',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Penanda ketukan (2 titik).
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < widget.spec.langkah.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _indeks ? 28 : 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: i == _indeks
                              ? NumiWarna.cahaya
                              : NumiWarna.kartu.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _terakhir ? null : _lanjut,
                    child: LayoutBuilder(
                      builder: (context, batas) {
                        final mendatar = batas.maxWidth >= 660;
                        final panggungKarakter = Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              bottom: 0,
                              child: PulauIsometrik25D(
                                topikId: widget.spec.topikId,
                                lebar: mendatar ? 170 : 154,
                                tinggi: mendatar ? 140 : 126,
                              ),
                            ),
                            SizedBox(
                              width: mendatar ? 210 : 220,
                              height: mendatar ? 210 : 220,
                              child: NumiMascotStage(
                                ekspresi: _langkah.ekspresiNumi,
                                jumpTriggerEpoch: _lompatEpoch,
                                config: NumiStageConfig(
                                  intensitasPijar: _langkah.intensitasPijar,
                                ),
                              ),
                            ),
                          ],
                        );
                        final kartuDialog = AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          transitionBuilder: (child, animation) {
                            final curved = CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            );
                            return FadeTransition(
                              opacity: curved,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.08),
                                  end: Offset.zero,
                                ).animate(curved),
                                child: child,
                              ),
                            );
                          },
                          child: Container(
                            key: ValueKey('${widget.spec.topikId}-$_indeks'),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: NumiWarna.cahaya,
                                width: 2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x1E0D3240),
                                  blurRadius: 16,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Text(
                              teks,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontSize: widget.fase == Fase.a ? 20 : 17.5,
                                    height: 1.38,
                                    color: NumiWarna.tinta,
                                  ),
                            ),
                          ),
                        );

                        if (mendatar) {
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 240,
                                    height: 220,
                                    child: panggungKarakter,
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        kartuDialog,
                                        const SizedBox(height: 14),
                                        TombolNumi(
                                          label: _terakhir ? 'Mulai!' : 'Lanjut',
                                          lebar: double.infinity,
                                          tinggi: 54,
                                          onTap: _lanjut,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return Column(
                          children: [
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 460,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 250,
                                            maxHeight: 240,
                                          ),
                                          child: panggungKarakter,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      kartuDialog,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: TombolNumi(
                                label: _terakhir ? 'Mulai!' : 'Lanjut',
                                lebar: double.infinity,
                                tinggi: tinggiTombol,
                                onTap: _lanjut,
                              ),
                            ),
                          ],
                        );
                      },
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
}

/// Membuka sesi belajar sebuah `Pulau`, otomatis memutar `Intro Pulau` hanya
/// pada kedatangan pertama per profil (atau saat diputar ulang dari kartu `Pulau`).
Future<void> bukaSesiDenganIntro(
  BuildContext context,
  WidgetRef ref, {
  required Topik topik,
  required Widget tujuan,
  bool paksaPutarIntro = false,
  ValueChanged<LangkahIntro>? onPutarKetukan,
  VoidCallback? onHentikanAudio,
  Widget? tombolAudioPojok,
  NavigatorState? navigator,
  ProviderContainer? container,
}) async {
  // Tangkap ProviderContainer & Navigator secara sinkron sebelum await/pop agar
  // callback onSelesai tidak pernah menyentuh WidgetRef milik sheet yang sudah disposed.
  final scope = container ?? ProviderScope.containerOf(context, listen: false);
  final nav = navigator ?? Navigator.of(context);
  final pref = scope.read(preferensiPetualanganProvider);
  final audio = scope.read(layananAudioProvider);
  final sudahDitonton = pref.introPulauDitonton.contains(topik.id.toUpperCase());

  unawaited(audio.putarSfx(SfxNumi.perahuBerlayar));

  if (!paksaPutarIntro && sudahDitonton) {
    if (!nav.mounted) return;
    await nav.push(transisiNaik(tujuan));
    return;
  }

  final nama =
      scope.read(numiControllerProvider).siswa?.namaPanggilan ?? 'Teman';
  final spec = introPulauUntuk(topik.id);

  if (!nav.mounted) return;
  await nav.push(
    transisiPudar(
      PanggungIntroPulau(
        spec: spec,
        namaPanggilan: nama,
        fase: topik.fase,
        tombolAudioPojok: tombolAudioPojok ?? TombolMuteAnak(layanan: audio),
        onPutarKetukan:
            onPutarKetukan ??
            (langkah) => unawaited(
              audio.putarNarasiOgg(
                langkah.kunciAudioOgg,
                teksFallback: langkah.teksUntuk(nama),
                fase: topik.fase,
              ),
            ),
        onHentikanAudio: onHentikanAudio ?? () => unawaited(audio.hentikanSuara()),
        onSelesai: () {
          unawaited(audio.hentikanSuara());
          unawaited(
            scope
                .read(preferensiPetualanganProvider.notifier)
                .tandaiIntroPulauDitonton(topik.id),
          );
          if (!nav.mounted) return;
          nav.pushReplacement(transisiNaik(tujuan));
        },
      ),
    ),
  );
}
