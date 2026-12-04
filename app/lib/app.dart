import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/audio/layanan_audio_numi.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/latar_samudra_hidup.dart';
import 'features/mascot/numi_mascot_contract.dart';
import 'features/onboarding/splash_screen.dart';
import 'state/preferensi_petualangan_controller.dart';

class NumiApp extends StatelessWidget {
  const NumiApp({super.key, this.home, this.bilahWali, this.navigatorKey});

  final Widget? home;
  final Widget? bilahWali;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Numi',
      debugShowCheckedModeBanner: false,
      theme: NumiTema.terang,
      builder: (context, child) => _PenyelarasLemariNumi(
        child: LatarSamudraHidup(
          animasiAktif: false,
          child: Column(
            children: [
              ?bilahWali,
              Expanded(child: child!),
            ],
          ),
        ),
      ),
      home: home ?? const SplashScreen(),
    );
  }
}

/// Memasok `NumiWardrobeScope` secara otomatis bila `NumiApp` berada dalam
/// `ProviderScope`, dan jatuh aman ke default bila diuji secara mandiri.
class _PenyelarasLemariNumi extends StatelessWidget {
  const _PenyelarasLemariNumi({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final adaScope =
        context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
        null;
    if (!adaScope) {
      return NumiWardrobeScope(
        lemari: const NumiWardrobeState(),
        child: child,
      );
    }
    return Consumer(
      builder: (context, ref, inner) {
        final pref = ref.watch(preferensiPetualanganProvider);
        final audio = ref.watch(layananAudioProvider);
        return AudioNumiScope(
          layanan: audio,
          child: NumiWardrobeScope(
            lemari: pref.lemari,
            sedangBicara: audio.sedangBicara,
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => audio.tandaiGesturPengguna(),
              child: inner!,
            ),
          ),
        );
      },
      child: child,
    );
  }
}
