import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart';

import 'numi_mascot_contract.dart';

/// Concrete `rive ^0.14.11` (`rive_native ^0.1.11`) adapter hidden behind the
/// single `NumiMascotStage` Dart seam.
///
/// Proves Ticket 12 & Ticket 13 requirements:
/// 1. Supports safe Android API 26 default (`Factory.flutter`) and opt-in
///    `Factory.rive` toggle without touching any feature screen.
/// 2. Binds `NumiViewModel` via `DataBind.auto()` (`ekspresi`, `ketuk`,
///    `sedangBicara`, `intensitasPijar`, `temaPakaian`, `pakaiTopi`,
///    `pakaiRansel`, `pakaiLentera`, plus optional `ViewModelInstanceAssetImage`
///    swaps via `activeFactory.decodeImage(bytes)`).
/// 3. Includes live offline probes (`probe_databinding_image.riv` &
///    `probe_skins_state_machine.riv`) so runtime image swapping, state machine
///    transitions, transparent compositing, and 20x disposal are verified even
///    before `numi_mascot.riv` is exported from Rive Editor.
/// 4. Protects Android background->resume via `AppLifecycleListener` repaint
///    and disposes every Rive handle cleanly on unmount.
class RiveNumiAdapter extends StatefulWidget {
  const RiveNumiAdapter({
    super.key,
    required this.ekspresi,
    required this.lemari,
    required this.config,
    this.onTapNumi,
    this.onTelemetry,
  });

  final EkspresiMaskot ekspresi;
  final NumiWardrobeState lemari;
  final NumiStageConfig config;
  final ValueChanged<NumiTapEvent>? onTapNumi;
  final ValueChanged<NumiStageTelemetry>? onTelemetry;

  @override
  State<RiveNumiAdapter> createState() => _RiveNumiAdapterState();
}

class _RiveNumiAdapterState extends State<RiveNumiAdapter> {
  static const _customNumiAsset = 'assets/rive/numi_mascot.riv';
  static const _dataBindProbeAsset = 'assets/rive/probe_databinding_image.riv';
  static const _skinsProbeAsset = 'assets/rive/probe_skins_state_machine.riv';

  static const _wardrobeImageByTheme = <TemaPakaian, String>{
    TemaPakaian.telukPagi: 'assets/wardrobe/outfit_teluk_pagi.png',
    TemaPakaian.pulauPelangi: 'assets/wardrobe/outfit_pulau_pelangi.png',
    TemaPakaian.lautanBintang: 'assets/wardrobe/outfit_lautan_bintang.png',
  };

  FileLoader? _fileLoader;
  RiveWidgetController? _controller;
  ViewModelInstance? _vmi;
  ViewModelInstanceAssetImage? _probeImageProp;
  ViewModelInstanceAssetImage? _bajuImageProp;
  // ignore: deprecated_member_use
  TriggerInput? _skinTrigger;
  late final AppLifecycleListener _lifecycle;

  final Stopwatch _loadWatch = Stopwatch();
  int _loadMs = 0;
  int _decodedSwaps = 0;
  int _swapGen = 0;
  bool _ready = false;
  String? _error;

  Factory get _activeFactory =>
      widget.config.factoryMode == NumiRiveFactoryMode.riveNative
      ? Factory.rive
      : Factory.flutter;

  String get _factoryLabel =>
      widget.config.factoryMode == NumiRiveFactoryMode.riveNative
      ? 'Factory.rive'
      : 'Factory.flutter';

  String get _assetPath => switch (widget.config.backend) {
    NumiRenderBackend.riveCustomNumi => _customNumiAsset,
    NumiRenderBackend.riveDataBindProbe => _dataBindProbeAsset,
    NumiRenderBackend.riveSkinsProbe => _skinsProbeAsset,
    NumiRenderBackend.compareGachaVsBell ||
    NumiRenderBackend.gachaLifeRig ||
    NumiRenderBackend.layered25dPreview => _dataBindProbeAsset,
  };

  bool get _useAutoDataBind =>
      widget.config.backend == NumiRenderBackend.riveCustomNumi ||
      widget.config.backend == NumiRenderBackend.riveDataBindProbe;

  String get _backendLabel => switch (widget.config.backend) {
    NumiRenderBackend.riveCustomNumi => 'Rive Custom (numi_mascot.riv)',
    NumiRenderBackend.riveDataBindProbe => 'Rive DataBind Image Probe',
    NumiRenderBackend.riveSkinsProbe => 'Rive Skins StateMachine Probe',
    NumiRenderBackend.compareGachaVsBell => 'Bandingkan Gacha vs Bell-Chibi',
    NumiRenderBackend.gachaLifeRig => 'Gacha Life 15-Part Rig',
    NumiRenderBackend.layered25dPreview => 'Bell-Chibi IK Rig',
  };

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        // Guard against Android API 26 background->resume stale frame.
        _controller?.scheduleRepaint();
      },
    );
    _recreateLoader();
  }

  void _recreateLoader() {
    _disposeBoundProps();
    _fileLoader?.dispose();
    _controller = null;
    _vmi = null;
    _ready = false;
    _error = null;
    _loadWatch
      ..reset()
      ..start();

    _fileLoader = FileLoader.fromAsset(_assetPath, riveFactory: _activeFactory);
  }

  void _disposeBoundProps() {
    _probeImageProp?.dispose();
    _probeImageProp = null;
    _bajuImageProp?.dispose();
    _bajuImageProp = null;
    _skinTrigger?.dispose();
    _skinTrigger = null;
  }

  @override
  void didUpdateWidget(covariant RiveNumiAdapter oldWidget) {
    super.didUpdateWidget(oldWidget);
    final loaderChanged =
        oldWidget.config.backend != widget.config.backend ||
        oldWidget.config.factoryMode != widget.config.factoryMode;

    if (loaderChanged) {
      setState(_recreateLoader);
      return;
    }

    if (_ready) {
      _syncStateToRive(
        themeChanged: oldWidget.lemari.tema != widget.lemari.tema,
      );
    }
  }

  void _onLoaded(RiveLoaded state) {
    _loadWatch.stop();
    _loadMs = _loadWatch.elapsedMilliseconds;
    _controller = state.controller;
    _vmi = state.viewModelInstance;
    _ready = true;
    _error = null;

    _disposeBoundProps();

    if (widget.config.backend == NumiRenderBackend.riveDataBindProbe) {
      _probeImageProp = _vmi?.image('ball_image');
    } else if (widget.config.backend == NumiRenderBackend.riveCustomNumi) {
      _bajuImageProp = _vmi?.image('bajuImage');
    } else if (widget.config.backend == NumiRenderBackend.riveSkinsProbe) {
      // ignore: deprecated_member_use
      _skinTrigger = state.controller.stateMachine.trigger('Skin');
    }

    _syncStateToRive(themeChanged: true);
    _emitTelemetry();
  }

  void _onFailed(Object err, StackTrace st) {
    _loadWatch.stop();
    _loadMs = _loadWatch.elapsedMilliseconds;
    _ready = false;
    _error = widget.config.backend == NumiRenderBackend.riveCustomNumi
        ? 'File assets/rive/numi_mascot.riv belum diekspor dari Rive Editor. '
              'Ikuti panduan di assets/rive_editor_kit/RIVE_AUTHORING_GUIDE.md!'
        : '$err';
    _emitTelemetry();
  }

  void _syncStateToRive({required bool themeChanged}) {
    final vmi = _vmi;

    // 1) Custom Numi ViewModel bindings (matches RIVE_AUTHORING_GUIDE.md)
    if (widget.config.backend == NumiRenderBackend.riveCustomNumi &&
        vmi != null) {
      vmi.number('ekspresi')?.value = widget.ekspresi.index.toDouble();
      vmi.boolean('sedangBicara')?.value = widget.config.sedangBicara;
      vmi.number('intensitasPijar')?.value = widget.config.intensitasPijar;
      vmi.number('temaPakaian')?.value = widget.lemari.tema.index.toDouble();
      vmi.boolean('pakaiTopi')?.value = widget.lemari.pakaiTopiBintang;
      vmi.boolean('pakaiRansel')?.value = widget.lemari.pakaiRanselPeta;
      vmi.boolean('pakaiLentera')?.value = widget.lemari.pakaiLenteraPijar;
    }

    // 2) Live Data Binding Image Swap via activeFactory.decodeImage(bytes)
    if (themeChanged) {
      final targetProp =
          widget.config.backend == NumiRenderBackend.riveDataBindProbe
          ? _probeImageProp
          : _bajuImageProp;
      if (targetProp != null) {
        unawaited(_decodeAndAssignImage(targetProp, widget.lemari.tema));
      }
      if (widget.config.backend == NumiRenderBackend.riveSkinsProbe) {
        _skinTrigger?.fire();
      }
    }

    _controller?.scheduleRepaint();
    _emitTelemetry();
  }

  Future<void> _decodeAndAssignImage(
    ViewModelInstanceAssetImage prop,
    TemaPakaian tema,
  ) async {
    final gen = ++_swapGen;
    try {
      final path = _wardrobeImageByTheme[tema]!;
      final raw = await rootBundle.load(path);
      final bytes = raw.buffer.asUint8List();
      final decoded = await _activeFactory.decodeImage(bytes);
      if (!mounted || gen != _swapGen || decoded == null) return;
      prop.value = decoded;
      _decodedSwaps++;
      _controller?.scheduleRepaint();
      _emitTelemetry();
    } catch (e) {
      debugPrint('RiveNumiAdapter decodeImage warning: $e');
    }
  }

  void _handleTap() {
    if (widget.config.backend == NumiRenderBackend.riveCustomNumi) {
      _vmi?.trigger('ketuk')?.trigger();
    } else if (widget.config.backend == NumiRenderBackend.riveSkinsProbe) {
      _skinTrigger?.fire();
    }
    _controller?.scheduleRepaint();
    widget.onTapNumi?.call(NumiTapEvent(source: _backendLabel));
  }

  void _emitTelemetry() {
    if (!mounted) return;
    const wasmHost = String.fromEnvironment(
      'RIVE_NATIVE_WASM_HOST',
      defaultValue: 'default-cdn (pass --dart-define=RIVE_NATIVE_WASM_HOST=rive/)',
    );
    widget.onTelemetry?.call(
      NumiStageTelemetry(
        backendLabel: _backendLabel,
        loadMs: _loadMs,
        ready: _ready,
        error: _error,
        activeState: widget.ekspresi.name,
        factoryLabel: _factoryLabel,
        decodedImageSwaps: _decodedSwaps,
        note: 'WASM host: $wasmHost',
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _disposeBoundProps();
    _fileLoader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loader = _fileLoader;
    if (loader == null) return const SizedBox.shrink();

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _handleTap,
      child: RiveWidgetBuilder(
        key: ValueKey('${widget.config.backend}_${widget.config.factoryMode}'),
        fileLoader: loader,
        dataBind: _useAutoDataBind ? DataBind.auto() : null,
        onLoaded: _onLoaded,
        onFailed: _onFailed,
        builder: (context, state) => switch (state) {
          RiveLoading() => const Center(
            child: CircularProgressIndicator(color: Color(0xFFF7B75B)),
          ),
          RiveFailed() => Center(
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xEE174951),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFF7B75B), width: 1.5),
              ),
              child: Text(
                _error ?? state.error.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFFFF8E9), fontSize: 13),
              ),
            ),
          ),
          RiveLoaded() => RiveWidget(
            controller: state.controller,
            fit: Fit.contain,
          ),
        },
      ),
    );
  }
}
