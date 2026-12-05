import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/latar_samudra_hidup.dart';
import '../../data/models/companion_message.dart';
import '../../state/numi_controller.dart';
import '../diagnostic/diagnostic_intro_screen.dart';
import '../home/home_shell.dart';
import '../mascot/numi_mascot.dart';
import 'onboarding_screen.dart';
import '../../core/widgets/transisi.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1900), _lanjut);
  }

  void _lanjut() {
    if (!mounted) return;
    final data = ref.read(numiControllerProvider);
    final Widget tujuan;
    if (!data.sudahDaftar || data.siswa!.perluKonfirmasiKelas) {
      tujuan = const OnboardingScreen();
    } else if (data.perluDiagnostic) {
      tujuan = const DiagnosticIntroScreen();
    } else {
      tujuan = const HomeShell();
    }
    final nav = Navigator.of(context);
    final routeIni = ModalRoute.of(context);
    if (routeIni != null && !routeIni.isCurrent && routeIni.isActive) {
      // Bila dialog (mis. Gerbang Wali) terbuka di atas SplashScreen, ganti
      // route SplashScreen di bawahnya agar dialog tidak tertimpa dan tombol
      // Back tidak pernah kembali ke SplashScreen yang membeku.
      nav.replace(oldRoute: routeIni, newRoute: transisiPudar(tujuan));
    } else {
      nav.pushReplacement(transisiPudar(tujuan));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LatarSamudraHidup(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NumiMascot(
                  ukuran: 164,
                  ekspresi: EkspresiMaskot.senang,
                  melayang: false,
                ),
                const SizedBox(height: 12),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutBack,
                  builder: (context, v, child) => Opacity(
                    opacity: v.clamp(0, 1),
                    child: Transform.translate(
                      offset: Offset(0, (1 - v) * 30),
                      child: child,
                    ),
                  ),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 300),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: NumiWarna.cahaya, width: 2.4),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x280D3644),
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 14,
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Numi',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(fontSize: 52, letterSpacing: 2),
                        ),
                        const Text(
                          'Samudra Angka',
                          style: TextStyle(
                            color: NumiWarna.tintaPudar,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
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
