import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'numi_mascot_contract.dart';

/// Second-order spring-damper physics engine (T3ssel8r / Live2D / Rive style)
/// for organic overshoot, follow-through, and elastic bounce on head, hair,
/// neckerchief, lantern, and body squash!
class _Spring1D {
  _Spring1D(
    this.value, {
    required this.frequency,
    required this.damping,
    this.response = 0.0,
  }) : _prevTarget = value;

  double value;
  double velocity = 0.0;
  double _prevTarget;
  final double frequency; // Hz (higher = snappier)
  final double damping; // < 1 = bouncy underdamped, 1 = critical
  final double response; // > 0 = anticipates target motion

  double step(double target, double dt) {
    final safeDt = dt.clamp(0.001, 0.04);
    final xd = (target - _prevTarget) / safeDt;
    _prevTarget = target;

    final w = 2.0 * math.pi * frequency;
    final k1 = damping / (math.pi * frequency);
    final k2 = 1.0 / (w * w);
    final k3 = response * damping / w;

    // Stability clamp for large frame steps
    final k2Stable = math.max(
      k2,
      math.max(safeDt * safeDt / 2.0 + safeDt * k1 / 2.0, safeDt * k1),
    );
    value += safeDt * velocity;
    velocity +=
        safeDt * (target + k3 * xd - value - k1 * velocity) / k2Stable;
    return value;
  }

  void impulse(double dv) {
    velocity += dv;
  }
}

/// Analytic 2-bone Inverse Kinematics (IK) solver in 2D rig space.
/// Given root [p0], target [target], limb segment lengths [len1], [len2], and
/// [bendDir] (+1 or -1 for natural elbow/knee bend), returns exact `(mid, end)`.
(Offset, Offset) _solve2BoneIK(
  Offset p0,
  Offset target,
  double len1,
  double len2,
  double bendDir,
) {
  final delta = target - p0;
  final rawDist = delta.distance;
  final minDist = (len1 - len2).abs() + 0.5;
  final maxDist = len1 + len2 - 0.25;
  final dist = rawDist.clamp(minDist, maxDist);

  final dir = rawDist > 1e-4 ? delta / rawDist : const Offset(0, 1);
  final end = p0 + dir * dist;

  final cosA = ((len1 * len1 + dist * dist - len2 * len2) / (2 * len1 * dist))
      .clamp(-1.0, 1.0);
  final sinA = math.sqrt(math.max(0.0, 1.0 - cosA * cosA));

  // Perpendicular to root->target vector
  final perp = Offset(-dir.dy * bendDir, dir.dx * bendDir);
  final mid = p0 + dir * (len1 * cosA) + perp * (len1 * sinA);
  return (mid, end);
}

/// Dynamic, true bell-chibi 2.5D interactive `Numi` rig matching the user's
/// bell-flared chibi body reference (`narrow shoulders -> wide plush bell sleeves`,
/// `slim pear waist -> long wide bell-flared legs & rounded plush boots`) with:
/// - **True 2-Bone Analytic IK** for arms & legs (hands lock cleanly to chin,
///   hips, cheek, or reach out seamlessly without broken joints!).
/// - **Continuous Tapered Bell-Curve Limb Deformation** (Bézier envelope mesh
///   from narrow shoulder/hip to wide plush cuff/foot — zero stiff rectangles!).
/// - **Second-Order Spring-Damper Physics** for head lag, tousled hair bounce,
///   fluttering neckerchief, swinging brass lantern, and elastic drag-and-release!
/// - **Real Gravity Jump Physics** (anticipation crouch -> airborne velocity
///   launch -> tucked bell legs -> soft landing squash & rebound!).
/// - **2.5D Faux-3D Multi-Plane Parallax & Cursor Eye-Tracking!**
class NumiInteractive25DRig extends StatefulWidget {
  const NumiInteractive25DRig({
    super.key,
    required this.ekspresi,
    required this.lemari,
    required this.config,
    this.jumpTriggerEpoch = 0,
    this.onTapNumi,
  });

  final EkspresiNumi ekspresi;
  final NumiWardrobeState lemari;
  final NumiStageConfig config;
  final int jumpTriggerEpoch;
  final ValueChanged<NumiTapEvent>? onTapNumi;

  /// Nilai `jumpY` terakhir yang benar-benar digambar oleh painter (untuk uji regresi).
  @visibleForTesting
  static double debugLastRenderedJumpY = 0.0;

  @override
  State<NumiInteractive25DRig> createState() => _NumiInteractive25DRigState();
}

class _NumiInteractive25DRigState extends State<NumiInteractive25DRig>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  bool _animasiBerjalan = false;

  double _time = 0.0;
  Duration? _lastElapsed;

  // Interactive look & elastic drag pull
  Offset _lookTarget = Offset.zero;
  final _Spring1D _lookX = _Spring1D(0, frequency: 3.2, damping: 0.72);
  final _Spring1D _lookY = _Spring1D(0, frequency: 3.2, damping: 0.72);
  double _dragPullTargetX = 0.0;
  double _dragPullTargetY = 0.0;
  final _Spring1D _dragX = _Spring1D(0, frequency: 4.0, damping: 0.42);
  final _Spring1D _dragY = _Spring1D(0, frequency: 4.2, damping: 0.46);

  // Secondary follow-through springs!
  final _Spring1D _hairLagX = _Spring1D(0, frequency: 3.4, damping: 0.44);
  final _Spring1D _hairLagY = _Spring1D(0, frequency: 3.6, damping: 0.40);
  final _Spring1D _lanternSwing = _Spring1D(0, frequency: 2.3, damping: 0.34);
  final _Spring1D _scarfFlutter = _Spring1D(0, frequency: 3.8, damping: 0.42);
  final _Spring1D _squashSpring = _Spring1D(
    1.0,
    frequency: 5.5,
    damping: 0.45,
    response: 0.35,
  );

  // Real gravity physics for tap-jump + laugh!
  static const double _gravity = 1620.0;
  static const double _maxPhysJumpY = 44.0;
  static const double _launchVelY = 375.0; // peak = 375^2 / (2*1620) ~= 43.4
  double _physJumpY = 0.0;
  double _physVelY = 0.0;
  double _crouchTimer = 0.0; // >0 = anticipation crouch before launch!
  double _laughTimer = 0.0; // >0 = happy ^ ^ open-mouth laugh overlay!
  double _prevTotalY = 0.0;
  double _prevTorsoX = 0.0;

  // Smoothly interpolated expressive target rig state
  _DynamicRigState _rig = _DynamicRigState.neutral();

  @override
  void initState() {
    super.initState();
    _ticker.addListener(_stepPhysics);
    _rig = _computeDynamicTargets(
      t: 0,
      ekspresi: widget.ekspresi,
      sedangBicara: widget.config.sedangBicara,
      physJumpY: 0,
      crouchAmt: 0,
      laughAmt: 0,
      dragX: 0,
      dragY: 0,
      lookX: 0,
      lookY: 0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selaraskanTicker();
  }

  void _selaraskanTicker() {
    final aktif =
        widget.config.animasiAktif && !MediaQuery.disableAnimationsOf(context);
    if (aktif == _animasiBerjalan) return;
    _animasiBerjalan = aktif;
    if (aktif) {
      _lastElapsed = null;
      _ticker.repeat();
    } else {
      _ticker.stop();
    }
  }

  @override
  void didUpdateWidget(covariant NumiInteractive25DRig oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.jumpTriggerEpoch != oldWidget.jumpTriggerEpoch) {
      _triggerPhysicsJumpLaugh();
    }
    if (oldWidget.ekspresi != widget.ekspresi) {
      _squashSpring.impulse(-2.2);
      _hairLagY.impulse(-42.0);
      _lanternSwing.impulse(1.8);
    }
    if (oldWidget.config.animasiAktif != widget.config.animasiAktif) {
      _selaraskanTicker();
    }
    if (!_animasiBerjalan &&
        (oldWidget.ekspresi != widget.ekspresi ||
            oldWidget.config.sedangBicara != widget.config.sedangBicara)) {
      _rig = _computeDynamicTargets(
        t: _time,
        ekspresi: widget.ekspresi,
        sedangBicara: widget.config.sedangBicara,
        physJumpY: 0,
        crouchAmt: 0,
        laughAmt: 0,
        dragX: 0,
        dragY: 0,
        lookX: 0,
        lookY: 0,
      );
    }
  }

  void _triggerPhysicsJumpLaugh() {
    if (_physJumpY < 2.0 && _crouchTimer <= 0.0) {
      _crouchTimer = 0.13; // crisp 130ms anticipation crouch!
      _squashSpring.impulse(-4.5);
    } else {
      // Batasi pantulan ulang di udara agar Numi tidak pernah terbang
      // melewati batas panggung / layar saat diketuk atau ganti kostum cepat.
      final sisaTinggi = math.max(0.0, _maxPhysJumpY - _physJumpY);
      if (sisaTinggi > 6.0) {
        final vMaks = math.sqrt(2.0 * _gravity * sisaTinggi);
        _physVelY = math.min(math.max(_physVelY, 260.0), vMaks);
      }
      _squashSpring.impulse(2.2);
    }
    _laughTimer = 1.05;
  }

  void _stepPhysics() {
    final elapsed = _ticker.lastElapsedDuration ?? Duration.zero;
    final prev = _lastElapsed ?? elapsed;
    _lastElapsed = elapsed;
    final rawDt = (elapsed - prev).inMicroseconds / 1e6;
    final dt = (rawDt <= 0 ? 1.0 / 60.0 : rawDt).clamp(0.001, 0.04);
    _time += dt;

    // 1. Step interactive look & elastic drag springs
    final lx = _lookX.step(_lookTarget.dx, dt);
    final ly = _lookY.step(_lookTarget.dy, dt);
    final dx = _dragX.step(_dragPullTargetX, dt);
    final dy = _dragY.step(_dragPullTargetY, dt);

    // 2. Step real gravity jump physics (anticipation -> launch -> air -> bouncy land!)
    var squashTarget = 1.0;
    if (_crouchTimer > 0.0) {
      _crouchTimer -= dt;
      squashTarget = 0.84;
      if (_crouchTimer <= 0.0) {
        _physVelY = _launchVelY; // launch upward (terbatasi dalam panggung)
        _squashSpring.impulse(4.8);
        _hairLagY.impulse(100.0);
        _lanternSwing.impulse(2.8);
      }
    } else if (_physJumpY > 0.0 || _physVelY > 0.0) {
      _physJumpY += _physVelY * dt;
      if (_physJumpY >= _maxPhysJumpY) {
        _physJumpY = _maxPhysJumpY;
        if (_physVelY > 0.0) _physVelY = 0.0;
      }
      _physVelY -= _gravity * dt;
      // Stretch upward while rising, ease near apex
      squashTarget = (1.0 + (_physVelY / 2400.0).clamp(-0.08, 0.14));
      if (_physJumpY <= 0.0) {
        _physJumpY = 0.0;
        final impact = _physVelY.abs();
        _physVelY = 0.0;
        // Soft bouncy landing squash impulse!
        _squashSpring.impulse(-(impact / 95.0).clamp(2.5, 6.2));
        _hairLagY.impulse(-impact * 0.25);
        _lanternSwing.impulse(-2.8);
      }
    }

    if (_laughTimer > 0.0) {
      _laughTimer = math.max(0.0, _laughTimer - dt);
    }

    // 3. Evaluate desired dynamic pose & IK targets for current emotion
    final desired = _computeDynamicTargets(
      t: _time,
      ekspresi: widget.ekspresi,
      sedangBicara: widget.config.sedangBicara,
      physJumpY: _physJumpY,
      crouchAmt: (_crouchTimer / 0.13).clamp(0.0, 1.0),
      laughAmt: (_laughTimer / 0.35).clamp(0.0, 1.0),
      dragX: dx,
      dragY: dy,
      lookX: lx,
      lookY: ly,
    );

    final blendAlpha = 1.0 - math.exp(-dt * 14.0);
    _rig = _DynamicRigState.lerp(_rig, desired, blendAlpha);

    // 4. Feed real body velocity/acceleration into secondary follow-through springs!
    final totalY = _rig.jumpY + dy * 14.0;
    final bodyVelY = (totalY - _prevTotalY) / dt;
    final torsoX = dx * 24.0 + _rig.torsoLean * 45.0;
    final bodyVelX = (torsoX - _prevTorsoX) / dt;
    _prevTotalY = totalY;
    _prevTorsoX = torsoX;

    final breathSq = squashTarget + math.sin(_time * 2.6) * 0.015;
    _squashSpring.step(breathSq, dt);
    _hairLagX.step((-bodyVelX * 0.045 - _rig.headTilt * 16.0).clamp(-18, 18), dt);
    _hairLagY.step((-bodyVelY * 0.032).clamp(-16, 16), dt);
    _lanternSwing.step(
      (-bodyVelX * 0.008 + _rig.torsoLean * 1.1 + math.sin(_time * 2.8) * 0.08)
          .clamp(-0.65, 0.65),
      dt,
    );
    _scarfFlutter.step(
      (math.sin(_time * 3.7) * 3.0 - bodyVelX * 0.03 + bodyVelY * 0.015)
          .clamp(-12, 12),
      dt,
    );
  }

  void _updateLook(Offset localPos, Size boxSize) {
    if (boxSize.width <= 0 || boxSize.height <= 0) return;
    _lookTarget = Offset(
      ((localPos.dx / boxSize.width) * 2.0 - 1.0).clamp(-1.0, 1.0),
      ((localPos.dy / boxSize.height) * 2.0 - 1.0).clamp(-1.0, 1.0),
    );
  }

  @override
  void dispose() {
    _ticker.removeListener(_stepPhysics);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.hasBoundedWidth ? constraints.maxWidth : 160.0;
        final h = constraints.hasBoundedHeight ? constraints.maxHeight : 160.0;
        final boxSize = Size(w, h);
        final canvasWidget = RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ticker,
            builder: (context, _) {
              final sqY = _squashSpring.value.clamp(0.76, 1.24);
              final sqX = 1.0 / math.sqrt(sqY);
              return CustomPaint(
                size: boxSize,
                painter: _DynamicBellChibiPainter(
                  rig: _rig,
                  time: _time,
                  look: Offset(_lookX.value, _lookY.value),
                  dragOffset: Offset(_dragX.value, _dragY.value),
                  squashX: sqX,
                  squashY: sqY,
                  hairLag: Offset(_hairLagX.value, _hairLagY.value),
                  lanternAngle: _lanternSwing.value,
                  scarfFlutter: _scarfFlutter.value,
                  lemari: widget.lemari,
                  ekspresi: widget.ekspresi,
                  intensitasPijar: widget.config.intensitasPijar,
                  sparkleBurst: math.max(
                    (_laughTimer / 0.8).clamp(0.0, 1.0),
                    (widget.ekspresi == EkspresiNumi.senang ||
                            widget.ekspresi == EkspresiNumi.semangat)
                        ? 0.65
                        : 0.0,
                  ),
                ),
              );
            },
          ),
        );
        if (!widget.config.interaktif) {
          return canvasWidget;
        }
        return MouseRegion(
          onHover: (e) => _updateLook(e.localPosition, boxSize),
          onExit: (_) => _lookTarget = Offset.zero,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onPanUpdate: (d) {
              _updateLook(d.localPosition, boxSize);
              _dragPullTargetX =
                  ((d.localPosition.dx / boxSize.width) * 2.0 - 1.0)
                      .clamp(-0.85, 0.85);
              _dragPullTargetY =
                  (((d.localPosition.dy / boxSize.height) * 2.0 - 1.0) * 0.55)
                      .clamp(-0.45, 0.45);
            },
            onPanEnd: (_) {
              _dragPullTargetX = 0.0;
              _dragPullTargetY = 0.0;
              _lookTarget = Offset.zero;
              _squashSpring.impulse(2.4);
            },
            onTapDown: (d) {
              _updateLook(d.localPosition, boxSize);
              _triggerPhysicsJumpLaugh();
              widget.onTapNumi?.call(
                const NumiTapEvent(source: 'numi_dynamic_bell_chibi'),
              );
            },
            child: canvasWidget,
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Dynamic IK + Facial Expression State
// ---------------------------------------------------------------------------

class _DynamicRigState {
  const _DynamicRigState({
    required this.jumpY,
    required this.hipDropY,
    required this.torsoLean,
    required this.headTilt,
    required this.headBobY,
    required this.handL,
    required this.handR,
    required this.elbowBendL,
    required this.elbowBendR,
    required this.footL,
    required this.footR,
    required this.lidL,
    required this.lidR,
    required this.lidSlant,
    required this.happyEyeArc,
    required this.starEyes,
    required this.browLY,
    required this.browRY,
    required this.browLTilt,
    required this.browRTilt,
    required this.mouthOpen,
    required this.mouthSmile,
    required this.mouthWidth,
    required this.mouthShiftX,
    required this.blushStrength,
    required this.gazeBiasX,
    required this.gazeBiasY,
  });

  final double jumpY;
  final double hipDropY;
  final double torsoLean;
  final double headTilt;
  final double headBobY;

  // IK end-effector targets in torso-local space (hands) and character space (feet)!
  final Offset handL;
  final Offset handR;
  final double elbowBendL;
  final double elbowBendR;
  final Offset footL;
  final Offset footR;

  final double lidL, lidR;
  final double lidSlant;
  final double happyEyeArc;
  final double starEyes;
  final double browLY, browRY;
  final double browLTilt, browRTilt;
  final double mouthOpen;
  final double mouthSmile;
  final double mouthWidth;
  final double mouthShiftX;
  final double blushStrength;
  final double gazeBiasX, gazeBiasY;

  factory _DynamicRigState.neutral() => const _DynamicRigState(
    jumpY: 0,
    hipDropY: 0,
    torsoLean: 0,
    headTilt: 0,
    headBobY: 0,
    handL: Offset(-50, 12),
    handR: Offset(50, 12),
    elbowBendL: -1.0,
    elbowBendR: 1.0,
    footL: Offset(-22, 0),
    footR: Offset(22, 0),
    lidL: 0,
    lidR: 0,
    lidSlant: 0,
    happyEyeArc: 0,
    starEyes: 0,
    browLY: 0,
    browRY: 0,
    browLTilt: 0,
    browRTilt: 0,
    mouthOpen: 0,
    mouthSmile: 0.60,
    mouthWidth: 0.92,
    mouthShiftX: 0,
    blushStrength: 0.72,
    gazeBiasX: 0,
    gazeBiasY: 0,
  );

  static _DynamicRigState lerp(
    _DynamicRigState a,
    _DynamicRigState b,
    double t,
  ) {
    double l(double x, double y) => x + (y - x) * t;
    Offset lo(Offset x, Offset y) => Offset(l(x.dx, y.dx), l(x.dy, y.dy));
    return _DynamicRigState(
      jumpY: l(a.jumpY, b.jumpY),
      hipDropY: l(a.hipDropY, b.hipDropY),
      torsoLean: l(a.torsoLean, b.torsoLean),
      headTilt: l(a.headTilt, b.headTilt),
      headBobY: l(a.headBobY, b.headBobY),
      handL: lo(a.handL, b.handL),
      handR: lo(a.handR, b.handR),
      elbowBendL: b.elbowBendL,
      elbowBendR: b.elbowBendR,
      footL: lo(a.footL, b.footL),
      footR: lo(a.footR, b.footR),
      lidL: l(a.lidL, b.lidL),
      lidR: l(a.lidR, b.lidR),
      lidSlant: l(a.lidSlant, b.lidSlant),
      happyEyeArc: l(a.happyEyeArc, b.happyEyeArc),
      starEyes: l(a.starEyes, b.starEyes),
      browLY: l(a.browLY, b.browLY),
      browRY: l(a.browRY, b.browRY),
      browLTilt: l(a.browLTilt, b.browLTilt),
      browRTilt: l(a.browRTilt, b.browRTilt),
      mouthOpen: l(a.mouthOpen, b.mouthOpen),
      mouthSmile: l(a.mouthSmile, b.mouthSmile),
      mouthWidth: l(a.mouthWidth, b.mouthWidth),
      mouthShiftX: l(a.mouthShiftX, b.mouthShiftX),
      blushStrength: l(a.blushStrength, b.blushStrength),
      gazeBiasX: l(a.gazeBiasX, b.gazeBiasX),
      gazeBiasY: l(a.gazeBiasY, b.gazeBiasY),
    );
  }
}

_DynamicRigState _computeDynamicTargets({
  required double t,
  required EkspresiNumi ekspresi,
  required bool sedangBicara,
  required double physJumpY,
  required double crouchAmt,
  required double laughAmt,
  required double dragX,
  required double dragY,
  required double lookX,
  required double lookY,
}) {
  final breath = math.sin(t * 2.5);
  final sway = math.sin(t * 1.3);

  // Automatic blink every 3.4s
  final blinkCycle = t % 3.4;
  final autoBlink = blinkCycle > 3.18
      ? math.sin(((blinkCycle - 3.18) / 0.22).clamp(0.0, 1.0) * math.pi)
      : 0.0;

  var jumpY = physJumpY;
  var hipDropY = crouchAmt * 14.0 + breath * 1.8;
  var torsoLean = sway * 0.025 + dragX * 0.16 + lookX * 0.035;
  var headTilt = sway * 0.04 + dragX * 0.12;
  var headBobY = breath * 1.8 + dragY * 4.0;

  // Bell-Chibi natural rest IK targets (matches reference image wide bell-A-pose!)
  // Torso origin is at hips (0,0), shoulders at (+-17, -54), chin at (0, -76)!
  var handL = Offset(-52 - breath * 2.0, 12 + sway * 3.0);
  var handR = Offset(52 + breath * 2.0, 12 - sway * 3.0);
  var elbowBendL = -1.0;
  var elbowBendR = 1.0;

  // Feet targets relative to ground center (0, 0)
  // Snug standing stance matching the user's bell-chibi sketch!
  var footL = const Offset(-17.5, 0);
  var footR = const Offset(17.5, 0);

  var lidL = autoBlink;
  var lidR = autoBlink;
  var lidSlant = 0.0;
  var happyEyeArc = 0.0;
  var starEyes = 0.0;
  var browLY = 0.0;
  var browRY = 0.0;
  var browLTilt = 0.0;
  var browRTilt = 0.0;
  var mouthOpen = 0.0;
  var mouthSmile = 0.62;
  var mouthWidth = 0.92;
  var mouthShiftX = 0.0;
  var blush = 0.72;
  var gazeX = 0.0;
  var gazeY = 0.0;

  switch (ekspresi) {
    case EkspresiNumi.idle:
      break;

    case EkspresiNumi.senang:
      // Joyful continuous bouncing jump + high V-cheer bell-arms + open laugh!
      final cyc = (t * 1.15) % 1.0;
      double airArc = 0.0;
      if (cyc < 0.14) {
        final u = math.sin((cyc / 0.14) * math.pi);
        hipDropY += 13.0 * u;
        handL = const Offset(-50, 14);
        handR = const Offset(50, 14);
      } else if (cyc < 0.82) {
        airArc = math.sin(((cyc - 0.14) / 0.68) * math.pi);
        jumpY = math.max(jumpY, 46.0 * airArc);
        handL = Offset(-48 - 10 * airArc, -104 * airArc + 8 * (1 - airArc));
        handR = Offset(48 + 10 * airArc, -104 * airArc + 8 * (1 - airArc));
        footL = Offset(-24 - 8 * airArc, -18 * airArc);
        footR = Offset(24 + 8 * airArc, -18 * airArc);
      } else {
        final u = math.sin(((cyc - 0.82) / 0.18) * math.pi);
        hipDropY += 9.0 * u;
        handL = const Offset(-54, -22);
        handR = const Offset(54, -22);
      }
      torsoLean += math.sin(t * 4.5) * 0.05;
      headTilt += math.sin(t * 4.5) * 0.08;
      happyEyeArc = 0.96;
      browLY = 5.0;
      browRY = 5.0;
      browLTilt = -0.12;
      browRTilt = 0.12;
      mouthOpen = 0.76 + 0.24 * math.sin(t * 14.0).abs();
      mouthSmile = 1.0;
      mouthWidth = 1.22;
      blush = 1.0;

    case EkspresiNumi.berpikir:
      // 2-Bone IK places right bell hand cleanly right beneath Numi's chin!
      torsoLean += -0.05;
      headTilt += -0.14 + sway * 0.03;
      handL = const Offset(-44, 18);
      handR = const Offset(15, -59); // EXACT chin IK target!
      elbowBendR = 1.0;
      lidL = math.max(autoBlink, 0.32);
      lidR = autoBlink;
      browLY = -2.2;
      browRY = 5.2;
      browLTilt = 0.16;
      browRTilt = -0.20;
      mouthOpen = 0.04;
      mouthSmile = -0.05;
      mouthWidth = 0.56;
      mouthShiftX = 6.0;
      gazeX = 0.35;
      gazeY = -0.45;
      blush = 0.50;

    case EkspresiNumi.semangat:
      // Dynamic alternating bell-sleeve fist-pumps + star sparkle eyes!
      final beat = math.sin(t * 6.0);
      final hop = beat.abs();
      jumpY = math.max(jumpY, 18.0 * hop);
      torsoLean += beat * 0.07;
      headTilt += -beat * 0.06;
      final lUp = math.max(0.0, beat);
      final rUp = math.max(0.0, -beat);
      handL = Offset(-52 - 6 * lUp, 12 - 102 * lUp);
      handR = Offset(52 + 6 * rUp, 12 - 102 * rUp);
      footL = Offset(-24, -10 * lUp);
      footR = Offset(24, -10 * rUp);
      starEyes = 1.0;
      browLY = 4.8;
      browRY = 4.8;
      browLTilt = -0.16;
      browRTilt = 0.16;
      mouthOpen = 0.72 + 0.18 * hop;
      mouthSmile = 0.96;
      mouthWidth = 1.16;
      blush = 0.92;

    case EkspresiNumi.sedih:
      // Soft slumped posture + worried puppy eyes + downturned sad mouth!
      hipDropY += 7.0;
      headBobY += 5.0;
      headTilt += 0.06 * sway;
      handL = const Offset(-38, 22);
      handR = const Offset(38, 22);
      footL = const Offset(-17, 0);
      footR = const Offset(17, 0);
      lidL = 0.42;
      lidR = 0.42;
      lidSlant = -0.32;
      browLY = 2.5;
      browRY = 2.5;
      browLTilt = -0.32;
      browRTilt = 0.32;
      mouthOpen = 0.0;
      mouthSmile = -0.88;
      mouthWidth = 0.74;
      gazeY = 0.45;
      blush = 0.40;

    case EkspresiNumi.mengantuk:
      // Heavy drowsy sideways nod + sleepy yawn 'O' + IK hand rubbing cheek!
      final yawn = 0.5 + 0.5 * math.sin(t * 1.8);
      final nod = math.sin(t * 1.5);
      hipDropY += 5.0;
      torsoLean += 0.06 + 0.04 * nod;
      headTilt += 0.20 + 0.08 * nod;
      headBobY += 4.5 + 3.0 * nod;
      handL = Offset(-20 + math.sin(t * 3.0) * 3.0, -61 + nod * 3.0);
      handR = const Offset(42, 20);
      lidL = 0.62 + 0.14 * yawn;
      lidR = 0.62 + 0.14 * yawn;
      browLY = -2.8;
      browRY = -2.8;
      browLTilt = -0.10;
      browRTilt = 0.10;
      mouthOpen = 0.22 + 0.58 * yawn;
      mouthSmile = 0.0;
      mouthWidth = 0.46;
      gazeY = 0.25;
      blush = 0.58;

    case EkspresiNumi.bangga:
      // 2-Bone IK locks BOTH bell hands right onto the waist (`berkacak pinggang`)!
      hipDropY -= 2.0;
      headBobY -= 2.5;
      headTilt += -0.05 + sway * 0.03;
      handL = const Offset(-26, -6);
      handR = const Offset(26, -6);
      elbowBendL = 1.0; // flares left elbow cleanly outward!
      elbowBendR = -1.0; // flares right elbow cleanly outward!
      footL = const Offset(-24, 0);
      footR = const Offset(24, 0);
      lidL = math.max(autoBlink, 0.20);
      lidR = math.max(autoBlink, 0.20);
      lidSlant = -0.12;
      browLY = 2.5;
      browRY = 4.5;
      browLTilt = 0.12;
      browRTilt = -0.16;
      mouthOpen = 0.0;
      mouthSmile = 0.85;
      mouthWidth = 0.90;
      mouthShiftX = 5.0;
      blush = 0.78;
  }

  // Real Gravity Tap-Jump + Laugh Override (blends seamlessly on top of ANY emotion!)
  if (physJumpY > 1.0 || laughAmt > 0.02) {
    final air = (physJumpY / 68.0).clamp(0.0, 1.0);
    if (air > 0.05) {
      handL = Offset.lerp(handL, const Offset(-62, -96), air)!;
      handR = Offset.lerp(handR, const Offset(62, -96), air)!;
      elbowBendL = -1.0;
      elbowBendR = 1.0;
      footL = Offset.lerp(footL, const Offset(-34, -22), air)!;
      footR = Offset.lerp(footR, const Offset(34, -22), air)!;
    }
    if (laughAmt > 0.05) {
      happyEyeArc = math.max(happyEyeArc, laughAmt);
      mouthOpen = math.max(
        mouthOpen,
        (0.75 + 0.25 * math.sin(t * 16.0).abs()) * laughAmt,
      );
      mouthSmile = ui.lerpDouble(mouthSmile, 1.0, laughAmt)!;
      mouthWidth = ui.lerpDouble(mouthWidth, 1.24, laughAmt)!;
      browLY = math.max(browLY, 5.5 * laughAmt);
      browRY = math.max(browRY, 5.5 * laughAmt);
      blush = math.max(blush, laughAmt);
    }
  }

  // Talking lip-sync overlay
  if (sedangBicara) {
    final talkA = 0.5 + 0.5 * math.sin(t * 14.0);
    final talkB = 0.5 + 0.5 * math.sin(t * 21.5 + 1.1);
    final openAmt = (0.18 + 0.62 * talkA * talkB).clamp(0.0, 0.85);
    mouthOpen = math.max(mouthOpen, openAmt);
    mouthWidth = ui.lerpDouble(0.68, 1.06, talkA)!;
    headTilt += math.sin(t * 7.0) * 0.025;
  }

  return _DynamicRigState(
    jumpY: jumpY,
    hipDropY: hipDropY,
    torsoLean: torsoLean,
    headTilt: headTilt,
    headBobY: headBobY,
    handL: handL,
    handR: handR,
    elbowBendL: elbowBendL,
    elbowBendR: elbowBendR,
    footL: footL,
    footR: footR,
    lidL: lidL.clamp(0.0, 1.0),
    lidR: lidR.clamp(0.0, 1.0),
    lidSlant: lidSlant,
    happyEyeArc: happyEyeArc.clamp(0.0, 1.0),
    starEyes: starEyes.clamp(0.0, 1.0),
    browLY: browLY,
    browRY: browRY,
    browLTilt: browLTilt,
    browRTilt: browRTilt,
    mouthOpen: mouthOpen.clamp(0.0, 1.0),
    mouthSmile: mouthSmile.clamp(-1.0, 1.0),
    mouthWidth: mouthWidth,
    mouthShiftX: mouthShiftX,
    blushStrength: blush.clamp(0.0, 1.0),
    gazeBiasX: gazeX,
    gazeBiasY: gazeY,
  );
}

// ---------------------------------------------------------------------------
// Bell-Chibi Storybook Painter (Continuous Tapered Bézier Bell Limbs!)
// ---------------------------------------------------------------------------

class _OutfitPalette {
  const _OutfitPalette({
    required this.vestLight,
    required this.vestMid,
    required this.vestDark,
    required this.pantsLight,
    required this.pantsMid,
    required this.pantsDark,
    required this.hasGoldStars,
  });

  final Color vestLight;
  final Color vestMid;
  final Color vestDark;
  final Color pantsLight;
  final Color pantsMid;
  final Color pantsDark;
  final bool hasGoldStars;
}

class _DynamicBellChibiPainter extends CustomPainter {
  const _DynamicBellChibiPainter({
    required this.rig,
    required this.time,
    required this.look,
    required this.dragOffset,
    required this.squashX,
    required this.squashY,
    required this.hairLag,
    required this.lanternAngle,
    required this.scarfFlutter,
    required this.lemari,
    required this.ekspresi,
    required this.intensitasPijar,
    required this.sparkleBurst,
  });

  final _DynamicRigState rig;
  final double time;
  final Offset look;
  final Offset dragOffset;
  final double squashX;
  final double squashY;
  final Offset hairLag;
  final double lanternAngle;
  final double scarfFlutter;
  final NumiWardrobeState lemari;
  final EkspresiNumi ekspresi;
  final double intensitasPijar;
  final double sparkleBurst;

  static const _skinHi = Color(0xFFFAD3AF);
  static const _skinMid = Color(0xFFECB589);
  static const _skinShadow = Color(0xFFD29164);
  static const _ink = Color(0xFF47281B);

  static const _hairHi = Color(0xFF624234);
  static const _hairMid = Color(0xFF452C22);
  static const _hairDark = Color(0xFF2D1B14);

  _OutfitPalette get _palette => switch (lemari.tema) {
    TemaPakaian.telukPagi => const _OutfitPalette(
      vestLight: Color(0xFF8AB1A7),
      vestMid: Color(0xFF6B948B),
      vestDark: Color(0xFF4B7069),
      pantsLight: Color(0xFFB3AA82),
      pantsMid: Color(0xFF988F67),
      pantsDark: Color(0xFF756D4A),
      hasGoldStars: false,
    ),
    TemaPakaian.pulauPelangi => const _OutfitPalette(
      vestLight: Color(0xFFDE7A65),
      vestMid: Color(0xFFC25C49),
      vestDark: Color(0xFF943F32),
      pantsLight: Color(0xFF4496A6),
      pantsMid: Color(0xFF2F7C8C),
      pantsDark: Color(0xFF1F5D6B),
      hasGoldStars: false,
    ),
    TemaPakaian.lautanBintang => const _OutfitPalette(
      vestLight: Color(0xFF4F66A8),
      vestMid: Color(0xFF344985),
      vestDark: Color(0xFF20305E),
      pantsLight: Color(0xFF384A7A),
      pantsMid: Color(0xFF27355C),
      pantsDark: Color(0xFF1A2442),
      hasGoldStars: true,
    ),
  };

  Paint _inkPaint([double width = 2.0]) => Paint()
    ..color = _ink.withValues(alpha: 0.78)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  /// Builds a smooth, continuous tapered bell-envelope Path along the 3-point
  /// IK chain [p0] -> [p1] -> [p2] with half-widths [r0] -> [r1] -> [r2].
  /// Uses a tangent-continuous cubic plush pillow cap at the flared tip (zero
  /// sharp corners!) so limbs match the user's exact soft bell-chibi sketch!
  Path _buildTaperedBellPath(
    Offset p0,
    Offset p1,
    Offset p2,
    double r0,
    double r1,
    double r2, {
    double capDepth = 0.62,
  }) {
    const steps = 14;
    final leftPts = <Offset>[];
    final rightPts = <Offset>[];

    Offset qPoint(double t) {
      final u = 1.0 - t;
      return p0 * (u * u) + p1 * (2 * u * t) + p2 * (t * t);
    }

    Offset qTang(double t) {
      final d = (p1 - p0) * (2 * (1.0 - t)) + (p2 - p1) * (2 * t);
      final len = d.distance;
      return len > 1e-4 ? d / len : const Offset(0, 1);
    }

    // Stop side sweep slightly before tip so the cubic plush cap flows
    // tangent-continuously out of the flared bell walls without corners!
    for (var i = 0; i <= steps; i++) {
      final t = (i / steps) * 0.90;
      final pt = qPoint(t);
      final tan = qTang(t);
      final nrm = Offset(-tan.dy, tan.dx);
      final u = 1.0 - t;
      final r = r0 * u * u + r1 * 2 * u * t + r2 * t * t;
      leftPts.add(pt + nrm * r);
      rightPts.add(pt - nrm * r);
    }

    final path = Path()..moveTo(leftPts.first.dx, leftPts.first.dy);
    for (var i = 1; i < leftPts.length; i++) {
      path.lineTo(leftPts[i].dx, leftPts[i].dy);
    }

    // Tangent-continuous soft plush rounded bell cap!
    final endTan = qTang(1.0);
    final endNrm = Offset(-endTan.dy, endTan.dx);
    final c1 = p2 + endNrm * (r2 * 1.02) + endTan * (r2 * capDepth);
    final c2 = p2 - endNrm * (r2 * 1.02) + endTan * (r2 * capDepth);
    path.cubicTo(
      c1.dx,
      c1.dy,
      c2.dx,
      c2.dy,
      rightPts.last.dx,
      rightPts.last.dy,
    );

    for (var i = rightPts.length - 2; i >= 0; i--) {
      path.lineTo(rightPts[i].dx, rightPts[i].dy);
    }

    // Rounded root cap inside shoulder/hip joint
    final startTan = qTang(0.0);
    final startCtrl = p0 - startTan * (r0 * 0.65);
    path.quadraticBezierTo(
      startCtrl.dx,
      startCtrl.dy,
      leftPts.first.dx,
      leftPts.first.dy,
    );
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 3.1-head stylized bell-chibi framing matched to Gacha comparison scale!
    final unit = math.min(size.width / 245.0, size.height / 375.0).clamp(
      0.10,
      2.20,
    );
    final groundCenter = Offset(size.width * 0.5, size.height * 0.93);

    canvas.save();
    canvas.translate(groundCenter.dx, groundCenter.dy);
    canvas.scale(unit, unit);

    // 1. Dynamic ground contact shadow (shrinks & softens on jump, radial gradient tanpa blur shader!)
    final jumpRatio = (rig.jumpY / 64.0).clamp(0.0, 1.0);
    final shW = 54.0 * (1.0 - 0.36 * jumpRatio) * squashX;
    final shH = 12.0 * (1.0 - 0.30 * jumpRatio);
    final shAlpha = 0.24 * (1.0 - 0.48 * jumpRatio);
    canvas.save();
    canvas.translate(dragOffset.dx * 10, 4);
    canvas.scale(shW * 1.12, shH * 1.28);
    canvas.drawCircle(
      Offset.zero,
      1.0,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          1.0,
          [
            Color.fromRGBO(56, 38, 24, shAlpha),
            Color.fromRGBO(56, 38, 24, shAlpha * 0.45),
            const Color(0x00382618),
          ],
          const [0.0, 0.58, 1.0],
        ),
    );
    canvas.restore();

    // 2. Apply jump height + elastic drag + volume-preserving squash-and-stretch!
    final safeJumpY = rig.jumpY.clamp(0.0, 48.0);
    NumiInteractive25DRig.debugLastRenderedJumpY = safeJumpY;
    final safeDragY = (dragOffset.dy * 10.0).clamp(-10.0, 12.0);
    canvas.save();
    canvas.translate(dragOffset.dx * 14.0, -safeJumpY + safeDragY);
    canvas.scale(squashX, squashY);

    // Bell-Chibi Proportions (exact match to user's reference sketch!):
    // - Long flared bell legs: hips at y = -114 -> feet at y = -6 (length ~108!)
    // - Slim compact pear torso: y = -114 -> shoulders at y = -170 (height ~56)
    // - Delicate visible narrow neck: y = -170 -> head base y = -187
    // - Round cute chibi head: y = -187 -> top y = -283 (height ~96)
    final hipOrigin = Offset(0, -112 + rig.hipDropY);

    // 3. Back Backpack (`acc_ransel_peta`)
    if (lemari.pakaiRanselPeta) {
      canvas.save();
      canvas.translate(hipOrigin.dx, hipOrigin.dy);
      canvas.rotate(rig.torsoLean);
      _drawBackpack(canvas);
      canvas.restore();
    }

    // 4. Long Bell-Flared Chibi Legs solved dynamically with 2-Bone IK!
    // Snug hip-to-foot bell column (zero bow-legged gap when standing, natural
    // outward knee flex when crouching or leaping!)
    _drawDynamicBellLeg(
      canvas,
      hipOrigin + const Offset(-14.0, 0),
      rig.footL + const Offset(0, -10),
      isLeft: true,
    );
    _drawDynamicBellLeg(
      canvas,
      hipOrigin + const Offset(14.0, 0),
      rig.footR + const Offset(0, -10),
      isLeft: false,
    );

    // 5. Torso & Bell-Flared Arms Hierarchy
    canvas.save();
    canvas.translate(hipOrigin.dx, hipOrigin.dy);
    canvas.rotate(rig.torsoLean);

    // Slim delicate shoulders (width ~32 total — exact match to reference!)
    const shPosL = Offset(-16, -54);
    const shPosR = Offset(16, -54);

    // Draw arms behind torso if relaxed, or in front if reaching chin/hips/overhead!
    final lArmFront = rig.handL.dy < -20 || rig.handL.dx > -34;
    final rArmFront = rig.handR.dy < -20 || rig.handR.dx < 34;

    if (!lArmFront) {
      _drawDynamicBellArm(
        canvas,
        shPosL,
        rig.handL,
        rig.elbowBendL,
        isLeft: true,
      );
    }
    if (!rArmFront) {
      _drawDynamicBellArm(
        canvas,
        shPosR,
        rig.handR,
        rig.elbowBendR,
        isLeft: false,
      );
    }

    // Slim-top pear-flared explorer vest + neckerchief + crossbody strap!
    _drawBellChibiTorso(canvas);

    // Swinging Waist Lantern (`acc_lentera_pijar`) driven by pendulum spring!
    if (lemari.pakaiLenteraPijar) {
      _drawWaistLantern(canvas);
    }

    // 6. Short Cute Neck + 2.5D Faux-3D Round Chibi Head + Canonical Feathered Hair!
    canvas.save();
    canvas.translate(0, -61 + rig.headBobY);
    canvas.rotate(rig.headTilt + look.dx * 0.055 + hairLag.dx * 0.003);
    _drawChibiHeadAndHair(canvas);
    canvas.restore();

    if (lArmFront) {
      _drawDynamicBellArm(
        canvas,
        shPosL,
        rig.handL,
        rig.elbowBendL,
        isLeft: true,
      );
    }
    if (rArmFront) {
      _drawDynamicBellArm(
        canvas,
        shPosR,
        rig.handR,
        rig.elbowBendR,
        isLeft: false,
      );
    }

    canvas.restore(); // end torso hierarchy
    canvas.restore(); // end jump/squash

    // 7. Living Orbiting `Pijar` Firefly + Celebration Sparkles!
    _drawLivingPijar(canvas);

    canvas.restore();
  }

  /// Long bell-flared chibi leg using 2-Bone IK + continuous plush bell mesh!
  /// Matches the user's exact reference silhouette: slim at hip -> smooth gentle
  /// bell flare -> plush pillowy rounded boot bottom with twin toe creases!
  void _drawDynamicBellLeg(
    Canvas canvas,
    Offset hip,
    Offset footTarget, {
    required bool isLeft,
  }) {
    // Outward natural chibi knee bend (straight sleek bell column when standing,
    // soft natural knee bend whenever crouching or jumping!)
    final (knee, ankle) = _solve2BoneIK(
      hip,
      footTarget,
      51.0,
      51.0,
      isLeft ? 1.0 : -1.0,
    );

    final legPath = _buildTaperedBellPath(
      hip,
      knee,
      ankle,
      15.2,
      18.2,
      21.4,
      capDepth: 0.48,
    );
    canvas.drawPath(
      legPath,
      Paint()
        ..shader = ui.Gradient.linear(
          hip + const Offset(-18, 0),
          ankle + const Offset(22, 10),
          [_palette.pantsLight, _palette.pantsMid, _palette.pantsDark],
          const [0.0, 0.52, 1.0],
        ),
    );

    final endTan = ankle - knee;
    final footAngle = math.atan2(endTan.dy, endTan.dx) - math.pi * 0.5;

    // Clip cozy rounded explorer boot bottom seamlessly inside the plush bell hem,
    // aligned to the actual rotated ankle direction!
    canvas.save();
    canvas.clipPath(legPath);
    canvas.save();
    canvas.translate(ankle.dx, ankle.dy);
    canvas.rotate(footAngle);

    canvas.drawRect(
      const Rect.fromLTRB(-34, -14, 34, 28),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, -14),
          const Offset(0, 14),
          const [Color(0xFF8C5B3D), Color(0xFF5D3721)],
        ),
    );
    // Cute rolled trouser cuff seam right above boot
    canvas.drawLine(
      const Offset(-28, -14),
      const Offset(28, -14),
      Paint()
        ..color = _ink.withValues(alpha: 0.58)
        ..strokeWidth = 2.0,
    );
    // Warm dark boot sole hugging the bottom curve
    canvas.drawRect(
      const Rect.fromLTRB(-30, 3.5, 30, 22),
      Paint()..color = const Color(0xFF3E2213),
    );
    // Signature cute plush toe crease ticks tucked cleanly INSIDE the rounded foot!
    final creasePaint = _inkPaint(1.7);
    canvas.drawLine(
      const Offset(-8.5, 7.2),
      const Offset(-10.0, 0.5),
      creasePaint,
    );
    canvas.drawLine(
      const Offset(8.5, 7.2),
      const Offset(10.0, 0.5),
      creasePaint,
    );
    canvas.restore();
    canvas.restore();

    // Crisp outer contour around the entire plush bell leg!
    canvas.drawPath(legPath, _inkPaint(2.0));
  }

  /// Dramatic bell-flared chibi arm using 2-Bone IK + continuous plush bell sleeve!
  /// Starts slim at shoulder (r0=6.5) and flares smoothly into a wide pillowy bell
  /// paw (r2=17.2) with cute warm chibi hand peeking softly inside the cuff oval!
  void _drawDynamicBellArm(
    Canvas canvas,
    Offset shoulder,
    Offset handTarget,
    double elbowBend, {
    required bool isLeft,
  }) {
    final (elbow, wrist) = _solve2BoneIK(
      shoulder,
      handTarget,
      36.0,
      36.0,
      elbowBend,
    );

    // Continuous plush bell-flared cream explorer sleeve!
    final sleevePath = _buildTaperedBellPath(
      shoulder,
      elbow,
      wrist,
      6.4,
      11.2,
      17.2,
      capDepth: 0.72,
    );
    canvas.drawPath(
      sleevePath,
      Paint()
        ..shader = ui.Gradient.linear(
          shoulder + const Offset(-10, -10),
          wrist + const Offset(16, 14),
          const [Color(0xFFFFF6E6), Color(0xFFF2E2C7), Color(0xFFDFC7A2)],
          const [0.0, 0.58, 1.0],
        ),
    );

    final tang = (wrist - elbow);
    final ang = math.atan2(tang.dy, tang.dx);

    canvas.save();
    canvas.clipPath(sleevePath);
    canvas.save();
    canvas.translate(wrist.dx, wrist.dy);
    canvas.rotate(ang);
    // Decorative theme cuff trim band near bell sleeve opening
    canvas.drawRect(
      const Rect.fromLTRB(-13, -24, -6, 24),
      Paint()..color = _palette.vestMid.withValues(alpha: 0.74),
    );
    // Soft plush warm hand peeking inside the rounded bell cuff oval!
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(3.5, 0), width: 17.5, height: 24.5),
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(2, -3),
          15,
          const [_skinHi, _skinMid, _skinShadow],
          const [0.0, 0.62, 1.0],
        ),
    );
    // Soft inner cuff rim arc (3D hollow bell sleeve detail from reference!)
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(-2.5, 0), width: 11, height: 26),
      math.pi * 0.58,
      math.pi * 0.84,
      false,
      Paint()
        ..color = _ink.withValues(alpha: 0.36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
    canvas.restore();

    // Crisp outer storybook contour around the plush bell sleeve!
    canvas.drawPath(sleevePath, _inkPaint(2.0));
  }

  /// Slim-shoulder pear-shaped chibi torso (matches exact user sketch curve!)
  void _drawBellChibiTorso(Canvas canvas) {
    final shiftX = look.dx * 2.8;

    // Slim cream shirt base
    final shirtPath = Path()
      ..moveTo(-16, -57)
      ..quadraticBezierTo(0, -62, 16, -57)
      ..quadraticBezierTo(24, -28, 28, 4)
      ..quadraticBezierTo(0, 12, -28, 4)
      ..quadraticBezierTo(-24, -28, -16, -57)
      ..close();
    canvas.drawPath(
      shirtPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-20, -56),
          const Offset(20, 6),
          const [Color(0xFFFFF6E4), Color(0xFFE7D4B6)],
        ),
    );

    // Slim-shoulder -> gently flared pear explorer vest
    final vestPath = Path()
      ..moveTo(-15, -56)
      ..lineTo(-7 + shiftX * 0.4, -56)
      ..lineTo(shiftX * 0.5, -39)
      ..lineTo(7 + shiftX * 0.4, -56)
      ..lineTo(15, -56)
      ..quadraticBezierTo(26, -26, 30, 6)
      ..quadraticBezierTo(0, 14, -30, 6)
      ..quadraticBezierTo(-26, -26, -15, -56)
      ..close();
    canvas.drawPath(
      vestPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-28, -54),
          const Offset(28, 10),
          [_palette.vestLight, _palette.vestMid, _palette.vestDark],
          const [0.0, 0.52, 1.0],
        ),
    );

    if (_palette.hasGoldStars) {
      _drawStar(canvas, Offset(-13 + shiftX, -28), 4.2, const Color(0xFFFFD97A));
      _drawStar(canvas, Offset(14 + shiftX, -18), 3.4, const Color(0xFFFFD97A));
    }

    // Lencana `Aksesoris Pulau` aktif di dada kiri rompi (Lemari Petualang).
    if (lemari.aksesorisPulauId != null) {
      final pinPos = Offset(-13.5 + shiftX, -32.0);
      final pinWarna = _warnaPinPulau(lemari.aksesorisPulauId!);
      canvas.drawCircle(pinPos, 6.2, Paint()..color = const Color(0xFFFFE082));
      canvas.drawCircle(pinPos, 4.4, Paint()..color = pinWarna);
      canvas.drawCircle(pinPos, 6.2, _inkPaint(1.2));
      _drawStar(canvas, pinPos, 2.6, const Color(0xFFFFFDF5));
    }

    // Center placket seam + 2 brass buttons
    canvas.drawLine(
      Offset(shiftX, -39),
      Offset(shiftX, 11),
      Paint()
        ..color = _palette.vestDark.withValues(alpha: 0.48)
        ..strokeWidth = 1.4,
    );
    for (final by in [-31.0, -21.0]) {
      canvas.drawCircle(
        Offset(shiftX + 4.2, by),
        2.8,
        Paint()..color = const Color(0xFFF3BA58),
      );
      canvas.drawCircle(
        Offset(shiftX + 4.2, by),
        2.8,
        _inkPaint(1.0),
      );
    }

    // Diagonal leather strap for waist lantern
    if (lemari.pakaiLenteraPijar) {
      final strap = Path()
        ..moveTo(12, -55)
        ..quadraticBezierTo(-4, -24, -29, 0)
        ..lineTo(-25, 6)
        ..quadraticBezierTo(0, -19, 16, -52)
        ..close();
      canvas.drawPath(
        strap,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(14, -55),
            const Offset(-28, 4),
            const [Color(0xFF965E39), Color(0xFF6B3E22)],
          ),
      );
      canvas.drawPath(strap, _inkPaint(1.6));
    }

    // Cute tiny wooden ruler & pencil peeking from front pocket
    canvas.save();
    canvas.translate(shiftX, -3);
    canvas.save();
    canvas.translate(-6.5, -10);
    canvas.rotate(-0.18);
    final ruler = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-3.2, -7, 6.4, 12),
      const Radius.circular(1.4),
    );
    canvas.drawRRect(ruler, Paint()..color = const Color(0xFFE7BD74));
    canvas.drawRRect(ruler, _inkPaint(1.1));
    canvas.restore();
    canvas.save();
    canvas.translate(6.0, -10);
    canvas.rotate(0.22);
    final pen = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-2.2, -7, 4.4, 11),
      const Radius.circular(1.4),
    );
    canvas.drawRRect(pen, Paint()..color = const Color(0xFF3E7894));
    canvas.drawRRect(pen, _inkPaint(1.1));
    canvas.restore();
    canvas.restore();

    // Front pocket
    final pocketRect = RRect.fromRectAndCorners(
      Rect.fromCenter(center: Offset(shiftX, -2), width: 26, height: 15),
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
    );
    canvas.drawRRect(pocketRect, Paint()..color = _palette.vestMid);
    canvas.drawRRect(pocketRect, _inkPaint(1.4));

    canvas.drawPath(vestPath, _inkPaint(2.0));

    // Torso-anchored chibi neck (tucked solidly inside shirt collar & beneath chin
    // so it NEVER floats or detaches when tilting, jumping, or dragging!)
    final neckTopY = -68.0 + rig.headBobY;
    final neckPath = Path()
      ..moveTo(-6.6, neckTopY)
      ..lineTo(6.6, neckTopY)
      ..quadraticBezierTo(7.4, -55, 8.6, -50)
      ..quadraticBezierTo(0, -47, -8.6, -50)
      ..quadraticBezierTo(-7.4, -55, -6.6, neckTopY)
      ..close();
    canvas.drawPath(
      neckPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-7, -60),
          const Offset(7, -60),
          const [_skinHi, _skinMid, _skinShadow],
          const [0.0, 0.58, 1.0],
        ),
    );
    // Soft triangular under-chin shadow cast cleanly onto the anchored neck
    final chinShadowY = -59.5 + rig.headBobY;
    canvas.drawPath(
      Path()
        ..moveTo(-7.0, chinShadowY - 2.0)
        ..lineTo(7.0, chinShadowY - 2.0)
        ..lineTo(0, chinShadowY + 4.8)
        ..close(),
      Paint()..color = const Color(0x668F4F2F),
    );
    // Side neck contour strokes only (cleanly tucked into collar at bottom!)
    canvas.drawPath(
      Path()
        ..moveTo(-6.6, neckTopY)
        ..quadraticBezierTo(-7.2, -55, -8.0, -51),
      _inkPaint(1.7),
    );
    canvas.drawPath(
      Path()
        ..moveTo(6.6, neckTopY)
        ..quadraticBezierTo(7.2, -55, 8.0, -51),
      _inkPaint(1.7),
    );

    // Crisp cream shirt collar flaps wrapping IN FRONT OF the neck base!
    final collarL = Path()
      ..moveTo(-12.5, -56.5)
      ..lineTo(-1.0 + shiftX * 0.4, -50.5)
      ..lineTo(-8.5, -45.5)
      ..close();
    final collarR = Path()
      ..moveTo(12.5, -56.5)
      ..lineTo(1.0 + shiftX * 0.4, -50.5)
      ..lineTo(8.5, -45.5)
      ..close();
    canvas.drawPath(collarL, Paint()..color = const Color(0xFFFFF8EA));
    canvas.drawPath(collarR, Paint()..color = const Color(0xFFFFF8EA));
    canvas.drawPath(collarL, _inkPaint(1.4));
    canvas.drawPath(collarR, _inkPaint(1.4));

    // Golden-ochre neckerchief wrapping smoothly in front of collar & neck base!
    final scarfPaint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-12, -55),
        const Offset(12, -34),
        const [Color(0xFFF7BE57), Color(0xFFD68D2E)],
      );
    final tailL = Path()
      ..moveTo(shiftX - 2, -49)
      ..quadraticBezierTo(shiftX - 12, -42, shiftX - 10 + scarfFlutter, -33)
      ..lineTo(shiftX - 3 + scarfFlutter * 0.5, -36)
      ..close();
    final tailR = Path()
      ..moveTo(shiftX + 2, -49)
      ..quadraticBezierTo(shiftX + 12, -42, shiftX + 10 + scarfFlutter, -34)
      ..lineTo(shiftX + 3 + scarfFlutter * 0.5, -37)
      ..close();
    canvas.drawPath(tailL, scarfPaint);
    canvas.drawPath(tailR, scarfPaint);
    canvas.drawPath(tailL, _inkPaint(1.5));
    canvas.drawPath(tailR, _inkPaint(1.5));
    final knotRect = Rect.fromCenter(
      center: Offset(shiftX, -50),
      width: 11.5,
      height: 8.8,
    );
    canvas.drawOval(knotRect, Paint()..color = const Color(0xFFE9A53E));
    canvas.drawOval(knotRect, _inkPaint(1.5));
  }

  void _drawBackpack(Canvas canvas) {
    final shift = -look.dx * 3.5;
    canvas.save();
    canvas.translate(22 + shift, -52);
    canvas.rotate(0.28);
    final scrollR = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-8, -22, 16, 38),
      const Radius.circular(7),
    );
    canvas.drawRRect(
      scrollR,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-8, 0),
          const Offset(8, 0),
          const [Color(0xFFFFF1D0), Color(0xFFD7B278)],
        ),
    );
    canvas.drawRRect(scrollR, _inkPaint(1.8));
    canvas.drawOval(
      const Rect.fromLTWH(-7.5, -22, 15, 6),
      Paint()..color = const Color(0xFFC4995A),
    );
    canvas.restore();

    final packR = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(shift, -24), width: 64, height: 48),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      packR,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-30, -46),
          const Offset(30, 0),
          const [Color(0xFFA6663B), Color(0xFF714021)],
        ),
    );
    canvas.drawRRect(packR, _inkPaint(1.8));
  }

  void _drawWaistLantern(Canvas canvas) {
    canvas.save();
    canvas.translate(-32, 2);
    canvas.rotate(lanternAngle);

    final glow = 0.35 + 0.65 * intensitasPijar.clamp(0.0, 1.0);
    final radiusGlow = 30 * glow;
    canvas.drawCircle(
      const Offset(0, 16),
      radiusGlow,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(0, 16),
          radiusGlow,
          [
            Color.fromRGBO(255, 206, 94, 0.42 * glow),
            Color.fromRGBO(255, 206, 94, 0.16 * glow),
            const Color(0x00FFCE5E),
          ],
          const [0.0, 0.52, 1.0],
        ),
    );
    canvas.drawCircle(
      const Offset(0, 2),
      4.8,
      Paint()
        ..color = const Color(0xFFB57C32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    final glass = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-9, 7, 18, 19),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      glass,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(0, 16),
          13,
          const [Color(0xFFFFFDF0), Color(0xFFFFD666), Color(0xFFE0922E)],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawRRect(glass, _inkPaint(1.5));
    final topCap = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-11, 4, 22, 4.8),
      const Radius.circular(2.5),
    );
    final botCap = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-11, 25, 22, 4.8),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(topCap, Paint()..color = const Color(0xFF9E6926));
    canvas.drawRRect(botCap, Paint()..color = const Color(0xFF7D4E19));
    canvas.drawRRect(topCap, _inkPaint(1.4));
    canvas.drawRRect(botCap, _inkPaint(1.4));
    canvas.restore();
  }

  /// TRUE round plush chibi head orb + canonical windswept feathered hair +
  /// face-framing side locks + expressive anime-chibi eyes & coral mouths!
  /// (Neck is anchored directly to the torso collar so it never detaches.)
  void _drawChibiHeadAndHair(Canvas canvas) {
    final px = look.dx;
    final py = look.dy;

    // 1. Back hair layer: windswept feathered locks tucked cleanly BEHIND
    // the ears/neck (lifted center so zero dark band ever shows under chin!)
    final backShift = Offset(
      -px * 7.5 + hairLag.dx * 0.55,
      -py * 4.0 + hairLag.dy * 0.55,
    );
    canvas.save();
    canvas.translate(backShift.dx, backShift.dy);
    final backHair = Path()
      ..moveTo(-46, -88)
      ..quadraticBezierTo(-70, -90, -76, -80)
      ..quadraticBezierTo(-66, -70, -60, -64)
      ..quadraticBezierTo(-77, -52, -75, -36)
      ..quadraticBezierTo(-65, -40, -58, -38)
      ..quadraticBezierTo(-66, -18, -54, -4)
      ..quadraticBezierTo(-56, 4, -43, 4)
      ..quadraticBezierTo(-32, 3, -24, -6)
      ..quadraticBezierTo(0, -10, 24, -6)
      ..quadraticBezierTo(34, 3, 44, 4)
      ..quadraticBezierTo(56, 3, 54, -5)
      ..quadraticBezierTo(72, -20, 76, -38)
      ..quadraticBezierTo(65, -42, 59, -42)
      ..quadraticBezierTo(72, -60, 64, -80)
      ..quadraticBezierTo(50, -86, 42, -92)
      ..quadraticBezierTo(0, -118, -46, -88)
      ..close();
    canvas.drawPath(backHair, Paint()..color = _hairDark);
    canvas.drawPath(backHair, _inkPaint(2.0));
    canvas.restore();

    // 3. Cute soft chibi ears hugging the round head orb
    final earPaint = Paint()
      ..shader = ui.Gradient.radial(
        const Offset(0, -2),
        12,
        const [_skinMid, _skinShadow],
      );
    final earLX = -50.5 - px * 3.8;
    final earRX = 50.5 - px * 3.8;
    final earLRect = Rect.fromCenter(
      center: Offset(earLX, -42 - py * 2),
      width: 17,
      height: 19,
    );
    final earRRect = Rect.fromCenter(
      center: Offset(earRX, -42 - py * 2),
      width: 17,
      height: 19,
    );
    canvas.drawOval(earLRect, earPaint);
    canvas.drawOval(earRRect, earPaint);
    canvas.drawOval(earLRect, _inkPaint(1.8));
    canvas.drawOval(earRRect, _inkPaint(1.8));

    // 4. TRUE round plush chibi head orb (103x102 soft circle — no flat jaw!)
    final headPath = Path()
      ..addOval(
        Rect.fromCenter(center: const Offset(0, -49), width: 103, height: 102),
      );

    canvas.drawPath(
      headPath,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(-13 + px * 8, -68 + py * 5),
          78,
          const [_skinHi, _skinMid, _skinShadow],
          const [0.0, 0.64, 1.0],
        ),
    );
    canvas.drawPath(headPath, _inkPaint(2.0));

    // 5. Face Feature Plane (2.5D forward parallax!)
    canvas.save();
    canvas.translate(px * 9.5, py * 4.8);

    if (rig.blushStrength > 0.05) {
      final blushAlpha = 0.40 * rig.blushStrength;
      final blushPaint = Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          1.0,
          [
            Color.fromRGBO(240, 122, 102, blushAlpha),
            Color.fromRGBO(240, 122, 102, blushAlpha * 0.42),
            const Color(0x00F07A66),
          ],
          const [0.0, 0.56, 1.0],
        );
      for (final cx in const [-28.5, 28.5]) {
        canvas.save();
        canvas.translate(cx, -26);
        canvas.scale(13.5, 7.2);
        canvas.drawCircle(Offset.zero, 1.0, blushPaint);
        canvas.restore();
      }
      final dashPaint = Paint()
        ..color = Color.fromRGBO(216, 98, 82, 0.46 * rig.blushStrength)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      for (final side in [-1.0, 1.0]) {
        for (final dx in [-3.8, 0.0, 3.8]) {
          canvas.drawLine(
            Offset(side * 28.5 + dx, -24.5),
            Offset(side * 28.5 + dx - 1.4, -27.5),
            dashPaint,
          );
        }
      }
    }

    _drawChibiEye(canvas, const Offset(-20.0, -39.5), isLeft: true);
    _drawChibiEye(canvas, const Offset(20.0, -39.5), isLeft: false);

    // Super-delicate tiny anime chibi nose dot
    canvas.drawOval(
      Rect.fromCenter(center: Offset(px * 2.0, -28.0), width: 3.4, height: 2.1),
      Paint()..color = const Color(0x30AD653E),
    );

    _drawMouth(canvas);

    _drawEyebrow(
      canvas,
      Offset(-20.0, -61.0 - rig.browLY),
      rig.browLTilt,
    );
    _drawEyebrow(
      canvas,
      Offset(20.0, -61.0 - rig.browRY),
      rig.browRTilt,
    );

    canvas.restore(); // end face plane

    // 6. Front Swept Feathered Hair & Star Clip with secondary spring lag!
    canvas.save();
    canvas.translate(
      px * 11.5 + hairLag.dx * 0.35,
      py * 5.5 + hairLag.dy * 0.35,
    );
    _drawCanonicalFeatheredHair(canvas);
    canvas.restore();

    // 7. Cozy Explorer Hat (`acc_topi_bintang`)
    if (lemari.pakaiTopiBintang) {
      canvas.save();
      canvas.translate(
        px * 9.0 + hairLag.dx * 0.28,
        py * 3.5 + hairLag.dy * 0.25,
      );
      _drawExplorerHat(canvas);
      canvas.restore();
    }
  }

  /// Reference-sheet-accurate anime-chibi eyes (`media_1796353771902_415e9fb6`):
  /// - Wide inverted-horseshoe dome (~26x19) mirrored cleanly left/right
  /// - Sclera clip mathematically locked INSIDE the upper lash curve (zero white
  ///   bleed above the lash or glitches during blinks / mengantuk!)
  /// - Deep chocolate-brown iris seated FLUSH at the bottom lid (zero googly gap)
  ///   with crisp black outline + subtle solid dark heart pupil
  /// - Signature thick tapered brush-stroke upper lash + parallel thin upper
  ///   eyelid crease arc + faint soft lower-lid cheek stroke
  /// - Exact sheet variants: `woahhh` plump dark 4-point star (`semangat`),
  ///   `crying / baby crying` connected outer teardrop bubble (`sedih`)!
  void _drawChibiEye(Canvas canvas, Offset center, {required bool isLeft}) {
    final lid = isLeft ? rig.lidL : rig.lidR;
    final slant = isLeft ? rig.lidSlant : -rig.lidSlant;

    // 1. Happy laughing arch (`senang` & tap-jump laugh)
    if (rig.happyEyeArc > 0.45) {
      final arch = Path()
        ..moveTo(center.dx - 12.6, center.dy + 3.2)
        ..quadraticBezierTo(
          center.dx,
          center.dy - 13.8,
          center.dx + 12.6,
          center.dy + 3.2,
        )
        ..quadraticBezierTo(
          center.dx,
          center.dy - 7.8,
          center.dx - 12.6,
          center.dy + 3.2,
        )
        ..close();
      canvas.drawPath(arch, Paint()..color = const Color(0xFF1E100A));
      return;
    }

    final isCrying = ekspresi == EkspresiNumi.sedih;
    final isStar = rig.starEyes > 0.45;
    final effLid = isCrying ? 0.0 : lid.clamp(0.0, 1.0);
    final openAmt = (1.0 - effLid).clamp(0.0, 1.0);

    // Work in mirrored local eye coordinates:
    //   x < 0 = OUTER corner, x > 0 = INNER corner (toward nose)
    //   y < 0 = UP, y > 0 = DOWN
    final mirrorX = isLeft ? 1.0 : -1.0;
    final gxRaw = ((look.dx + rig.gazeBiasX) * 3.4).clamp(-3.4, 3.4);
    final gyRaw = ((look.dy + rig.gazeBiasY) * 2.1).clamp(-1.8, 1.5);
    final localGx = gxRaw * mirrorX;
    final localGy = gyRaw;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (isCrying) {
      // Worried outer-down tilt matching `crying` / `baby crying`!
      canvas.rotate(isLeft ? -0.13 : 0.13);
    } else if (effLid > 0.04) {
      canvas.rotate(slant * 0.45);
    }
    canvas.scale(mirrorX, 1.0);

    // Unified dome geometry shared by BOTH sclera clip and upper lash!
    const botY = 7.4;
    final outerY = ui.lerpDouble(botY - 0.2, 4.6, openAmt)!;
    final innerY = ui.lerpDouble(botY - 0.5, 3.0, openAmt)!;
    final topCtrlY = ui.lerpDouble(botY - 1.4, -12.8, openAmt)!;
    final topCtrlInnerY = ui.lerpDouble(botY - 1.6, -13.4, openAmt)!;

    // 2. Sclera + Iris (drawn strictly inside dome when eye is open!)
    if (openAmt > 0.07) {
      final scleraPath = Path()
        ..moveTo(-12.6, outerY)
        ..cubicTo(-12.2, topCtrlY, 10.6, topCtrlInnerY, 11.8, innerY)
        ..quadraticBezierTo(-0.4, botY + 1.8, -12.6, outerY)
        ..close();

      canvas.save();
      canvas.clipPath(scleraPath);

      // Clean bright white sclera
      canvas.drawPath(scleraPath, Paint()..color = const Color(0xFFFFFEFA));

      // Iris sits FLUSH against bottom lid (zero creepy white space underneath!)
      final irisCenter = Offset(1.0 + localGx, 2.2 + localGy);

      if (isStar) {
        // Row 3 Right (`woahhh`): plump solid dark 4-point star pupil!
        canvas.save();
        canvas.translate(irisCenter.dx, irisCenter.dy - 2.4);
        canvas.rotate(-0.12);
        _drawPlumpStar4(canvas, Offset.zero, 7.6, const Color(0xFF1F110B));
        canvas.drawCircle(
          const Offset(-2.1, -2.2),
          1.5,
          Paint()..color = const Color(0xEEFFFDF5),
        );
        canvas.restore();
      } else if (isCrying) {
        // Row 1 Right (`crying`) + Row 4 Left (`baby crying`):
        // glossy slightly-quivering chestnut iris with rising watery sheen!
        final wobble = math.sin(time * 9.0) * 0.45;
        final cPos = irisCenter + Offset(0, wobble - 0.2);
        final cryIrisRect = Rect.fromCenter(
          center: cPos,
          width: 14.6,
          height: 14.2,
        );
        canvas.drawOval(
          cryIrisRect,
          Paint()
            ..shader = ui.Gradient.linear(
              cPos + const Offset(0, -7),
              cPos + const Offset(0, 7),
              const [Color(0xFF421E0E), Color(0xFF6B3517)],
            ),
        );
        _drawHeart(
          canvas,
          cPos + const Offset(0, 0.3),
          3.9,
          const Color(0xFF170A05),
        );
        canvas.drawOval(
          cryIrisRect,
          Paint()
            ..color = const Color(0xFF1B0D07)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.7,
        );
        // Big watery top-inner highlight + rising lower tear gloss
        canvas.drawCircle(
          cPos + const Offset(3.4, -3.4),
          2.6,
          Paint()..color = Colors.white,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: cPos + const Offset(-1.5, 5.4),
            width: 11.0,
            height: 4.0,
          ),
          Paint()..color = const Color(0xE0F2FBFF),
        );
      } else {
        // Row 1 Left (`Normal`): clean deep chocolate-brown oval iris seated
        // flush at bottom lid + solid dark heart pupil + crisp black rim!
        final irisRect = Rect.fromCenter(
          center: irisCenter,
          width: 14.4,
          height: 15.8,
        );
        canvas.drawOval(
          irisRect,
          Paint()
            ..shader = ui.Gradient.linear(
              irisCenter + const Offset(0, -8),
              irisCenter + const Offset(0, 8),
              const [Color(0xFF3E1D0E), Color(0xFF633015), Color(0xFF7B3E1C)],
              const [0.0, 0.62, 1.0],
            ),
        );
        // Signature cute subtle dark heart pupil from reference sheet!
        _drawHeart(
          canvas,
          irisCenter + const Offset(0, 0.4),
          4.1,
          const Color(0xFF160904),
        );
        // Crisp dark iris outline
        canvas.drawOval(
          irisRect,
          Paint()
            ..color = const Color(0xFF1A0C06)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.75,
        );
        // Clean subtle specular highlight dot (NOT oversized distracting stickers!)
        canvas.drawCircle(
          irisCenter + const Offset(3.2, -3.6),
          1.9,
          Paint()..color = const Color(0xE8FFFFFF),
        );
      }

      canvas.restore(); // end sclera clip
    }

    // 3. Soft faint lower-lid cheek stroke (subtle, open bottom like sheet!)
    if (openAmt > 0.25 && !isCrying) {
      final lowerLid = Path()
        ..moveTo(-9.5, botY + 0.3)
        ..quadraticBezierTo(-0.4, botY + 2.2, 8.8, botY + 0.1);
      canvas.drawPath(
        lowerLid,
        Paint()
          ..color = const Color(0x3D6A4332)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round,
      );
    }

    // 4. Signature THICK tapered brush-stroke upper eyelash arch!
    // Outer curve traces slightly outside the sclera dome; inner curve traces
    // flush along the sclera dome -> mathematically zero white bleed!
    final lashThickness = ui.lerpDouble(2.6, 3.8, openAmt)!;
    final upperLash = Path()
      ..moveTo(-13.4, outerY + 1.0)
      ..cubicTo(
        -13.6,
        topCtrlY - lashThickness,
        11.2,
        topCtrlInnerY - lashThickness,
        12.4,
        innerY + 0.6,
      )
      ..cubicTo(
        10.4,
        topCtrlInnerY + 0.4,
        -11.6,
        topCtrlY + 0.4,
        -12.0,
        outerY + 0.4,
      )
      ..quadraticBezierTo(-12.8, outerY + 1.4, -13.4, outerY + 1.0)
      ..close();
    canvas.drawPath(upperLash, Paint()..color = const Color(0xFF1C0E08));

    // 5. Connected `crying` outer teardrop pool hugging the lower outer corner!
    if (isCrying) {
      final tearPool = Path()
        ..moveTo(-12.2, outerY + 0.8)
        ..cubicTo(-13.6, botY + 4.8, -5.2, botY + 6.4, -2.6, botY + 0.8)
        ..quadraticBezierTo(-7.6, botY + 1.2, -12.2, outerY + 0.8)
        ..close();
      canvas.drawPath(tearPool, Paint()..color = const Color(0xD8E8F7FF));
      canvas.drawPath(
        Path()
          ..moveTo(-12.2, outerY + 0.8)
          ..cubicTo(-13.6, botY + 4.8, -5.2, botY + 6.4, -2.6, botY + 0.8),
        Paint()
          ..color = const Color(0xCC2A1710)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.55
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        const Offset(-8.8, botY + 1.6),
        1.4,
        Paint()..color = Colors.white,
      );
    }

    canvas.restore();
  }

  /// Cute anime-chibi mouths matching the user's coral/rose-brown mouth sheet:
  /// - Soft dusty rose-brown linework (`#9A524B`)
  /// - Coral-peach interior (`#F3968F`) + soft rose upper roof (`#D16E6A`)
  /// - Crisp white curved upper teeth strip (`#FFFDFB`)
  /// - Distinct sheet shapes: wavy smile (`idle`), curved white-teeth laugh
  ///   (`senang`/`semangat`), tiny cute corner fang smirk (`bangga`),
  ///   coral pink oval 'o' yawn (`mengantuk`), trembling wave pout (`sedih`)!
  void _drawMouth(Canvas canvas) {
    final mx = rig.mouthShiftX;
    const my = -16.5;
    final halfW = 11.2 * rig.mouthWidth;

    const mouthLineColor = Color(0xFF9A524B);
    const mouthFillCoral = Color(0xFFF3968F);
    const mouthRoofRose = Color(0xFFD26D69);
    final linePaint = Paint()
      ..color = mouthLineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 1. Open mouths (`senang`, `semangat`, `mengantuk` yawn, or lip-sync talking!)
    if (rig.mouthOpen > 0.14) {
      final openH = 14.5 * rig.mouthOpen;
      final isRoundO = rig.mouthSmile < 0.25;

      final mouthPath = Path();
      if (isRoundO) {
        // Col 1 Row 4: Soft cute coral-pink oval 'o' with white top gloss!
        mouthPath.addOval(
          Rect.fromCenter(
            center: Offset(mx, my + openH * 0.20),
            width: math.max(9.5, halfW * 1.45),
            height: math.max(7.5, openH * 1.08),
          ),
        );
        canvas.save();
        canvas.clipPath(mouthPath);
        canvas.drawPath(mouthPath, Paint()..color = mouthFillCoral);
        // Cute curved white top highlight inside the coral oval (exact sheet detail!)
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(mx, my + openH * 0.20 - openH * 0.42),
            width: halfW * 1.05,
            height: openH * 0.42,
          ),
          Paint()..color = const Color(0xFFFFFDFB),
        );
        canvas.restore();
        canvas.drawPath(mouthPath, linePaint);
        return;
      }

      // Col 3 Row 5 / Col 1 Row 6: Joyful rounded-D coral anime laugh with
      // crisp curved white upper teeth strip & subtle dusty-rose roof!
      mouthPath
        ..moveTo(mx - halfW, my - 1.2)
        ..quadraticBezierTo(mx, my - 3.0, mx + halfW, my - 1.2)
        ..cubicTo(
          mx + halfW * 0.92,
          my + openH + 2.5,
          mx - halfW * 0.92,
          my + openH + 2.5,
          mx - halfW,
          my - 1.2,
        )
        ..close();

      canvas.save();
      canvas.clipPath(mouthPath);
      // Soft rose upper shadow + coral-pink lower tongue glow
      canvas.drawPath(mouthPath, Paint()..color = mouthRoofRose);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(mx, my + openH * 0.72),
          width: halfW * 2.1,
          height: openH * 1.25,
        ),
        Paint()..color = mouthFillCoral,
      );
      // Crisp curved white upper teeth strip with tiny cute edge scallops!
      if (rig.mouthOpen > 0.28) {
        final teeth = Path()
          ..moveTo(mx - halfW, my - 3.5)
          ..lineTo(mx + halfW, my - 3.5)
          ..lineTo(mx + halfW * 0.92, my + 2.2)
          ..quadraticBezierTo(mx, my + 4.0, mx - halfW * 0.92, my + 2.2)
          ..close();
        canvas.drawPath(teeth, Paint()..color = const Color(0xFFFFFDFB));
        canvas.drawPath(
          Path()
            ..moveTo(mx - halfW * 0.92, my + 2.2)
            ..quadraticBezierTo(mx, my + 4.0, mx + halfW * 0.92, my + 2.2),
          Paint()
            ..color = mouthLineColor.withValues(alpha: 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.restore();
      canvas.drawPath(mouthPath, linePaint);
      return;
    }

    // 2. Closed expressive chibi mouths from sheet!
    if (ekspresi == EkspresiNumi.bangga) {
      // Col 1 Row 5: Confident playful wavy smirk with tiny cute chibi fang!
      final smirk = Path()
        ..moveTo(mx - halfW * 0.95, my + 0.5)
        ..quadraticBezierTo(mx - halfW * 0.25, my + 3.2, mx + halfW * 0.35, my)
        ..quadraticBezierTo(mx + halfW * 0.75, my - 1.8, mx + halfW, my - 2.6);
      canvas.drawPath(smirk, linePaint);
      // Cute tiny white chibi fang peeking on right corner!
      final fang = Path()
        ..moveTo(mx + halfW * 0.42, my - 0.3)
        ..lineTo(mx + halfW * 0.62, my + 4.2)
        ..lineTo(mx + halfW * 0.80, my - 1.6)
        ..close();
      canvas.drawPath(fang, Paint()..color = const Color(0xFFFFFDFB));
      canvas.drawPath(fang, linePaint..strokeWidth = 1.6);
    } else if (ekspresi == EkspresiNumi.sedih) {
      // Col 1 Row 2: Soft delicate arched chibi pout (`︿` wave!)
      final sad = Path()
        ..moveTo(mx - halfW * 0.95, my + 3.0)
        ..cubicTo(
          mx - halfW * 0.35,
          my - 3.2,
          mx + halfW * 0.35,
          my - 3.2,
          mx + halfW * 0.95,
          my + 3.0,
        );
      canvas.drawPath(sad, linePaint);
    } else if (ekspresi == EkspresiNumi.berpikir) {
      // Col 3 Row 6: Subtle tiny offset curious slanted lip
      final think = Path()
        ..moveTo(mx - halfW * 0.75, my + 1.2)
        ..quadraticBezierTo(mx, my - 0.8, mx + halfW * 0.75, my - 1.0);
      canvas.drawPath(think, linePaint);
    } else {
      // Col 1 Row 3 (`idle`): Gentle adorable soft double-dip chibi cat-wave smile!
      final smile = Path()
        ..moveTo(mx - halfW, my - 0.8)
        ..quadraticBezierTo(
          mx - halfW * 0.48,
          my + 4.4,
          mx,
          my + 1.6,
        )
        ..quadraticBezierTo(
          mx + halfW * 0.48,
          my + 4.4,
          mx + halfW,
          my - 0.8,
        );
      canvas.drawPath(smile, linePaint);
    }
  }

  /// Thin delicate expressive anime-chibi eyebrow matching the user's eye sheet!
  void _drawEyebrow(Canvas canvas, Offset center, double tilt) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tilt);
    final path = Path()
      ..moveTo(-7.5, 1.3)
      ..quadraticBezierTo(0, -2.5, 7.5, 1.3);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF4B3025)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  /// Cute subtle heart pupil shape used inside the glossy chestnut irises!
  void _drawHeart(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy + r * 0.92)
      ..cubicTo(
        c.dx - r * 1.15,
        c.dy + r * 0.12,
        c.dx - r * 0.95,
        c.dy - r * 0.88,
        c.dx,
        c.dy - r * 0.25,
      )
      ..cubicTo(
        c.dx + r * 0.95,
        c.dy - r * 0.88,
        c.dx + r * 1.15,
        c.dy + r * 0.12,
        c.dx,
        c.dy + r * 0.92,
      )
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  /// Plump soft-tipped 4-point star pupil (`woahhh` from user's eye sheet!).
  void _drawPlumpStar4(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..cubicTo(
        c.dx + r * 0.28,
        c.dy - r * 0.92,
        c.dx + r * 0.34,
        c.dy - r * 0.34,
        c.dx + r * 0.92,
        c.dy - r * 0.16,
      )
      ..cubicTo(
        c.dx + r * 1.02,
        c.dy,
        c.dx + r * 1.02,
        c.dy + r * 0.18,
        c.dx + r * 0.88,
        c.dy + r * 0.24,
      )
      ..cubicTo(
        c.dx + r * 0.34,
        c.dy + r * 0.34,
        c.dx + r * 0.30,
        c.dy + r * 0.90,
        c.dx,
        c.dy + r,
      )
      ..cubicTo(
        c.dx - r * 0.30,
        c.dy + r * 0.90,
        c.dx - r * 0.34,
        c.dy + r * 0.34,
        c.dx - r * 0.88,
        c.dy + r * 0.24,
      )
      ..cubicTo(
        c.dx - r * 1.02,
        c.dy + r * 0.18,
        c.dx - r * 1.02,
        c.dy,
        c.dx - r * 0.92,
        c.dy - r * 0.16,
      )
      ..cubicTo(
        c.dx - r * 0.34,
        c.dy - r * 0.34,
        c.dx - r * 0.28,
        c.dy - r * 0.92,
        c.dx,
        c.dy - r,
      )
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  void _drawCanonicalFeatheredHair(Canvas canvas) {
    final hairGrad = ui.Gradient.linear(
      const Offset(-48, -114),
      const Offset(50, -14),
      const [_hairHi, _hairMid, _hairDark],
      const [0.0, 0.56, 1.0],
    );

    final swayTip = hairLag.dx * 0.24;

    // Soft hair shadow cast onto forehead & outer cheeks by bangs + side locks
    final bangShadow = Path()
      ..moveTo(-47, -24)
      ..quadraticBezierTo(-49, -46, -45, -56)
      ..quadraticBezierTo(-30, -74, -16, -54)
      ..quadraticBezierTo(-6, -72, 2, -48)
      ..quadraticBezierTo(16, -74, 32, -56)
      ..quadraticBezierTo(44, -66, 46, -52)
      ..quadraticBezierTo(49, -38, 46, -24)
      ..lineTo(52, -78)
      ..lineTo(-52, -78)
      ..close();
    canvas.drawPath(bangShadow, Paint()..color = const Color(0x265A2F1B));

    // Unified front feathered hair + lush curved face-framing side locks
    // (`rambut samping`) hugging both cheeks so the head isn't bare-round!
    final hairMain = Path()
      // Left side lock curving smoothly down in front of ear & hugging left cheek!
      ..moveTo(-39 + swayTip, -9)
      ..quadraticBezierTo(-55 + swayTip * 0.6, -20, -58, -42)
      ..quadraticBezierTo(-64, -56, -59, -72)
      ..quadraticBezierTo(-75, -80, -69, -90)
      ..quadraticBezierTo(-55, -91, -46, -98)
      ..quadraticBezierTo(-42, -112, -26, -115)
      ..quadraticBezierTo(-18, -109, -11, -111)
      ..quadraticBezierTo(4, -124, 21, -114)
      ..quadraticBezierTo(38, -117, 46, -104)
      ..quadraticBezierTo(56, -103, 55, -93)
      ..quadraticBezierTo(70, -88, 63, -76)
      ..quadraticBezierTo(70, -60, 58, -42)
      // Right side lock curving smoothly down in front of ear & hugging right cheek!
      ..quadraticBezierTo(56 + swayTip * 0.6, -20, 40 + swayTip, -10)
      ..quadraticBezierTo(46 + swayTip * 0.4, -28, 44, -52)
      ..quadraticBezierTo(44, -60, 40, -67)
      ..quadraticBezierTo(35, -56, 30, -52)
      ..quadraticBezierTo(29, -70, 17, -79)
      ..quadraticBezierTo(9, -63, 2, -52)
      ..quadraticBezierTo(-4, -68, -9, -81)
      ..quadraticBezierTo(-22, -65, -31, -56)
      ..quadraticBezierTo(-31, -70, -41, -75)
      ..quadraticBezierTo(-44, -60, -44, -50)
      ..quadraticBezierTo(-46 + swayTip * 0.4, -27, -39 + swayTip, -9)
      ..close();

    canvas.drawPath(hairMain, Paint()..shader = hairGrad);

    // Subtle secondary feathered side wisps tucked just outside the side locks
    final wispL = Path()
      ..moveTo(-55, -40)
      ..quadraticBezierTo(-64, -26, -54 + swayTip * 0.8, -14)
      ..quadraticBezierTo(-53, -26, -50, -37)
      ..close();
    final wispR = Path()
      ..moveTo(55, -40)
      ..quadraticBezierTo(64, -26, 54 + swayTip * 0.8, -15)
      ..quadraticBezierTo(53, -26, 50, -37)
      ..close();
    canvas.drawPath(wispL, Paint()..color = _hairMid);
    canvas.drawPath(wispR, Paint()..color = _hairMid);
    canvas.drawPath(wispL, _inkPaint(1.7));
    canvas.drawPath(wispR, _inkPaint(1.7));

    final hlPaint = Paint()..color = const Color(0x558B614C);
    canvas.drawPath(
      Path()
        ..moveTo(-38, -94)
        ..quadraticBezierTo(-14, -108, 15, -101)
        ..quadraticBezierTo(-5, -96, -31, -85)
        ..close(),
      hlPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-5, -94)
        ..quadraticBezierTo(15, -103, 40, -88)
        ..quadraticBezierTo(22, -90, 4, -81)
        ..close(),
      hlPaint,
    );

    final flowPaint = Paint()
      ..color = _hairDark.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(-9, -101)
        ..quadraticBezierTo(-20, -88, -29, -72),
      flowPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(6, -103)
        ..quadraticBezierTo(20, -90, 31, -72),
      flowPaint,
    );
    // Subtle inner strand flow lines along the new side locks!
    canvas.drawPath(
      Path()
        ..moveTo(-48, -58)
        ..quadraticBezierTo(-52, -36, -44 + swayTip * 0.7, -18),
      flowPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(48, -58)
        ..quadraticBezierTo(52, -36, 45 + swayTip * 0.7, -19),
      flowPaint,
    );

    canvas.drawPath(hairMain, _inkPaint(2.0));

    const starC = Offset(40, -74);
    _drawStar(canvas, starC, 11.0, _ink);
    _drawStar(canvas, starC, 9.5, const Color(0xFFF3B342));
    _drawStar(canvas, starC + const Offset(-0.7, -0.7), 5.6, const Color(0xFFFFE596));
  }

  void _drawExplorerHat(Canvas canvas) {
    final brimRect = Rect.fromCenter(
      center: const Offset(0, -96),
      width: 138,
      height: 30,
    );
    canvas.drawOval(
      brimRect,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-68, -96),
          const Offset(68, -96),
          const [Color(0xFFEBD093), Color(0xFFD9AE64), Color(0xFFB88842)],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawOval(brimRect, _inkPaint(2.0));

    final crown = Path()
      ..moveTo(-43, -97)
      ..quadraticBezierTo(-41, -136, 0, -136)
      ..quadraticBezierTo(41, -136, 43, -97)
      ..close();
    canvas.drawPath(
      crown,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(-12, -122),
          54,
          const [Color(0xFFF5DC9E), Color(0xFFD6A85C), Color(0xFFB3823D)],
          const [0.0, 0.65, 1.0],
        ),
    );
    canvas.drawPath(crown, _inkPaint(2.0));

    final band = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-43, -107, 86, 11.5),
      const Radius.circular(6),
    );
    canvas.drawRRect(band, Paint()..color = const Color(0xFF288B98));
    canvas.drawRRect(band, _inkPaint(1.5));

    final badgeC = Offset(look.dx * 6.0, -101);
    _drawStar(canvas, badgeC, 11.2, _ink);
    _drawStar(canvas, badgeC, 9.6, const Color(0xFFFFD86B));
  }

  void _drawLivingPijar(Canvas canvas) {
    final glow = 0.35 + 0.65 * intensitasPijar.clamp(0.0, 1.0);
    final speed = 1.6 + sparkleBurst * 1.4;
    final orbitX = math.cos(time * speed) * 86.0 + 18.0;
    final orbitY = -165.0 + math.sin(time * speed * 1.5) * 26.0 - rig.jumpY * 0.5;
    final pos = Offset(orbitX, orbitY);

    final pijarRadius = 29.0 * glow;
    canvas.drawCircle(
      pos,
      pijarRadius,
      Paint()
        ..shader = ui.Gradient.radial(
          pos,
          pijarRadius,
          [
            Color.fromRGBO(255, 204, 74, 0.46 * glow),
            Color.fromRGBO(255, 194, 64, 0.18 * glow),
            const Color(0x00FFC240),
          ],
          const [0.0, 0.50, 1.0],
        ),
    );
    final wingFlap = math.sin(time * 24.0) * 0.45;
    for (final s in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(s * (0.55 + wingFlap));
      final wingR = Rect.fromCenter(
        center: Offset(s * 6, -5),
        width: 9.5,
        height: 5.5,
      );
      canvas.drawOval(wingR, Paint()..color = const Color(0xDDFFFBE0));
      canvas.drawOval(
        wingR,
        Paint()
          ..color = const Color(0x88B87624)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      canvas.restore();
    }
    canvas.drawCircle(pos, 5.6, Paint()..color = const Color(0xFFFFD859));
    canvas.drawCircle(pos, 3.0, Paint()..color = Colors.white);
    canvas.drawCircle(
      pos,
      5.6,
      Paint()
        ..color = const Color(0x99B87624)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    if (sparkleBurst > 0.08) {
      for (var i = 0; i < 6; i++) {
        final ang = (i / 6.0) * math.pi * 2 + time * 1.8;
        final rad = 44.0 + 36.0 * sparkleBurst + (i % 2) * 14.0;
        final sp = Offset(
          math.cos(ang) * rad,
          -155.0 - rig.jumpY * 0.7 + math.sin(ang) * rad * 0.75,
        );
        _drawStar(
          canvas,
          sp,
          6.5 * sparkleBurst,
          Color.fromRGBO(255, 224, 118, (0.9 * sparkleBurst).clamp(0, 1)),
        );
      }
    }
  }

  Color _warnaPinPulau(String id) => switch (id) {
    'acc_pulau_t01' => const Color(0xFF9C7A54),
    'acc_pulau_t02' => const Color(0xFF3E9C6F),
    'acc_pulau_t03' => const Color(0xFF42A5F5),
    'acc_pulau_t04' => const Color(0xFF78909C),
    'acc_pulau_t05' => const Color(0xFFE55B5B),
    'acc_pulau_t06' => const Color(0xFFFF7F6E),
    'acc_pulau_t07' => const Color(0xFF8E67D6),
    'acc_pulau_t08' => const Color(0xFF26A69A),
    'acc_pulau_t09' => const Color(0xFFF08CA8),
    'acc_pulau_t10' => const Color(0xFF3F5F9A),
    'acc_pulau_t11' => const Color(0xFFD98B38),
    _ => const Color(0xFFF7B75B),
  };

  void _drawStar(Canvas canvas, Offset c, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final ang = -math.pi * 0.5 + i * math.pi / 5.0;
      final rad = i.isEven ? r : r * 0.45;
      final pt = Offset(c.dx + math.cos(ang) * rad, c.dy + math.sin(ang) * rad);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _DynamicBellChibiPainter old) => true;
}
