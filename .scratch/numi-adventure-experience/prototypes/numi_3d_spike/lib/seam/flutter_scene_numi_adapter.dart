import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'numi_mascot_contract.dart';

/// Concrete `flutter_scene ^0.24.6` adapter hidden behind the `NumiMascotStage` seam.
///
/// Proves Ticket 06 requirements:
/// 1. Transparent `SceneView` (`scene.skybox = null`) over 2.5D animated backdrop.
/// 2. Live switching between `UnlitMaterial` (baked AO painterly) and
///    `PhysicallyBasedMaterial` (1 directional light, `castsShadow: false`) plus
///    dynamic `Scene.renderScale` (0.65 / 0.75 / 1.0).
/// 3. Smooth skeletal blending across `anim_idle` + 6 `EkspresiMaskot` clips,
///    zero-upload face expression UV-swap via `baseColorTextureTransform` + auto blink,
///    and triangle `scene.raycast` tap picking.
/// 4. Modular `Set Pakaian` (`node.visible` + runtime `Texture2D.fromAsset` swap)
///    and 3 bone sockets (`head_socket`, `back_socket`, `waist_socket`) via `socket.add`.
/// 5. Clean `Scene.dispose()` + `releaseTransientRenderTargets()` on unmount.
class FlutterSceneNumiAdapter extends StatefulWidget {
  const FlutterSceneNumiAdapter({
    super.key,
    required this.ekspresi,
    required this.lemari,
    required this.config,
    required this.yawRadians,
    this.onTapNumi,
    this.onTapEmpty,
    this.onTelemetry,
  });

  final EkspresiMaskot ekspresi;
  final NumiWardrobeState lemari;
  final NumiStageConfig config;
  final double yawRadians;
  final ValueChanged<NumiTapEvent>? onTapNumi;
  final ValueChanged<Offset>? onTapEmpty;
  final ValueChanged<NumiStageTelemetry>? onTelemetry;

  @override
  State<FlutterSceneNumiAdapter> createState() =>
      _FlutterSceneNumiAdapterState();
}

class _MaterialPair {
  _MaterialPair({
    required this.primitive,
    required this.pbr,
    required this.unlit,
  });

  final MeshPrimitive primitive;
  final PhysicallyBasedMaterial pbr;
  final UnlitMaterial unlit;
}

class _FlutterSceneNumiAdapterState extends State<FlutterSceneNumiAdapter> {
  static const _baseModelPath = 'assets/models/numi_base.glb';
  static const _hatModelPath = 'assets/models/acc_head_star_hat.glb';
  static const _packModelPath = 'assets/models/acc_back_map_pack.glb';
  static const _lanternModelPath = 'assets/models/acc_waist_lantern_pijar.glb';

  static const _outfitTexturePaths = <TemaPakaian, String>{
    TemaPakaian.telukPagi: 'assets/textures/outfit_teluk_pagi.jpg',
    TemaPakaian.pulauPelangi: 'assets/textures/outfit_pulau_pelangi.jpg',
    TemaPakaian.lautanBintang: 'assets/textures/outfit_lautan_bintang.jpg',
  };

  /// Face expression atlas cells (2 cols x 4 rows => uScale=0.5, vScale=0.25).
  static const _faceCells = <EkspresiMaskot, (int, int)>{
    EkspresiMaskot.senang: (0, 0),
    EkspresiMaskot.berpikir: (1, 0),
    EkspresiMaskot.semangat: (0, 1),
    EkspresiMaskot.sedih: (1, 1),
    EkspresiMaskot.mengantuk: (0, 2),
    EkspresiMaskot.bangga: (1, 2),
  };
  static const _blinkCell = (0, 3);

  late Scene _scene;
  Node? _turntable;
  Node? _numiRoot;

  Node? _vestNode;
  Node? _ponchoNode;
  Node? _faceNode;
  Node? _headSocket;
  Node? _backSocket;
  Node? _waistSocket;

  Node? _hatNode;
  Node? _packNode;
  Node? _lanternNode;

  final List<_MaterialPair> _allMaterialPairs = [];
  final List<_MaterialPair> _outfitMaterialPairs = [];
  final List<_MaterialPair> _faceMaterialPairs = [];
  final Map<TemaPakaian, Texture2D> _loadedOutfitTextures = {};

  final Map<String, AnimationClip> _clips = {};
  AnimationClip? _idleClip;
  AnimationClip? _activeActionClip;
  AnimationClip? _fadingOutClip;
  double _blendProgress = 1.0;
  double _blinkCooldown = 2.6;
  double _blinkRemaining = 0.0;
  double _tapBounceTimer = 0.0;

  bool _loading = true;
  String? _error;
  int _loadMs = 0;
  String? _lastHitNode;
  String _activeAnimName = 'anim_idle';
  String _faceUvLabel = '(0,0)';
  int _loadGeneration = 0;
  double _telemetryAccum = 0.0;

  final PerspectiveCamera _camera = PerspectiveCamera(
    position: vm.Vector3(0.0, 0.62, 1.95),
    target: vm.Vector3(0.0, 0.56, 0.0),
    fovRadiansY: math.pi / 4.8,
  );

  @override
  void initState() {
    super.initState();
    _scene = _createConfiguredScene(widget.config);
    _loadModel();
  }

  Scene _createConfiguredScene(NumiStageConfig cfg) {
    final s = Scene();
    // Transparent canvas over 2.5D animated backdrop!
    s.skybox = null;
    s.renderScale = cfg.renderScale;
    s.antiAliasingMode = cfg.disableAntiAliasing
        ? AntiAliasingMode.none
        : AntiAliasingMode.auto;
    _applySceneLighting(s, cfg.shadingMode);
    return s;
  }

  void _applySceneLighting(Scene s, NumiShadingMode mode) {
    if (mode == NumiShadingMode.pbrNoShadow) {
      s.environmentIntensity = 0.75;
      s.directionalLight = DirectionalLight(
        direction: vm.Vector3(-0.35, -0.85, -0.55),
        color: vm.Vector3(1.0, 0.96, 0.90),
        intensity: 2.2,
        castsShadow: false,
      );
    } else {
      // UnlitMaterial ignores scene lighting; drop directional light to minimize state.
      s.environmentIntensity = 0.0;
      s.directionalLight = null;
    }
  }

  Future<Node> _loadAssetNode(String path, NumiAssetLoadMode mode) {
    return switch (mode) {
      NumiAssetLoadMode.precompiledFsceneb => loadScene(path),
      NumiAssetLoadMode.runtimeGlb => Node.fromGlbAsset(path),
    };
  }

  Future<void> _loadModel() async {
    final gen = ++_loadGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });

    final sw = Stopwatch()..start();
    try {
      await Scene.initializeStaticResources();
      final mode = widget.config.assetLoadMode;
      final base = await _loadAssetNode(_baseModelPath, mode);
      final hat = await _loadAssetNode(_hatModelPath, mode);
      final pack = await _loadAssetNode(_packModelPath, mode);
      final lantern = await _loadAssetNode(_lanternModelPath, mode);

      if (!mounted || gen != _loadGeneration) return;

      _scene.removeAll();
      _allMaterialPairs.clear();
      _outfitMaterialPairs.clear();
      _faceMaterialPairs.clear();
      _clips.clear();

      // glTF +Z faces the viewer in authoring space; flutter_scene applies a
      // source handedness flip on import, so rotate base Y by pi to face camera.
      final turntable = Node(name: 'numi_turntable')
        ..rotation = vm.Quaternion.axisAngle(
          vm.Vector3(0, 1, 0),
          math.pi + widget.yawRadians,
        );
      turntable.add(base);
      _scene.add(turntable);

      _turntable = turntable;
      _numiRoot = base;
      _vestNode = base.getChildByName('outfit_vest_explorer');
      _ponchoNode = base.getChildByName('outfit_coat_poncho');
      _faceNode = base.getChildByName('mesh_numi_face');
      _headSocket = base.getChildByName('head_socket');
      _backSocket = base.getChildByName('back_socket');
      _waistSocket = base.getChildByName('waist_socket');

      _hatNode = hat;
      _packNode = pack;
      _lanternNode = lantern;

      // Index materials for zero-reload Unlit <-> PBR switching + UV/texture swaps.
      _registerSubtreeMaterials(base);
      _registerSubtreeMaterials(hat);
      _registerSubtreeMaterials(pack);
      _registerSubtreeMaterials(lantern);

      // Keep face patch rendered cleanly over opaque head geometry.
      _faceNode?.renderOrder = 5.0;

      // Bind all 7 skeletal animations from numi_base.glb.
      for (final anim in base.parsedAnimations) {
        final clip = base.createAnimationClip(anim);
        clip.loop = true;
        clip.weight = 0.0;
        _clips[anim.name] = clip;
      }
      _idleClip = _clips['anim_idle'];
      if (_idleClip != null) {
        _idleClip!
          ..loop = true
          ..weight = 1.0
          ..play();
      }

      // Apply initial shading, wardrobe, sockets, and expression!
      _applyShadingMode(widget.config.shadingMode);
      _applyWardrobeVisibilityAndSockets(widget.lemari);
      await _applyOutfitTexture(widget.lemari.tema, gen);
      _applyExpression(widget.ekspresi, animate: false);

      sw.stop();
      if (!mounted || gen != _loadGeneration) return;

      setState(() {
        _loading = false;
        _loadMs = sw.elapsedMilliseconds;
      });
      _emitTelemetry();
    } catch (e, st) {
      debugPrint('FlutterSceneNumiAdapter load error: $e\n$st');
      if (!mounted || gen != _loadGeneration) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
      _emitTelemetry();
    }
  }

  void _registerSubtreeMaterials(Node root) {
    void walk(Node n) {
      final mesh = n.mesh;
      if (mesh != null) {
        for (final prim in mesh.primitives) {
          final mat = prim.material;
          PhysicallyBasedMaterial pbr;
          UnlitMaterial unlit;
          if (mat is PhysicallyBasedMaterial) {
            pbr = mat;
            unlit = UnlitMaterial(colorTexture: mat.baseColorTexture)
              ..baseColorFactor = mat.baseColorFactor.clone()
              ..baseColorTextureTransform = TextureTransform(
                offset: mat.baseColorTextureTransform.offset.clone(),
                scale: mat.baseColorTextureTransform.scale.clone(),
                rotation: mat.baseColorTextureTransform.rotation,
              )
              ..alphaMode = mat.alphaMode;
          } else if (mat is UnlitMaterial) {
            unlit = mat;
            pbr = PhysicallyBasedMaterial(baseColorTexture: mat.baseColorTexture)
              ..baseColorFactor = mat.baseColorFactor.clone()
              ..roughnessFactor = 0.92
              ..metallicFactor = 0.0
              ..alphaMode = mat.alphaMode;
          } else {
            continue;
          }

          final pair = _MaterialPair(primitive: prim, pbr: pbr, unlit: unlit);
          _allMaterialPairs.add(pair);
          if (n.name == 'mesh_numi_body' ||
              n.name == 'outfit_vest_explorer') {
            _outfitMaterialPairs.add(pair);
          }
          if (n.name == 'mesh_numi_face') {
            pbr.alphaMode = AlphaMode.blend;
            unlit.alphaMode = AlphaMode.blend;
            _faceMaterialPairs.add(pair);
          }
        }
      }
      for (final child in n.children) {
        walk(child);
      }
    }

    walk(root);
  }

  void _applyShadingMode(NumiShadingMode mode) {
    _applySceneLighting(_scene, mode);
    for (final pair in _allMaterialPairs) {
      pair.primitive.material = mode == NumiShadingMode.unlitPainterly
          ? pair.unlit
          : pair.pbr;
    }
  }

  void _applyWardrobeVisibilityAndSockets(NumiWardrobeState lemari) {
    _vestNode?.visible = lemari.siluet == SiluetPakaian.vestExplorer;
    _ponchoNode?.visible = lemari.siluet == SiluetPakaian.coatPoncho;

    _syncSocket(_headSocket, _hatNode, lemari.pakaiTopiBintang);
    _syncSocket(_backSocket, _packNode, lemari.pakaiRanselPeta);
    _syncSocket(_waistSocket, _lanternNode, lemari.pakaiLenteraPijar);
  }

  void _syncSocket(Node? socket, Node? prop, bool attached) {
    if (socket == null || prop == null) return;
    final alreadyChild = socket.children.any((c) => identical(c, prop));
    if (attached && !alreadyChild) {
      socket.add(prop);
    } else if (!attached && alreadyChild) {
      socket.remove(prop);
    }
  }

  Future<void> _applyOutfitTexture(TemaPakaian tema, int gen) async {
    try {
      var tex = _loadedOutfitTextures[tema];
      if (tex == null) {
        final path = _outfitTexturePaths[tema]!;
        tex = await Texture2D.fromAsset(path);
        if (!mounted || gen != _loadGeneration) return;
        _loadedOutfitTextures[tema] = tex;
      }
      for (final pair in _outfitMaterialPairs) {
        pair.pbr.baseColorTexture = tex;
        pair.unlit.baseColorTexture = tex;
      }
    } catch (e) {
      debugPrint('Outfit texture swap failed ($tema): $e');
    }
  }

  void _applyFaceCell((int, int) cell) {
    final offset = vm.Vector2(cell.$1 * 0.5, cell.$2 * 0.25);
    for (final pair in _faceMaterialPairs) {
      pair.pbr.baseColorTextureTransform = TextureTransform(offset: offset);
      pair.unlit.baseColorTextureTransform = TextureTransform(offset: offset);
    }
    _faceUvLabel = '(${cell.$1},${cell.$2})';
  }

  void _applyExpression(EkspresiMaskot ekspresi, {bool animate = true}) {
    final cell = _faceCells[ekspresi] ?? (0, 0);
    _applyFaceCell(cell);

    final clipName = 'anim_${ekspresi.name}';
    final target = _clips[clipName];
    if (target == null) return;

    _activeAnimName = clipName;
    if (!animate) {
      for (final entry in _clips.entries) {
        if (entry.key == 'anim_idle') {
          entry.value
            ..weight = 0.35
            ..play();
        } else if (entry.key == clipName) {
          entry.value
            ..weight = 0.65
            ..replay();
        } else {
          entry.value
            ..weight = 0.0
            ..stop();
        }
      }
      _activeActionClip = target;
      _fadingOutClip = null;
      _blendProgress = 1.0;
      return;
    }

    if (!identical(_activeActionClip, target)) {
      _fadingOutClip?.weight = 0.0;
      _fadingOutClip?.stop();
      _fadingOutClip = _activeActionClip;
      _activeActionClip = target;
      target
        ..loop = true
        ..weight = 0.0
        ..replay();
      _blendProgress = 0.0;
    } else {
      target.replay();
    }
  }

  void _onTick(Duration elapsed, double dt) {
    final clampedDt = dt.clamp(0.0, 0.1);

    // Smooth 0.28s weighted cross-fade between animation clips (zero pop!)
    if (_blendProgress < 1.0) {
      _blendProgress = (_blendProgress + clampedDt / 0.28).clamp(0.0, 1.0);
      final smooth = _blendProgress * _blendProgress * (3 - 2 * _blendProgress);
      _activeActionClip?.weight = 0.72 * smooth;
      _fadingOutClip?.weight = 0.72 * (1.0 - smooth);
      _idleClip?.weight = 0.28;
      if (_blendProgress >= 1.0) {
        _fadingOutClip?.stop();
        _fadingOutClip = null;
      }
    }

    // Subtle joyful hop/scale pulse on raycast tap
    if (_tapBounceTimer > 0.0 && _turntable != null) {
      _tapBounceTimer = (_tapBounceTimer - clampedDt).clamp(0.0, 1.0);
      final p = 1.0 - (_tapBounceTimer / 0.35).clamp(0.0, 1.0);
      final pulse = 1.0 + math.sin(p * math.pi) * 0.09;
      _turntable!.scale = vm.Vector3.all(pulse);
    } else if (_turntable != null) {
      _turntable!.scale = vm.Vector3.all(1.0);
    }

    // Periodic natural blink using UV-swap cell (0,3)
    if (widget.ekspresi != EkspresiMaskot.mengantuk &&
        widget.ekspresi != EkspresiMaskot.bangga) {
      if (_blinkRemaining > 0.0) {
        _blinkRemaining -= clampedDt;
        if (_blinkRemaining <= 0.0) {
          _applyFaceCell(_faceCells[widget.ekspresi] ?? (0, 0));
        }
      } else {
        _blinkCooldown -= clampedDt;
        if (_blinkCooldown <= 0.0) {
          _blinkCooldown = 2.8 + (elapsed.inMilliseconds % 1700) / 1000.0;
          _blinkRemaining = 0.14;
          _applyFaceCell(_blinkCell);
        }
      }
    }

    // Refresh memory telemetry once per second (cheap cache walk)
    _telemetryAccum += clampedDt;
    if (_telemetryAccum >= 1.0) {
      _telemetryAccum = 0.0;
      _emitTelemetry();
    }
  }

  void _handleTapUp(TapUpDetails details, Size viewSize) {
    if (_loading || _error != null || viewSize.isEmpty) return;
    final ray = _camera.screenPointToRay(details.localPosition, viewSize);
    final hit = _scene.raycast(ray);
    if (hit != null) {
      _tapBounceTimer = 0.35;
      _lastHitNode = hit.node.name.isEmpty ? '<unnamed>' : hit.node.name;
      widget.onTapNumi?.call(
        NumiTapEvent(hitNodeName: _lastHitNode!, distance: hit.distance),
      );
      _emitTelemetry();
    } else {
      _lastHitNode = '(miss: laut 2.5D)';
      widget.onTapEmpty?.call(details.localPosition);
      _emitTelemetry();
    }
  }

  void _emitTelemetry() {
    final cb = widget.onTelemetry;
    if (cb == null) return;
    final report = takeMemoryReport();
    final parts = report.categories
        .map((c) {
          final mb = c.bytes == null
              ? ''
              : ' ${(c.bytes! / (1024 * 1024)).toStringAsFixed(1)}MB';
          return '${c.name}:${c.count}$mb';
        })
        .join(' | ');
    final modeTag =
        widget.config.assetLoadMode == NumiAssetLoadMode.precompiledFsceneb
        ? '.fsceneb'
        : 'fromGlbAsset';
    final shadeTag =
        widget.config.shadingMode == NumiShadingMode.unlitPainterly
        ? 'Unlit'
        : 'PBR';
    cb(
      NumiStageTelemetry(
        backendLabel: 'flutter_scene ($shadeTag, $modeTag)',
        loadMs: _loadMs,
        ready: !_loading && _error == null,
        error: _error,
        lastHitNode: _lastHitNode,
        memorySummary: parts,
        activeAnimation: _activeAnimName,
        faceUvCell: _faceUvLabel,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant FlutterSceneNumiAdapter oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.yawRadians != widget.yawRadians && _turntable != null) {
      _turntable!.rotation = vm.Quaternion.axisAngle(
        vm.Vector3(0, 1, 0),
        math.pi + widget.yawRadians,
      );
    }

    if (oldWidget.config.assetLoadMode != widget.config.assetLoadMode) {
      _loadModel();
      return;
    }

    if (oldWidget.config.renderScale != widget.config.renderScale) {
      _scene.renderScale = widget.config.renderScale;
    }
    if (oldWidget.config.disableAntiAliasing !=
        widget.config.disableAntiAliasing) {
      _scene.antiAliasingMode = widget.config.disableAntiAliasing
          ? AntiAliasingMode.none
          : AntiAliasingMode.auto;
    }
    if (oldWidget.config.shadingMode != widget.config.shadingMode) {
      _applyShadingMode(widget.config.shadingMode);
      _emitTelemetry();
    }

    if (oldWidget.lemari != widget.lemari && _numiRoot != null) {
      _applyWardrobeVisibilityAndSockets(widget.lemari);
      if (oldWidget.lemari.tema != widget.lemari.tema) {
        _applyOutfitTexture(widget.lemari.tema, _loadGeneration);
      }
    }

    if (oldWidget.ekspresi != widget.ekspresi && _numiRoot != null) {
      _applyExpression(widget.ekspresi);
      _emitTelemetry();
    }
  }

  @override
  void dispose() {
    _loadGeneration++;
    _scene.removeAll();
    _scene.dispose();
    releaseTransientRenderTargets();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xEEFFF2F0),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFF6B6B), width: 2),
          ),
          child: Text(
            '3D error (seam siap fallback ke Tier-2):\n$_error',
            style: const TextStyle(fontSize: 12, color: Color(0xFF7A1D1D)),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (details) => _handleTapUp(details, size),
          child: Stack(
            fit: StackFit.expand,
            children: [
              SceneView(
                _scene,
                camera: _camera,
                onTick: _onTick,
                loadingBuilder: (context, progress) => Center(
                  child: CircularProgressIndicator(
                    value: progress > 0 ? progress : null,
                  ),
                ),
                errorBuilder: (context, error, retry) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('GPU/Shader error: $error'),
                      const SizedBox(height: 8),
                      FilledButton(onPressed: retry, child: const Text('Coba lagi')),
                    ],
                  ),
                ),
              ),
              if (_loading)
                const Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xCC174951),
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(
                        'Memuat Numi 3D...',
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
