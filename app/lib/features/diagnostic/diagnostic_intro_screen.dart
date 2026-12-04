import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/latar_samudra_hidup.dart';
import '../../core/widgets/tombol_numi.dart';
import '../../core/widgets/transisi.dart';
import '../../data/models/catatan_belajar.dart';
import '../../state/numi_controller.dart';
import '../mascot/numi_mascot.dart';
import '../skill_map/peta_kepulauan_25d.dart';
import 'diagnostic_screen.dart';

class DiagnosticIntroScreen extends ConsumerWidget {
  const DiagnosticIntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(numiControllerProvider);
    final nama = data.siswa?.namaPanggilan ?? 'Teman';
    final labelTombol = data.sesiDiagnostic?.ditutup == false
        ? 'Lanjutkan pemetaan'
        : 'Ayo mulai';

    void mulai() => Navigator.of(context).push(
      transisiNaik(const DiagnosticScreen()),
    );

    return Scaffold(
      body: LatarSamudraHidup(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, batas) {
              final mendatar = batas.maxWidth >= 680;
              final visual = SizedBox(
                width: 210,
                height: 170,
                child: Stack(
                  alignment: Alignment.center,
                  children: const [
                    Positioned(
                      bottom: 0,
                      child: PulauIsometrik25D(
                        topikId: 'T01',
                        status: StatusTopik.perluLatihan,
                        lebar: 158,
                        tinggi: 130,
                      ),
                    ),
                    Positioned(
                      top: 0,
                      child: NumiMascot(ukuran: 112, melayang: false),
                    ),
                  ],
                ),
              );
              final kartuTeks = Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  border: Border.all(color: NumiWarna.cahaya, width: 2),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x220E3645),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Membaca Peta',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Yuk coba beberapa soal dulu, $nama! Biar Numi pilih pulau awalmu.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: NumiWarna.tinta,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              );

              if (mendatar) {
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          visual,
                          const SizedBox(width: 28),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                kartuTeks,
                                const SizedBox(height: 16),
                                TombolNumi(
                                  label: labelTombol,
                                  lebar: double.infinity,
                                  onTap: mulai,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 468),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                    child: Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  visual,
                                  const SizedBox(height: 18),
                                  kartuTeks,
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TombolNumi(
                          label: labelTombol,
                          lebar: double.infinity,
                          onTap: mulai,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
