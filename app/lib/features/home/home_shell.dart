import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/companion_message.dart';
import '../../data/models/topik.dart';
import '../../state/numi_controller.dart';
import '../mascot/mascot_bubble.dart';
import '../skill_map/skill_map_screen.dart';

/// Kerangka beranda tunggal **`Samudra Angka`** tanpa tab bawah:
/// 1 tombol utama `MAIN` + 2 tombol sudut atas (`Progres` & `Lemari Petualang`)
/// dikelola langsung di [SkillMapScreen], dilengkapi sapaan `Numi` adaptif fase.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  CompanionMessage? _pesan;
  Timer? _tundaCek;
  Timer? _tutup;

  static const _pemicuPentingFaseBKeAtas = {
    JenisTrigger.streakTerancam,
    JenisTrigger.lamaTidakAktif,
    JenisTrigger.masteryLulus,
    JenisTrigger.levelNaik,
    JenisTrigger.badgeBaru,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _tundaCek = Timer(const Duration(milliseconds: 700), _cekPesan);
    });
  }

  Future<void> _cekPesan() async {
    if (!mounted) return;
    CompanionMessage? pesan;
    try {
      pesan = await ref
          .read(numiControllerProvider.notifier)
          .periksaPesanMaskot();
    } catch (_) {
      return;
    }
    if (!mounted || pesan == null) return;
    final data = ref.read(numiControllerProvider);
    final rek = ref.read(learningPathProvider).rekomendasi(data);
    final faseAktif = rek?.topik.fase ?? Fase.a;
    // Keramaian adaptif fase: Fase B–C hanya tampilkan momen penting.
    if (faseAktif != Fase.a &&
        !_pemicuPentingFaseBKeAtas.contains(pesan.trigger)) {
      unawaited(
        ref.read(numiControllerProvider.notifier).tandaiPesanDibaca(pesan.id),
      );
      return;
    }
    setState(() => _pesan = pesan);
    _tutup = Timer(const Duration(seconds: 7), _sembunyikan);
  }

  Future<void> _sembunyikan() async {
    final pesan = _pesan;
    if (!mounted || pesan == null) return;
    setState(() => _pesan = null);
    try {
      await ref
          .read(numiControllerProvider.notifier)
          .tandaiPesanDibaca(pesan.id);
    } catch (_) {
      // Pesan sudah ditutup.
    }
  }

  @override
  void dispose() {
    _tundaCek?.cancel();
    _tutup?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const SkillMapScreen(),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutBack,
            left: 12,
            right: 12,
            bottom: _pesan == null ? -240 : 104,
            child: GestureDetector(
              onTap: _sembunyikan,
              child: _pesan == null
                  ? const SizedBox(height: 120)
                  : MascotBubble(
                      teks: _pesan!.isi,
                      ekspresi: _pesan!.ekspresi,
                      ukuranMaskot: 76,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
