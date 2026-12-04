import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'seam/numi_mascot_contract.dart';
import 'seam/numi_mascot_stage.dart';
import 'widgets/animated_backdrop_25d.dart';

/// THROWAWAY PROTOTYPE for Wayfinder Ticket 06:
/// Proves `flutter_scene ^0.24.6` modular 3D Numi over 2.5D animated backdrop,
/// Impeller OpenGL ES performance (`UnlitMaterial` vs PBR, `renderScale`),
/// raycast tap + skeletal blending + UV-swap face atlas + sockets + 20x nav disposal.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NumiPrototypeApp());
}

class NumiPrototypeApp extends StatelessWidget {
  const NumiPrototypeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Numi 3D Prototype (Ticket 06)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFF7B75B),
          primary: const Color(0xFF174951),
          secondary: const Color(0xFFF7B75B),
        ),
      ),
      home: const _PetaPrototypeScreen(),
    );
  }
}

class _PetaPrototypeScreen extends StatefulWidget {
  const _PetaPrototypeScreen();

  @override
  State<_PetaPrototypeScreen> createState() => _PetaPrototypeScreenState();
}

class _PetaPrototypeScreenState extends State<_PetaPrototypeScreen> {
  static const _autoStress = bool.fromEnvironment('AUTO_STRESS');
  static const _initialRenderScaleRaw = String.fromEnvironment(
    'RENDER_SCALE',
    defaultValue: '0.75',
  );
  static const _initialPbr = bool.fromEnvironment('USE_PBR');
  static const _initialRuntimeGlb = bool.fromEnvironment('USE_RUNTIME_GLB');

  EkspresiMaskot _ekspresi = EkspresiMaskot.senang;
  NumiWardrobeState _lemari = const NumiWardrobeState();
  late NumiStageConfig _config = NumiStageConfig(
    backend: NumiRenderBackend.flutterScene3d,
    shadingMode: _initialPbr
        ? NumiShadingMode.pbrNoShadow
        : NumiShadingMode.unlitPainterly,
    assetLoadMode: _initialRuntimeGlb
        ? NumiAssetLoadMode.runtimeGlb
        : NumiAssetLoadMode.precompiledFsceneb,
    renderScale: double.tryParse(_initialRenderScaleRaw) ?? 0.75,
    disableAntiAliasing: true,
  );

  bool _usePulauPelangiBackdrop = false;
  double _yawRadians = 0.0;
  int _activeTab = 0; // 0: Ekspresi, 1: Lemari, 2: Engine/Benchmark
  int _tapCount = 0;
  Offset? _lastEmptyTap;
  int _rippleEpoch = 0;

  NumiStageTelemetry _telemetry = const NumiStageTelemetry(
    backendLabel: 'init...',
    loadMs: 0,
    ready: false,
  );

  // Rolling frame-timing metrics (last 120 frames)
  final List<double> _frameTotalMs = [];
  final List<double> _frameRasterMs = [];
  double _fps = 0.0;
  double _avgMs = 0.0;
  double _p95Ms = 0.0;
  double _avgRasterMs = 0.0;
  Timer? _benchLogTimer;

  // 20x Peta -> Soal -> Hasil stress test state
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
        'NUMI_BENCH backend="${_telemetry.backendLabel}" '
        'scale=${_config.renderScale} '
        'fps=${_fps.toStringAsFixed(1)} '
        'avgMs=${_avgMs.toStringAsFixed(1)} '
        'p95Ms=${_p95Ms.toStringAsFixed(1)} '
        'rasterMs=${_avgRasterMs.toStringAsFixed(1)} '
        'loadMs=${_telemetry.loadMs} '
        'mem="${_telemetry.memorySummary}"',
      );
    });

    if (_autoStress) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Future<void>.delayed(const Duration(seconds: 5));
        if (mounted) {
          await _runNavigationStressTest();
        }
      });
    }
  }

  void _onFrameTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      final total = t.totalSpan.inMicroseconds / 1000.0;
      final raster = t.rasterDuration.inMicroseconds / 1000.0;
      _frameTotalMs.add(total);
      _frameRasterMs.add(raster);
    }
    while (_frameTotalMs.length > 120) {
      _frameTotalMs.removeAt(0);
      _frameRasterMs.removeAt(0);
    }
    if (_frameTotalMs.isEmpty) return;
    final sorted = List<double>.from(_frameTotalMs)..sort();
    final sum = sorted.fold<double>(0.0, (a, b) => a + b);
    final avg = sum / sorted.length;
    final p95Index = ((sorted.length - 1) * 0.95).floor();
    final rasterSum = _frameRasterMs.fold<double>(0.0, (a, b) => a + b);

    _avgMs = avg;
    _p95Ms = sorted[p95Index];
    _avgRasterMs = rasterSum / _frameRasterMs.length;
    _fps = avg > 0 ? math.min(120.0, 1000.0 / avg) : 0.0;
  }

  void _handleTapNumi(NumiTapEvent event) {
    const tapCycle = [
      EkspresiMaskot.senang,
      EkspresiMaskot.semangat,
      EkspresiMaskot.bangga,
      EkspresiMaskot.berpikir,
    ];
    setState(() {
      _tapCount++;
      _ekspresi = tapCycle[_tapCount % tapCycle.length];
    });
    debugPrint(
      'NUMI_TAP count=$_tapCount node=${event.hitNodeName} '
      'dist=${event.distance?.toStringAsFixed(2)} nextExpr=${_ekspresi.name}',
    );
  }

  Future<void> _runNavigationStressTest() async {
    if (_stressRunning) return;
    setState(() {
      _stressRunning = true;
      _stressCompleted = 0;
      _stressStatus = 'Berjalan 0/20...';
    });
    debugPrint(
      'NUMI_STRESS_START cycles=20 mem="${_telemetry.memorySummary}"',
    );

    const totalCycles = 20;
    for (var cycle = 1; cycle <= totalCycles; cycle++) {
      if (!mounted) break;
      final expr = EkspresiMaskot.values[cycle % EkspresiMaskot.values.length];

      // Step 1: Peta -> Soal (mounts fresh Scene #2)
      final soalRoute = MaterialPageRoute<void>(
        builder: (_) => _SubStageScreen(
          judul: 'Layar Soal (Siklus $cycle/$totalCycles)',
          subjudul: 'Menguji mount & dispose Scene saat masuk Soal',
          ekspresi: expr,
          lemari: _lemari,
          config: _config,
          islandAsset: 'assets/krayon/pulau-pelangi.png',
        ),
      );
      unawaited(Navigator.of(context).push(soalRoute));
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) break;

      // Step 2: Soal -> Hasil (mounts fresh Scene #3)
      final hasilRoute = MaterialPageRoute<void>(
        builder: (_) => _SubStageScreen(
          judul: 'Layar Hasil (Siklus $cycle/$totalCycles)',
          subjudul: 'Menguji Scene.dispose() beruntun Peta -> Soal -> Hasil',
          ekspresi: EkspresiMaskot.bangga,
          lemari: _lemari,
          config: _config,
          islandAsset: 'assets/krayon/samudra.png',
        ),
      );
      unawaited(Navigator.of(context).push(hasilRoute));
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) break;

      // Pop back to Peta (disposes Hasil + Soal Scenes)
      Navigator.of(context).popUntil((r) => r.isFirst);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      if (!mounted) break;
      setState(() {
        _stressCompleted = cycle;
        _stressStatus = 'Siklus $cycle/$totalCycles selesai';
      });
      if (cycle % 5 == 0) {
        debugPrint(
          'NUMI_STRESS_PROGRESS cycle=$cycle/20 mem="${_telemetry.memorySummary}"',
        );
      }
    }

    if (!mounted) return;
    setState(() {
      _stressRunning = false;
      _stressStatus = 'LOLOS $_stressCompleted/20 siklus (tanpa crash)';
    });
    debugPrint(
      'NUMI_STRESS_DONE cycles=$_stressCompleted/20 mem="${_telemetry.memorySummary}"',
    );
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
          // 1) Animated 2.5D painterly island backdrop
          AnimatedBackdrop25D(
            islandAsset: backdropAsset,
            parallaxX: math.sin(_yawRadians),
            lastTapRipple: _lastEmptyTap,
            rippleEpoch: _rippleEpoch,
          ),

          // 2) Transparent 3D Numi behind the single Dart seam (`NumiMascotStage`)
          Positioned.fill(
            top: 90,
            bottom: 196,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragUpdate: (d) {
                setState(() {
                  _yawRadians += d.delta.dx * 0.015;
                });
              },
              child: NumiMascotStage(
                ekspresi: _ekspresi,
                lemari: _lemari,
                config: _config,
                yawRadians: _yawRadians,
                onTapNumi: _handleTapNumi,
                onTapEmpty: (pos) {
                  setState(() {
                    _lastEmptyTap = pos + const Offset(0, 90);
                    _rippleEpoch++;
                  });
                },
                onTelemetry: (t) {
                  if (!mounted) return;
                  if (t.backendLabel != _telemetry.backendLabel ||
                      t.loadMs != _telemetry.loadMs ||
                      t.lastHitNode != _telemetry.lastHitNode ||
                      t.memorySummary != _telemetry.memorySummary ||
                      t.activeAnimation != _telemetry.activeAnimation ||
                      t.faceUvCell != _telemetry.faceUvCell ||
                      t.error != _telemetry.error ||
                      t.ready != _telemetry.ready) {
                    setState(() => _telemetry = t);
                  }
                },
              ),
            ),
          ),

          // 3) Top Live Benchmark HUD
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
                            'PROTOTIPE T06 • ${_telemetry.backendLabel}',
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
                                ? const Color(0xFF2EBD8E)
                                : const Color(0xFFFF6B6B),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${_fps.toStringAsFixed(0)} FPS | p95 ${_p95Ms.toStringAsFixed(1)}ms',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Load: ${_telemetry.loadMs}ms • Scale: ${_config.renderScale} • '
                      'Anim: ${_telemetry.activeAnimation} • UV: ${_telemetry.faceUvCell} • '
                      'Tap($_tapCount): ${_telemetry.lastHitNode ?? "-"}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_telemetry.memorySummary.isNotEmpty)
                      Text(
                        'GPU Cache: ${_telemetry.memorySummary} • Stress: $_stressStatus',
                        style: const TextStyle(
                          color: Color(0xFFCFF2E8),
                          fontSize: 10,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ),
          ),

          // 4) Bottom Interactive Prototype Control Deck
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
                  color: const Color(0xF2FFFDF5),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFCBBDA1),
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x28174951),
                      blurRadius: 12,
                      offset: Offset(0, -2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        _TabButton(
                          label: 'Ekspresi (6)',
                          selected: _activeTab == 0,
                          onTap: () => setState(() => _activeTab = 0),
                        ),
                        const SizedBox(width: 6),
                        _TabButton(
                          label: 'Lemari Petualang',
                          selected: _activeTab == 1,
                          onTap: () => setState(() => _activeTab = 1),
                        ),
                        const SizedBox(width: 6),
                        _TabButton(
                          label: 'Engine & Stress',
                          selected: _activeTab == 2,
                          onTap: () => setState(() => _activeTab = 2),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_activeTab == 0) _buildExpressionControls(),
                    if (_activeTab == 1) _buildWardrobeControls(),
                    if (_activeTab == 2) _buildEngineControls(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpressionControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final expr in EkspresiMaskot.values)
              ChoiceChip(
                label: Text(expr.name, style: const TextStyle(fontSize: 12)),
                selected: _ekspresi == expr,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() => _ekspresi = expr),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Ketuk Numi (raycast) / geser untuk putar 360°',
              style: TextStyle(fontSize: 11, color: Color(0xFF5D7675)),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => setState(() => _yawRadians = 0.0),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text('Reset Sudut', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWardrobeControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          alignment: WrapAlignment.center,
          children: [
            ChoiceChip(
              label: const Text('Rompi Penjelajah', style: TextStyle(fontSize: 11.5)),
              selected: _lemari.siluet == SiluetPakaian.vestExplorer,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(
                () => _lemari = _lemari.copyWith(
                  siluet: SiluetPakaian.vestExplorer,
                ),
              ),
            ),
            ChoiceChip(
              label: const Text('Ponco Laut', style: TextStyle(fontSize: 11.5)),
              selected: _lemari.siluet == SiluetPakaian.coatPoncho,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(
                () => _lemari = _lemari.copyWith(
                  siluet: SiluetPakaian.coatPoncho,
                ),
              ),
            ),
            for (final (tema, label) in const [
              (TemaPakaian.telukPagi, 'Teluk Pagi'),
              (TemaPakaian.pulauPelangi, 'Pulau Pelangi'),
              (TemaPakaian.lautanBintang, 'Lautan Bintang'),
            ])
              ChoiceChip(
                label: Text(label, style: const TextStyle(fontSize: 11.5)),
                selected: _lemari.tema == tema,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(
                  () => _lemari = _lemari.copyWith(tema: tema),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          alignment: WrapAlignment.center,
          children: [
            FilterChip(
              label: const Text('Topi (head_socket)', style: TextStyle(fontSize: 11)),
              selected: _lemari.pakaiTopiBintang,
              visualDensity: VisualDensity.compact,
              onSelected: (v) => setState(
                () => _lemari = _lemari.copyWith(pakaiTopiBintang: v),
              ),
            ),
            FilterChip(
              label: const Text('Ransel (back_socket)', style: TextStyle(fontSize: 11)),
              selected: _lemari.pakaiRanselPeta,
              visualDensity: VisualDensity.compact,
              onSelected: (v) => setState(
                () => _lemari = _lemari.copyWith(pakaiRanselPeta: v),
              ),
            ),
            FilterChip(
              label: const Text('Pijar (waist_socket)', style: TextStyle(fontSize: 11)),
              selected: _lemari.pakaiLenteraPijar,
              visualDensity: VisualDensity.compact,
              onSelected: (v) => setState(
                () => _lemari = _lemari.copyWith(pakaiLenteraPijar: v),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEngineControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          alignment: WrapAlignment.center,
          children: [
            ChoiceChip(
              label: const Text('3D flutter_scene', style: TextStyle(fontSize: 11)),
              selected: _config.backend == NumiRenderBackend.flutterScene3d,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(
                () => _config = _config.copyWith(
                  backend: NumiRenderBackend.flutterScene3d,
                ),
              ),
            ),
            ChoiceChip(
              label: const Text('2.5D Tier-2 Seam', style: TextStyle(fontSize: 11)),
              selected: _config.backend == NumiRenderBackend.tier2Layered25d,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(
                () => _config = _config.copyWith(
                  backend: NumiRenderBackend.tier2Layered25d,
                ),
              ),
            ),
            ChoiceChip(
              label: const Text('Unlit', style: TextStyle(fontSize: 11)),
              selected: _config.shadingMode == NumiShadingMode.unlitPainterly,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(
                () => _config = _config.copyWith(
                  shadingMode: NumiShadingMode.unlitPainterly,
                ),
              ),
            ),
            ChoiceChip(
              label: const Text('PBR (0 shadow)', style: TextStyle(fontSize: 11)),
              selected: _config.shadingMode == NumiShadingMode.pbrNoShadow,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(
                () => _config = _config.copyWith(
                  shadingMode: NumiShadingMode.pbrNoShadow,
                ),
              ),
            ),
            ChoiceChip(
              label: const Text('.fsceneb', style: TextStyle(fontSize: 11)),
              selected:
                  _config.assetLoadMode == NumiAssetLoadMode.precompiledFsceneb,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(
                () => _config = _config.copyWith(
                  assetLoadMode: NumiAssetLoadMode.precompiledFsceneb,
                ),
              ),
            ),
            ChoiceChip(
              label: const Text('fromGlbAsset', style: TextStyle(fontSize: 11)),
              selected: _config.assetLoadMode == NumiAssetLoadMode.runtimeGlb,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => setState(
                () => _config = _config.copyWith(
                  assetLoadMode: NumiAssetLoadMode.runtimeGlb,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          alignment: WrapAlignment.center,
          children: [
            for (final scale in const [0.65, 0.75, 1.0])
              ChoiceChip(
                label: Text('Scale $scale', style: const TextStyle(fontSize: 11)),
                selected: (_config.renderScale - scale).abs() < 0.01,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(
                  () => _config = _config.copyWith(renderScale: scale),
                ),
              ),
            ActionChip(
              label: Text(
                _usePulauPelangiBackdrop ? 'Latar: Pelangi' : 'Latar: Samudra',
                style: const TextStyle(fontSize: 11),
              ),
              visualDensity: VisualDensity.compact,
              onPressed: () => setState(
                () => _usePulauPelangiBackdrop = !_usePulauPelangiBackdrop,
              ),
            ),
            FilledButton.tonal(
              onPressed: _stressRunning ? null : _runNavigationStressTest,
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
              child: Text(
                _stressRunning
                    ? 'Stress $_stressCompleted/20...'
                    : 'Stress Test 20x Nav',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF174951) : const Color(0xFFEFE6D4),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? const Color(0xFFFFD98A) : const Color(0xFF244D51),
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary screen pushed during the 20x `Peta -> Soal -> Hasil` stress test
/// to exercise repeated `Scene` creation + `Scene.dispose()` across routes.
class _SubStageScreen extends StatelessWidget {
  const _SubStageScreen({
    required this.judul,
    required this.subjudul,
    required this.ekspresi,
    required this.lemari,
    required this.config,
    required this.islandAsset,
  });

  final String judul;
  final String subjudul;
  final EkspresiMaskot ekspresi;
  final NumiWardrobeState lemari;
  final NumiStageConfig config;
  final String islandAsset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(judul, style: const TextStyle(fontSize: 15)),
        backgroundColor: const Color(0xFF174951),
        foregroundColor: const Color(0xFFFFD98A),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBackdrop25D(islandAsset: islandAsset),
          NumiMascotStage(
            ekspresi: ekspresi,
            lemari: lemari,
            config: config,
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Card(
              color: const Color(0xEEFFFDF5),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  subjudul,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF244D51),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
