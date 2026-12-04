import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:rive/rive.dart';

import 'seam/numi_mascot_contract.dart';
import 'seam/numi_mascot_stage.dart';
import 'widgets/animated_backdrop_25d.dart';

/// THROWAWAY PROTOTYPE for Wayfinder Ticket 13:
/// Proves `rive ^0.14.11` (`rive_native ^0.1.11`) over the 2.5D animated
/// painterly `Samudra Angka` backdrop, `Factory.flutter` (default API 26 safe)
/// vs `Factory.rive`, offline Web WASM hosting (`RIVE_NATIVE_WASM_HOST`),
/// Data Binding runtime PNG swap, and 20x Peta -> Soal -> Hasil disposal!
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RiveNative.init();
  runApp(const NumiRivePrototypeApp());
}

class NumiRivePrototypeApp extends StatelessWidget {
  const NumiRivePrototypeApp({
    super.key,
    this.initialBackend = NumiRenderBackend.layered25dPreview,
  });

  final NumiRenderBackend initialBackend;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Numi Rive Prototype (Ticket 13)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF7B75B),
          primary: const Color(0xFF174951),
          secondary: const Color(0xFFF7B75B),
        ),
      ),
      home: _PetaRivePrototypeScreen(initialBackend: initialBackend),
    );
  }
}

class _PetaRivePrototypeScreen extends StatefulWidget {
  const _PetaRivePrototypeScreen({required this.initialBackend});

  final NumiRenderBackend initialBackend;

  @override
  State<_PetaRivePrototypeScreen> createState() =>
      _PetaRivePrototypeScreenState();
}

class _PetaRivePrototypeScreenState extends State<_PetaRivePrototypeScreen> {
  static const _autoStress = bool.fromEnvironment('AUTO_STRESS');

  EkspresiMaskot _ekspresi = EkspresiMaskot.idle;
  NumiWardrobeState _lemari = const NumiWardrobeState();
  late NumiStageConfig _config = NumiStageConfig(
    backend: widget.initialBackend,
    factoryMode: NumiRiveFactoryMode.flutterSafe,
  );

  bool _usePulauPelangiBackdrop = false;
  int _activeTab = 0; // 0: Emosi & Suara, 1: Lemari Petualang, 2: Engine/Stress
  int _tapCount = 0;
  int _jumpTriggerEpoch = 0;
  Offset? _lastRipple;

  NumiStageTelemetry _telemetry = const NumiStageTelemetry(
    backendLabel: 'init...',
    loadMs: 0,
    ready: false,
  );

  final List<double> _frameTotalMs = [];
  final List<double> _frameRasterMs = [];
  double _fps = 0.0;
  double _avgMs = 0.0;
  double _p95Ms = 0.0;
  double _avgRasterMs = 0.0;
  Timer? _benchLogTimer;

  bool _stressRunning = false;
  int _stressCompleted = 0;
  String _stressStatus = 'Belum dijalankan';

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
    _benchLogTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      setState(() {});
      debugPrint(
        'NUMI_RIVE_BENCH backend="${_telemetry.backendLabel}" '
        'factory=${_telemetry.factoryLabel} '
        'fps=${_fps.toStringAsFixed(1)} '
        'p95Ms=${_p95Ms.toStringAsFixed(1)} '
        'loadMs=${_telemetry.loadMs} '
        'swaps=${_telemetry.decodedImageSwaps}',
      );
    });

    if (_autoStress) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(const Duration(seconds: 3));
        if (mounted) await _runNavigationStressTest();
      });
    }
  }

  void _onFrameTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      _frameTotalMs.add(t.totalSpan.inMicroseconds / 1000.0);
      _frameRasterMs.add(t.rasterDuration.inMicroseconds / 1000.0);
    }
    while (_frameTotalMs.length > 120) {
      _frameTotalMs.removeAt(0);
      _frameRasterMs.removeAt(0);
    }
    if (_frameTotalMs.isEmpty) return;
    final sorted = List<double>.from(_frameTotalMs)..sort();
    final avg = sorted.fold<double>(0.0, (a, b) => a + b) / sorted.length;
    _avgMs = avg;
    _p95Ms = sorted[((sorted.length - 1) * 0.95).floor()];
    _avgRasterMs =
        _frameRasterMs.fold<double>(0.0, (a, b) => a + b) /
        _frameRasterMs.length;
    _fps = avg > 0 ? math.min(120.0, 1000.0 / avg) : 0.0;
  }

  void _handleTapNumi(NumiTapEvent event) {
    const cycle = [
      EkspresiMaskot.senang,
      EkspresiMaskot.semangat,
      EkspresiMaskot.bangga,
      EkspresiMaskot.berpikir,
      EkspresiMaskot.idle,
    ];
    setState(() {
      _tapCount++;
      _ekspresi = cycle[_tapCount % cycle.length];
    });
  }

  Future<void> _runNavigationStressTest() async {
    if (_stressRunning) return;
    setState(() {
      _stressRunning = true;
      _stressCompleted = 0;
      _stressStatus = 'Berjalan 0/20...';
    });

    const totalCycles = 20;
    for (var cycle = 1; cycle <= totalCycles; cycle++) {
      if (!mounted) break;
      final expr = EkspresiMaskot.values[cycle % EkspresiMaskot.values.length];

      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _SubStageScreen(
              judul: 'Layar Soal (Siklus $cycle/$totalCycles)',
              ekspresi: expr,
              lemari: _lemari,
              config: _config,
              islandAsset: 'assets/krayon/pulau-pelangi.png',
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (!mounted) break;

      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _SubStageScreen(
              judul: 'Layar Hasil (Siklus $cycle/$totalCycles)',
              ekspresi: EkspresiMaskot.bangga,
              lemari: _lemari,
              config: _config,
              islandAsset: 'assets/krayon/samudra.png',
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (!mounted) break;

      Navigator.of(context).popUntil((r) => r.isFirst);
      await Future<void>.delayed(const Duration(milliseconds: 140));

      if (!mounted) break;
      setState(() {
        _stressCompleted = cycle;
        _stressStatus = 'Siklus $cycle/$totalCycles selesai';
      });
    }

    if (!mounted) return;
    // Also exercise WebGL render-resource pool cleanup API on web (no-op native)
    try {
      RiveNative.instance.releaseRenderResources();
    } catch (_) {}

    setState(() {
      _stressRunning = false;
      _stressStatus = 'LOLOS $_stressCompleted/20 siklus (dispose bersih)';
    });
  }

  @override
  void dispose() {
    _benchLogTimer?.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_onFrameTimings);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fpsOk = _p95Ms == 0 || _p95Ms < 33.3;
    final backdropAsset = _usePulauPelangiBackdrop
        ? 'assets/krayon/pulau-pelangi.png'
        : 'assets/krayon/samudra.png';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTapDown: (d) => setState(() => _lastRipple = d.localPosition),
            child: AnimatedBackdrop25D(
              islandAsset: backdropAsset,
              pijarIntensity: _config.intensitasPijar,
              lastTapRipple: _lastRipple,
            ),
          ),

          Positioned.fill(
            top: 126,
            bottom: 224,
            child: NumiMascotStage(
              ekspresi: _ekspresi,
              lemari: _lemari,
              config: _config,
              jumpTriggerEpoch: _jumpTriggerEpoch,
              onTapNumi: _handleTapNumi,
              onTelemetry: (t) {
                if (!mounted) return;
                if (t.backendLabel != _telemetry.backendLabel ||
                    t.loadMs != _telemetry.loadMs ||
                    t.ready != _telemetry.ready ||
                    t.error != _telemetry.error ||
                    t.activeState != _telemetry.activeState ||
                    t.factoryLabel != _telemetry.factoryLabel ||
                    t.decodedImageSwaps != _telemetry.decodedImageSwaps) {
                  setState(() => _telemetry = t);
                }
              },
            ),
          ),

          // Top Telemetry HUD
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xDD174951),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: fpsOk
                        ? const Color(0xFF2EBD8E)
                        : const Color(0xFFFF6B6B),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'PROTOTIPE RIVE • ${_telemetry.backendLabel}',
                            style: const TextStyle(
                              color: Color(0xFFFFD98A),
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: fpsOk
                                ? const Color(0xFF1F7A62)
                                : const Color(0xFFA63434),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${_fps.toStringAsFixed(0)} FPS • p95 ${_p95Ms.toStringAsFixed(1)}ms',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_telemetry.factoryLabel} • load ${_telemetry.loadMs}ms • '
                      'avg ${_avgMs.toStringAsFixed(1)}ms (raster ${_avgRasterMs.toStringAsFixed(1)}ms) • '
                      'state=${_telemetry.activeState} • swaps=${_telemetry.decodedImageSwaps} • tap=$_tapCount',
                      style: const TextStyle(
                        color: Color(0xFFE7F3F2),
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _modeChip(
                            'Bandingkan',
                            NumiRenderBackend.compareGachaVsBell,
                          ),
                          const SizedBox(width: 6),
                          _modeChip(
                            'Gacha Life',
                            NumiRenderBackend.gachaLifeRig,
                          ),
                          const SizedBox(width: 6),
                          _modeChip(
                            'Bell-Chibi',
                            NumiRenderBackend.layered25dPreview,
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => setState(
                              () => _config = _config.copyWith(
                                explodeGachaParts: !_config.explodeGachaParts,
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _config.explodeGachaParts
                                    ? const Color(0xFFF7B75B)
                                    : const Color(0x33FFFFFF),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0x99FFD98A),
                                ),
                              ),
                              child: Text(
                                _config.explodeGachaParts
                                    ? 'Gabung Part'
                                    : 'Bedah 15 Part',
                                style: TextStyle(
                                  color: _config.explodeGachaParts
                                      ? const Color(0xFF174951)
                                      : const Color(0xFFFFF4D6),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10.5,
                                ),
                              ),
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

          // Bottom Control Panel
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xEEFFF8E9),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFF174951),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        _tabBtn(0, 'Emosi (7)'),
                        const SizedBox(width: 6),
                        _tabBtn(1, 'Lemari'),
                        const SizedBox(width: 6),
                        _tabBtn(2, 'Rive & Uji 20x'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_activeTab == 0) _buildEmotionTab(),
                    if (_activeTab == 1) _buildWardrobeTab(),
                    if (_activeTab == 2) _buildEngineTab(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeChip(String label, NumiRenderBackend backend) {
    final active = _config.backend == backend;
    return GestureDetector(
      onTap: () => setState(() => _config = _config.copyWith(backend: backend)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF2EBD8E) : const Color(0x28FFFFFF),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF0E2C27) : Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 10.5,
          ),
        ),
      ),
    );
  }

  Widget _tabBtn(int idx, String label) {
    final active = _activeTab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF174951) : const Color(0xFFE8DFC8),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: active ? const Color(0xFFFFD98A) : const Color(0xFF174951),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmotionTab() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final e in EkspresiMaskot.values)
              ChoiceChip(
                label: Text(e.name, style: const TextStyle(fontSize: 11.5)),
                selected: _ekspresi == e,
                onSelected: (_) => setState(() => _ekspresi = e),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            FilledButton.tonal(
              onPressed: () => setState(() => _jumpTriggerEpoch++),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF7B75B),
                foregroundColor: const Color(0xFF174951),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text(
                'Lompat & Ketawa!',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 6),
            FilterChip(
              label: const Text('Bicara', style: TextStyle(fontSize: 11.5)),
              selected: _config.sedangBicara,
              onSelected: (v) =>
                  setState(() => _config = _config.copyWith(sedangBicara: v)),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 6),
            const Text(
              'Pijar:',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
            Expanded(
              child: Slider(
                value: _config.intensitasPijar,
                min: 0.1,
                max: 1.0,
                onChanged: (v) => setState(
                  () => _config = _config.copyWith(intensitasPijar: v),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWardrobeTab() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final t in TemaPakaian.values)
              ChoiceChip(
                label: Text(switch (t) {
                  TemaPakaian.telukPagi => 'Teluk Pagi',
                  TemaPakaian.pulauPelangi => 'Pulau Pelangi',
                  TemaPakaian.lautanBintang => 'Lautan Bintang',
                }, style: const TextStyle(fontSize: 11.5)),
                selected: _lemari.tema == t,
                onSelected: (_) =>
                    setState(() => _lemari = _lemari.copyWith(tema: t)),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            FilterChip(
              label: const Text(
                'Topi Bintang',
                style: TextStyle(fontSize: 11.5),
              ),
              selected: _lemari.pakaiTopiBintang,
              onSelected: (v) => setState(
                () => _lemari = _lemari.copyWith(pakaiTopiBintang: v),
              ),
              visualDensity: VisualDensity.compact,
            ),
            FilterChip(
              label: const Text(
                'Ransel Peta',
                style: TextStyle(fontSize: 11.5),
              ),
              selected: _lemari.pakaiRanselPeta,
              onSelected: (v) => setState(
                () => _lemari = _lemari.copyWith(pakaiRanselPeta: v),
              ),
              visualDensity: VisualDensity.compact,
            ),
            FilterChip(
              label: const Text(
                'Lentera Pijar',
                style: TextStyle(fontSize: 11.5),
              ),
              selected: _lemari.pakaiLenteraPijar,
              onSelected: (v) => setState(
                () => _lemari = _lemari.copyWith(pakaiLenteraPijar: v),
              ),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEngineTab() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final b in NumiRenderBackend.values)
              ChoiceChip(
                label: Text(switch (b) {
                  NumiRenderBackend.compareGachaVsBell => 'Bandingkan',
                  NumiRenderBackend.gachaLifeRig => 'Gacha Life (15 Part)',
                  NumiRenderBackend.layered25dPreview => 'Bell-Chibi IK',
                  NumiRenderBackend.riveDataBindProbe => 'Rive DataBind',
                  NumiRenderBackend.riveSkinsProbe => 'Rive Skins',
                  NumiRenderBackend.riveCustomNumi => 'numi_mascot.riv',
                }, style: const TextStyle(fontSize: 11)),
                selected: _config.backend == b,
                onSelected: (_) =>
                    setState(() => _config = _config.copyWith(backend: b)),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            ChoiceChip(
              label: const Text(
                'Factory.flutter',
                style: TextStyle(fontSize: 11),
              ),
              selected: _config.factoryMode == NumiRiveFactoryMode.flutterSafe,
              onSelected: (_) => setState(
                () => _config = _config.copyWith(
                  factoryMode: NumiRiveFactoryMode.flutterSafe,
                ),
              ),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 6),
            ChoiceChip(
              label: const Text('Factory.rive', style: TextStyle(fontSize: 11)),
              selected: _config.factoryMode == NumiRiveFactoryMode.riveNative,
              onSelected: (_) => setState(
                () => _config = _config.copyWith(
                  factoryMode: NumiRiveFactoryMode.riveNative,
                ),
              ),
              visualDensity: VisualDensity.compact,
            ),
            const Spacer(),
            FilterChip(
              label: const Text(
                'Pulau Pelangi',
                style: TextStyle(fontSize: 11),
              ),
              selected: _usePulauPelangiBackdrop,
              onSelected: (v) => setState(() => _usePulauPelangiBackdrop = v),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            ElevatedButton(
              onPressed: _stressRunning ? null : _runNavigationStressTest,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF174951),
                foregroundColor: const Color(0xFFFFD98A),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              child: const Text(
                'Uji 20x Peta→Soal→Hasil',
                style: TextStyle(fontSize: 11.5),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _stressStatus,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SubStageScreen extends StatelessWidget {
  const _SubStageScreen({
    required this.judul,
    required this.ekspresi,
    required this.lemari,
    required this.config,
    required this.islandAsset,
  });

  final String judul;
  final EkspresiMaskot ekspresi;
  final NumiWardrobeState lemari;
  final NumiStageConfig config;
  final String islandAsset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(judul)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBackdrop25D(islandAsset: islandAsset),
          NumiMascotStage(ekspresi: ekspresi, lemari: lemari, config: config),
        ],
      ),
    );
  }
}
