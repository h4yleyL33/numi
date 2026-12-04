import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'numi_mascot_contract.dart';

// ---------------------------------------------------------------------------
// Second-order spring-damper + 2-bone analytic IK (shared dynamic rig core)
// ---------------------------------------------------------------------------

class _GachaSpring1D {
  _GachaSpring1D(
    this.value, {
    required this.frequency,
    required this.damping,
    this.response = 0.0,
  }) : _prevTarget = value;

  double value;
  double velocity = 0.0;
  double _prevTarget;
  final double frequency;
  final double damping;
  final double response;

  double step(double target, double dt) {
    final safeDt = dt.clamp(0.001, 0.04);
    final xd = (target - _prevTarget) / safeDt;
    _prevTarget = target;

    final w = 2.0 * math.pi * frequency;
    final k1 = damping / (math.pi * frequency);
    final k2 = 1.0 / (w * w);
    final k3 = response * damping / w;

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

(Offset, Offset) _gachaSolve2BoneIK(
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

  final perp = Offset(-dir.dy * bendDir, dir.dx * bendDir);
  final mid = p0 + dir * (len1 * cosA) + perp * (len1 * sinA);
  return (mid, end);
}

enum _GachaHandPose { relaxed, openWave, point, fist, hipRest }

/// Precision **Gacha Life / Gacha Life 2** style modular 15-part articulated
/// 2D character rig for `Numi`!
///
/// Built strictly from independent rounded-socket cut-out body parts (exact
/// Gacha Life anatomy from the user's reference sheet):
/// 1. `Head` (subtle 3/4 chibi silhouette + inner-detail back ear + colored lineart)
/// 2. `Torso + Integrated Neck` (3/4 sculpted shoulders/waist/hips + collarbone)
/// 3-4. `UpperArm L/R` (rounded shoulder/elbow ball sockets + rolled explorer sleeves)
/// 5-6. `Forearm L/R` (tapered rounded-socket forearms)
/// 7-8. `Hand L/R` (swappable articulated chibi hands with thumb & fingers!)
/// 9-10. `Thigh L/R` (sculpted thighs + cuffed explorer shorts/trousers)
/// 11-12. `Knee Blush Pivot L/R` (Gacha's iconic soft peach knee blush + 2 shine dots)
/// 13-14. `Calf + Sock L/R` (sculpted calves pivoting seamlessly around knee)
/// 15-16. `Boot L/R` (chunky cel-shaded Gacha laced explorer boots)
/// Plus 5-layer modular hair (Rear, Back, Side Locks, Bangs w/ Gacha halo sheen,
/// bouncy Ahoge + Star Clip + Explorer Hat), 2-bone IK, spring physics, and an
/// optional live `explodeParts` mode that separates all 15 parts like a Gacha
/// sprite sheet for direct inspection!
class NumiGachaLifeRig extends StatefulWidget {
  const NumiGachaLifeRig({
    super.key,
    required this.ekspresi,
    required this.lemari,
    required this.config,
    this.jumpTriggerEpoch = 0,
    this.explodeParts = false,
    this.showAnatomyBaseOnly = false,
    this.onTapNumi,
    this.onTelemetry,
  });

  final EkspresiMaskot ekspresi;
  final NumiWardrobeState lemari;
  final NumiStageConfig config;
  final int jumpTriggerEpoch;

  /// Smoothly animates all 15 modular Gacha Life parts apart into the classic
  /// Gacha part-sheet view so users can verify every joint & piece!
  final bool explodeParts;

  /// Optional bare base-body preview (for anatomy sheet audit).
  final bool showAnatomyBaseOnly;

  final ValueChanged<NumiTapEvent>? onTapNumi;
  final ValueChanged<NumiStageTelemetry>? onTelemetry;

  @override
  State<NumiGachaLifeRig> createState() => _NumiGachaLifeRigState();
}

class _NumiGachaLifeRigState extends State<NumiGachaLifeRig>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  double _time = 0.0;
  Duration? _lastElapsed;

  Offset _lookTarget = Offset.zero;
  final _GachaSpring1D _lookX = _GachaSpring1D(0, frequency: 3.4, damping: 0.72);
  final _GachaSpring1D _lookY = _GachaSpring1D(0, frequency: 3.4, damping: 0.72);
  double _dragPullTargetX = 0.0;
  double _dragPullTargetY = 0.0;
  final _GachaSpring1D _dragX = _GachaSpring1D(0, frequency: 4.0, damping: 0.42);
  final _GachaSpring1D _dragY = _GachaSpring1D(0, frequency: 4.2, damping: 0.46);

  final _GachaSpring1D _hairLagX =
      _GachaSpring1D(0, frequency: 3.4, damping: 0.44);
  final _GachaSpring1D _hairLagY =
      _GachaSpring1D(0, frequency: 3.6, damping: 0.40);
  final _GachaSpring1D _lanternSwing =
      _GachaSpring1D(0, frequency: 2.3, damping: 0.34);
  final _GachaSpring1D _scarfFlutter =
      _GachaSpring1D(0, frequency: 3.8, damping: 0.42);
  final _GachaSpring1D _squashSpring = _GachaSpring1D(
    1.0,
    frequency: 5.5,
    damping: 0.46,
    response: 0.32,
  );
  late final _GachaSpring1D _explodeSpring = _GachaSpring1D(
    widget.explodeParts ? 1.0 : 0.0,
    frequency: 3.2,
    damping: 0.68,
  );

  double _physJumpY = 0.0;
  double _physVelY = 0.0;
  double _crouchTimer = 0.0;
  double _laughTimer = 0.0;
  double _prevTotalY = 0.0;
  double _prevTorsoX = 0.0;

  _GachaRigState _rig = _GachaRigState.neutral();

  @override
  void initState() {
    super.initState();
    _ticker.addListener(_stepPhysics);
    WidgetsBinding.instance.addPostFrameCallback((_) => _emitTelemetry());
  }

  @override
  void didUpdateWidget(covariant NumiGachaLifeRig oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.jumpTriggerEpoch != oldWidget.jumpTriggerEpoch) {
      _triggerPhysicsJumpLaugh();
    }
    if (oldWidget.ekspresi != widget.ekspresi) {
      _squashSpring.impulse(-2.0);
      _hairLagY.impulse(-38.0);
      _lanternSwing.impulse(1.6);
    }
    if (oldWidget.ekspresi != widget.ekspresi ||
        oldWidget.lemari != widget.lemari ||
        oldWidget.config != widget.config ||
        oldWidget.explodeParts != widget.explodeParts) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _emitTelemetry());
    }
  }

  void _triggerPhysicsJumpLaugh() {
    if (_physJumpY < 2.0 && _crouchTimer <= 0.0) {
      _crouchTimer = 0.12;
      _squashSpring.impulse(-4.2);
    } else {
      _physVelY = math.max(_physVelY, 440.0);
      _squashSpring.impulse(3.6);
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

    final lx = _lookX.step(_lookTarget.dx, dt);
    final ly = _lookY.step(_lookTarget.dy, dt);
    final dx = _dragX.step(_dragPullTargetX, dt);
    final dy = _dragY.step(_dragPullTargetY, dt);
    _explodeSpring.step(widget.explodeParts ? 1.0 : 0.0, dt);

    var squashTarget = 1.0;
    if (_crouchTimer > 0.0) {
      _crouchTimer -= dt;
      squashTarget = 0.85;
      if (_crouchTimer <= 0.0) {
        _physVelY = 465.0;
        _squashSpring.impulse(5.2);
        _hairLagY.impulse(115.0);
        _lanternSwing.impulse(3.0);
      }
    } else if (_physJumpY > 0.0 || _physVelY > 0.0) {
      const gravity = 1620.0;
      _physJumpY += _physVelY * dt;
      _physVelY -= gravity * dt;
      squashTarget = 1.0 + (_physVelY / 2400.0).clamp(-0.07, 0.13);
      if (_physJumpY <= 0.0) {
        _physJumpY = 0.0;
        final impact = _physVelY.abs();
        _physVelY = 0.0;
        _squashSpring.impulse(-(impact / 98.0).clamp(2.4, 5.8));
        _hairLagY.impulse(-impact * 0.24);
        _lanternSwing.impulse(-2.6);
      }
    }

    if (_laughTimer > 0.0) {
      _laughTimer = math.max(0.0, _laughTimer - dt);
    }

    final desired = _computeGachaTargets(
      t: _time,
      ekspresi: widget.ekspresi,
      sedangBicara: widget.config.sedangBicara,
      physJumpY: _physJumpY,
      crouchAmt: (_crouchTimer / 0.12).clamp(0.0, 1.0),
      laughAmt: (_laughTimer / 0.35).clamp(0.0, 1.0),
      dragX: dx,
      dragY: dy,
      lookX: lx,
      lookY: ly,
    );

    final blendAlpha = 1.0 - math.exp(-dt * 14.5);
    _rig = _GachaRigState.lerp(_rig, desired, blendAlpha);

    final totalY = _rig.jumpY + dy * 14.0;
    final bodyVelY = (totalY - _prevTotalY) / dt;
    final torsoX = dx * 24.0 + _rig.torsoLean * 42.0;
    final bodyVelX = (torsoX - _prevTorsoX) / dt;
    _prevTotalY = totalY;
    _prevTorsoX = torsoX;

    final breathSq = squashTarget + math.sin(_time * 2.5) * 0.013;
    _squashSpring.step(breathSq, dt);
    _hairLagX.step((-bodyVelX * 0.042 - _rig.headTilt * 15.0).clamp(-16, 16), dt);
    _hairLagY.step((-bodyVelY * 0.030).clamp(-15, 15), dt);
    _lanternSwing.step(
      (-bodyVelX * 0.008 + _rig.torsoLean * 1.1 + math.sin(_time * 2.8) * 0.08)
          .clamp(-0.65, 0.65),
      dt,
    );
    _scarfFlutter.step(
      (math.sin(_time * 3.7) * 2.8 - bodyVelX * 0.028 + bodyVelY * 0.014)
          .clamp(-11, 11),
      dt,
    );
  }

  void _emitTelemetry() {
    if (!mounted) return;
    widget.onTelemetry?.call(
      NumiStageTelemetry(
        backendLabel: widget.explodeParts
            ? 'Numi Gacha Life (15 Part Bedah)'
            : 'Numi Gacha Life (15-Part Modular IK)',
        loadMs: 4,
        ready: true,
        activeState: widget.ekspresi.name,
        factoryLabel: '15-Part Cutout + 2-Bone IK',
        note: 'Gacha Life 3/4 Modular Parts + Colored Lineart + Swappable Hands',
      ),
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
        final boxSize = Size(constraints.maxWidth, constraints.maxHeight);
        return MouseRegion(
          onHover: (e) => _updateLook(e.localPosition, boxSize),
          onExit: (_) => _lookTarget = Offset.zero,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onPanUpdate: (d) {
              _updateLook(d.localPosition, boxSize);
              _dragPullTargetX = ((d.localPosition.dx / boxSize.width) * 2.0 - 1.0)
                  .clamp(-0.85, 0.85);
              _dragPullTargetY =
                  (((d.localPosition.dy / boxSize.height) * 2.0 - 1.0) * 0.55)
                      .clamp(-0.45, 0.45);
            },
            onPanEnd: (_) {
              _dragPullTargetX = 0.0;
              _dragPullTargetY = 0.0;
              _lookTarget = Offset.zero;
              _squashSpring.impulse(2.3);
            },
            onTapDown: (d) {
              _updateLook(d.localPosition, boxSize);
              _triggerPhysicsJumpLaugh();
              widget.onTapNumi?.call(
                const NumiTapEvent(source: 'numi_gacha_life_modular'),
              );
            },
            child: AnimatedBuilder(
              animation: _ticker,
              builder: (context, _) {
                final sqY = _squashSpring.value.clamp(0.78, 1.22);
                final sqX = 1.0 / math.sqrt(sqY);
                return CustomPaint(
                  size: boxSize,
                  painter: _GachaLifePainter(
                    rig: _rig,
                    time: _time,
                    look: Offset(_lookX.value, _lookY.value),
                    dragOffset: Offset(_dragX.value, _dragY.value),
                    squashX: sqX,
                    squashY: sqY,
                    hairLag: Offset(_hairLagX.value, _hairLagY.value),
                    lanternAngle: _lanternSwing.value,
                    scarfFlutter: _scarfFlutter.value,
                    explode: _explodeSpring.value.clamp(0.0, 1.0),
                    showAnatomyBaseOnly: widget.showAnatomyBaseOnly,
                    lemari: widget.lemari,
                    ekspresi: widget.ekspresi,
                    intensitasPijar: widget.config.intensitasPijar,
                    sparkleBurst: math.max(
                      (_laughTimer / 0.8).clamp(0.0, 1.0),
                      (widget.ekspresi == EkspresiMaskot.senang ||
                              widget.ekspresi == EkspresiMaskot.semangat)
                          ? 0.65
                          : 0.0,
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Rig State & Expression Pose Targets
// ---------------------------------------------------------------------------

class _GachaRigState {
  const _GachaRigState({
    required this.jumpY,
    required this.hipDropY,
    required this.torsoLean,
    required this.headTilt,
    required this.headBobY,
    required this.handL,
    required this.handR,
    required this.elbowBendL,
    required this.elbowBendR,
    required this.handPoseL,
    required this.handPoseR,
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

  final Offset handL;
  final Offset handR;
  final double elbowBendL;
  final double elbowBendR;
  final _GachaHandPose handPoseL;
  final _GachaHandPose handPoseR;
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

  factory _GachaRigState.neutral() => const _GachaRigState(
    jumpY: 0,
    hipDropY: 0,
    torsoLean: 0,
    headTilt: 0,
    headBobY: 0,
    handL: Offset(-36, 11),
    handR: Offset(34, 11),
    elbowBendL: 1.0,
    elbowBendR: -1.0,
    handPoseL: _GachaHandPose.relaxed,
    handPoseR: _GachaHandPose.relaxed,
    footL: Offset(-16, 0),
    footR: Offset(15, 0),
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
    mouthSmile: 0.62,
    mouthWidth: 0.92,
    mouthShiftX: 0,
    blushStrength: 0.72,
    gazeBiasX: 0,
    gazeBiasY: 0,
  );

  static _GachaRigState lerp(_GachaRigState a, _GachaRigState b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    Offset lo(Offset x, Offset y) => Offset(l(x.dx, y.dx), l(x.dy, y.dy));
    return _GachaRigState(
      jumpY: l(a.jumpY, b.jumpY),
      hipDropY: l(a.hipDropY, b.hipDropY),
      torsoLean: l(a.torsoLean, b.torsoLean),
      headTilt: l(a.headTilt, b.headTilt),
      headBobY: l(a.headBobY, b.headBobY),
      handL: lo(a.handL, b.handL),
      handR: lo(a.handR, b.handR),
      elbowBendL: b.elbowBendL,
      elbowBendR: b.elbowBendR,
      handPoseL: b.handPoseL,
      handPoseR: b.handPoseR,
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

_GachaRigState _computeGachaTargets({
  required double t,
  required EkspresiMaskot ekspresi,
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

  final blinkCycle = t % 3.4;
  final autoBlink = blinkCycle > 3.18
      ? math.sin(((blinkCycle - 3.18) / 0.22).clamp(0.0, 1.0) * math.pi)
      : 0.0;

  var jumpY = physJumpY;
  var hipDropY = crouchAmt * 13.0 + breath * 1.6;
  var torsoLean = sway * 0.022 + dragX * 0.15 + lookX * 0.03;
  var headTilt = sway * 0.036 + dragX * 0.11;
  var headBobY = breath * 1.6 + dragY * 3.8;

  // Classic Gacha Life relaxed 3/4 stance (elbows gently out, fingers open!)
  var handL = Offset(-36 - breath * 1.6, 11 + sway * 2.4);
  var handR = Offset(34 + breath * 1.6, 11 - sway * 2.4);
  var elbowBendL = 1.0;
  var elbowBendR = -1.0;
  var handPoseL = _GachaHandPose.relaxed;
  var handPoseR = _GachaHandPose.relaxed;

  var footL = const Offset(-16.5, 0);
  var footR = const Offset(15.5, 0);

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
    case EkspresiMaskot.idle:
      break;

    case EkspresiMaskot.senang:
      final cyc = (t * 1.15) % 1.0;
      double airArc = 0.0;
      if (cyc < 0.14) {
        final u = math.sin((cyc / 0.14) * math.pi);
        hipDropY += 12.0 * u;
        handL = const Offset(-38, 13);
        handR = const Offset(36, 13);
      } else if (cyc < 0.82) {
        airArc = math.sin(((cyc - 0.14) / 0.68) * math.pi);
        jumpY = math.max(jumpY, 44.0 * airArc);
        handL = Offset(-46 - 8 * airArc, -94 * airArc + 8 * (1 - airArc));
        handR = Offset(46 + 8 * airArc, -94 * airArc + 8 * (1 - airArc));
        elbowBendL = -1.0;
        elbowBendR = 1.0;
        handPoseL = _GachaHandPose.openWave;
        handPoseR = _GachaHandPose.openWave;
        footL = Offset(-24 - 6 * airArc, -18 * airArc);
        footR = Offset(24 + 6 * airArc, -18 * airArc);
      } else {
        final u = math.sin(((cyc - 0.82) / 0.18) * math.pi);
        hipDropY += 8.0 * u;
        handL = const Offset(-44, -18);
        handR = const Offset(44, -18);
      }
      torsoLean += math.sin(t * 4.5) * 0.045;
      headTilt += math.sin(t * 4.5) * 0.075;
      happyEyeArc = 0.96;
      browLY = 4.5;
      browRY = 4.5;
      browLTilt = -0.12;
      browRTilt = 0.12;
      mouthOpen = 0.76 + 0.24 * math.sin(t * 14.0).abs();
      mouthSmile = 1.0;
      mouthWidth = 1.20;
      blush = 1.0;

    case EkspresiMaskot.berpikir:
      // Pointing finger tapped delicately right beneath the 3/4 chin edge!
      torsoLean += -0.04;
      headTilt += -0.12 + sway * 0.03;
      handL = const Offset(-32, 12);
      handR = const Offset(19, -49);
      elbowBendR = 1.0;
      handPoseR = _GachaHandPose.point;
      lidL = math.max(autoBlink, 0.30);
      lidR = autoBlink;
      browLY = -2.0;
      browRY = 4.8;
      browLTilt = 0.15;
      browRTilt = -0.18;
      mouthOpen = 0.04;
      mouthSmile = -0.05;
      mouthWidth = 0.58;
      mouthShiftX = 5.0;
      gazeX = 0.35;
      gazeY = -0.45;
      blush = 0.52;

    case EkspresiMaskot.semangat:
      final beat = math.sin(t * 6.0);
      final hop = beat.abs();
      jumpY = math.max(jumpY, 17.0 * hop);
      torsoLean += beat * 0.065;
      headTilt += -beat * 0.055;
      final lUp = math.max(0.0, beat);
      final rUp = math.max(0.0, -beat);
      handL = Offset(-42 - 6 * lUp, 10 - 94 * lUp);
      handR = Offset(42 + 6 * rUp, 10 - 94 * rUp);
      elbowBendL = lUp > 0.3 ? -1.0 : 1.0;
      elbowBendR = rUp > 0.3 ? 1.0 : -1.0;
      handPoseL = lUp > 0.2 ? _GachaHandPose.fist : _GachaHandPose.relaxed;
      handPoseR = rUp > 0.2 ? _GachaHandPose.fist : _GachaHandPose.relaxed;
      footL = Offset(-20, -10 * lUp);
      footR = Offset(20, -10 * rUp);
      starEyes = 1.0;
      browLY = 4.6;
      browRY = 4.6;
      browLTilt = -0.14;
      browRTilt = 0.14;
      mouthOpen = 0.72 + 0.18 * hop;
      mouthSmile = 0.96;
      mouthWidth = 1.15;
      blush = 0.92;

    case EkspresiMaskot.sedih:
      hipDropY += 6.0;
      headBobY += 4.5;
      headTilt += 0.05 * sway;
      handL = const Offset(-28, 16);
      handR = const Offset(28, 16);
      footL = const Offset(-15, 0);
      footR = const Offset(15, 0);
      lidL = 0.0;
      lidR = 0.0;
      browLY = 2.4;
      browRY = 2.4;
      browLTilt = -0.32;
      browRTilt = 0.32;
      mouthOpen = 0.0;
      mouthSmile = -0.88;
      mouthWidth = 0.74;
      gazeY = 0.35;
      blush = 0.45;

    case EkspresiMaskot.mengantuk:
      final yawn = 0.5 + 0.5 * math.sin(t * 1.8);
      final nod = math.sin(t * 1.5);
      hipDropY += 5.0;
      torsoLean += 0.055 + 0.035 * nod;
      headTilt += 0.18 + 0.07 * nod;
      headBobY += 4.0 + 2.8 * nod;
      handL = Offset(-18 + math.sin(t * 3.0) * 2.5, -56 + nod * 2.8);
      handR = const Offset(30, 15);
      elbowBendL = -1.0;
      handPoseL = _GachaHandPose.fist;
      lidL = 0.58 + 0.14 * yawn;
      lidR = 0.58 + 0.14 * yawn;
      browLY = -2.4;
      browRY = -2.4;
      browLTilt = -0.10;
      browRTilt = 0.10;
      mouthOpen = 0.24 + 0.56 * yawn;
      mouthSmile = 0.0;
      mouthWidth = 0.48;
      gazeY = 0.22;
      blush = 0.58;

    case EkspresiMaskot.bangga:
      hipDropY -= 2.0;
      headBobY -= 2.0;
      headTilt += -0.04 + sway * 0.025;
      handL = const Offset(-23, -3);
      handR = const Offset(22, -3);
      elbowBendL = 1.0;
      elbowBendR = -1.0;
      handPoseL = _GachaHandPose.hipRest;
      handPoseR = _GachaHandPose.hipRest;
      footL = const Offset(-19, 0);
      footR = const Offset(19, 0);
      lidL = math.max(autoBlink, 0.14);
      lidR = math.max(autoBlink, 0.14);
      lidSlant = -0.10;
      browLY = 2.4;
      browRY = 4.4;
      browLTilt = 0.12;
      browRTilt = -0.15;
      mouthOpen = 0.0;
      mouthSmile = 0.85;
      mouthWidth = 0.90;
      mouthShiftX = 4.5;
      blush = 0.78;
  }

  if (physJumpY > 1.0 || laughAmt > 0.02) {
    final air = (physJumpY / 68.0).clamp(0.0, 1.0);
    if (air > 0.05) {
      handL = Offset.lerp(handL, const Offset(-52, -92), air)!;
      handR = Offset.lerp(handR, const Offset(52, -92), air)!;
      elbowBendL = -1.0;
      elbowBendR = 1.0;
      handPoseL = _GachaHandPose.openWave;
      handPoseR = _GachaHandPose.openWave;
      footL = Offset.lerp(footL, const Offset(-28, -22), air)!;
      footR = Offset.lerp(footR, const Offset(28, -22), air)!;
    }
    if (laughAmt > 0.05) {
      happyEyeArc = math.max(happyEyeArc, laughAmt);
      mouthOpen = math.max(
        mouthOpen,
        (0.75 + 0.25 * math.sin(t * 16.0).abs()) * laughAmt,
      );
      mouthSmile = ui.lerpDouble(mouthSmile, 1.0, laughAmt)!;
      mouthWidth = ui.lerpDouble(mouthWidth, 1.22, laughAmt)!;
      browLY = math.max(browLY, 5.0 * laughAmt);
      browRY = math.max(browRY, 5.0 * laughAmt);
      blush = math.max(blush, laughAmt);
    }
  }

  if (sedangBicara) {
    final talkA = 0.5 + 0.5 * math.sin(t * 14.0);
    final talkB = 0.5 + 0.5 * math.sin(t * 21.5 + 1.1);
    final openAmt = (0.18 + 0.62 * talkA * talkB).clamp(0.0, 0.85);
    mouthOpen = math.max(mouthOpen, openAmt);
    mouthWidth = ui.lerpDouble(0.68, 1.06, talkA)!;
    headTilt += math.sin(t * 7.0) * 0.025;
  }

  return _GachaRigState(
    jumpY: jumpY,
    hipDropY: hipDropY,
    torsoLean: torsoLean,
    headTilt: headTilt,
    headBobY: headBobY,
    handL: handL,
    handR: handR,
    elbowBendL: elbowBendL,
    elbowBendR: elbowBendR,
    handPoseL: handPoseL,
    handPoseR: handPoseR,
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
// Precision Gacha Life 15-Part Painter (Colored Lineart + Rounded Ball Sockets)
// ---------------------------------------------------------------------------

class _GachaPalette {
  const _GachaPalette({
    required this.vestLight,
    required this.vestMid,
    required this.vestDark,
    required this.vestLine,
    required this.pantsLight,
    required this.pantsMid,
    required this.pantsDark,
    required this.pantsLine,
    required this.hasGoldStars,
  });

  final Color vestLight, vestMid, vestDark, vestLine;
  final Color pantsLight, pantsMid, pantsDark, pantsLine;
  final bool hasGoldStars;
}

class _GachaLifePainter extends CustomPainter {
  const _GachaLifePainter({
    required this.rig,
    required this.time,
    required this.look,
    required this.dragOffset,
    required this.squashX,
    required this.squashY,
    required this.hairLag,
    required this.lanternAngle,
    required this.scarfFlutter,
    required this.explode,
    required this.showAnatomyBaseOnly,
    required this.lemari,
    required this.ekspresi,
    required this.intensitasPijar,
    required this.sparkleBurst,
  });

  final _GachaRigState rig;
  final double time;
  final Offset look;
  final Offset dragOffset;
  final double squashX;
  final double squashY;
  final Offset hairLag;
  final double lanternAngle;
  final double scarfFlutter;
  final double explode;
  final bool showAnatomyBaseOnly;
  final NumiWardrobeState lemari;
  final EkspresiMaskot ekspresi;
  final double intensitasPijar;
  final double sparkleBurst;

  // Authentic Gacha Life soft warm palette & tinted colored lineart!
  static const _skinHi = Color(0xFFFFE5CC);
  static const _skinMid = Color(0xFFF6CBA6);
  static const _skinShade = Color(0xFFE3A982);
  static const _skinLine = Color(0xFF9F665B); // Signature soft rose-brown Gacha skin outline!

  static const _sleeveHi = Color(0xFFFFFAF0);
  static const _sleeveMid = Color(0xFFF5E9D6);
  static const _sleeveLine = Color(0xFF9C846E);

  static const _hairHi = Color(0xFF6B4839);
  static const _hairMid = Color(0xFF472C22);
  static const _hairDark = Color(0xFF2E1B14);
  static const _hairLine = Color(0xFF281610);

  _GachaPalette get _palette => switch (lemari.tema) {
    TemaPakaian.telukPagi => const _GachaPalette(
      vestLight: Color(0xFF91BCB2),
      vestMid: Color(0xFF6E9990),
      vestDark: Color(0xFF517870),
      vestLine: Color(0xFF395953),
      pantsLight: Color(0xFFBEB58E),
      pantsMid: Color(0xFF9E946C),
      pantsDark: Color(0xFF7D7450),
      pantsLine: Color(0xFF5A5236),
      hasGoldStars: false,
    ),
    TemaPakaian.pulauPelangi => const _GachaPalette(
      vestLight: Color(0xFFE58672),
      vestMid: Color(0xFFC96451),
      vestDark: Color(0xFF9F4839),
      vestLine: Color(0xFF753025),
      pantsLight: Color(0xFF4CA2B3),
      pantsMid: Color(0xFF348494),
      pantsDark: Color(0xFF236473),
      pantsLine: Color(0xFF184854),
      hasGoldStars: false,
    ),
    TemaPakaian.lautanBintang => const _GachaPalette(
      vestLight: Color(0xFF5A73BA),
      vestMid: Color(0xFF3B5191),
      vestDark: Color(0xFF26386B),
      vestLine: Color(0xFF1B284F),
      pantsLight: Color(0xFF42568C),
      pantsMid: Color(0xFF2D3E6B),
      pantsDark: Color(0xFF1F2B4D),
      pantsLine: Color(0xFF151E38),
      hasGoldStars: true,
    ),
  };

  Paint _line(Color color, [double width = 2.1]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    // Crisp tall framing in normal/comparison view; expands smoothly in Exploded view!
    final padFactor = 1.0 + explode * 0.36;
    final unit = math
        .min(size.width / (235.0 * padFactor), size.height / (355.0 * padFactor))
        .clamp(0.40, 1.65);
    final groundCenter = Offset(
      size.width * 0.5,
      size.height * (0.90 - explode * 0.07),
    );

    canvas.save();
    canvas.translate(groundCenter.dx, groundCenter.dy);
    canvas.scale(unit, unit);

    // 1. Soft ground shadow (fades cleanly in Exploded Sheet mode)
    final jumpRatio = (rig.jumpY / 64.0).clamp(0.0, 1.0);
    final shAlpha = (0.22 * (1.0 - 0.48 * jumpRatio)) * (1.0 - explode * 0.85);
    if (shAlpha > 0.01) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(dragOffset.dx * 10, 4),
          width: 96.0 * (1.0 - 0.34 * jumpRatio) * squashX,
          height: 20.0 * (1.0 - 0.28 * jumpRatio),
        ),
        Paint()
          ..color = Color.fromRGBO(56, 38, 24, shAlpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // 2. Character root (jump + elastic drag + squash-and-stretch)
    canvas.save();
    canvas.translate(dragOffset.dx * 14.0, -rig.jumpY + dragOffset.dy * 10.0);
    canvas.scale(squashX, squashY);

    // Gacha Life 3/4 Chibi Proportions (exact match to media_1796355061539_eefa1bc8.jpg!):
    // - Hip origin: y = -104 (legs length = 48 thigh + 46 calf = 94, feet at y = -10..+2)
    // - Sculpted 3/4 torso: y = -104 -> shoulders y = -158 (height 54) + integrated neck to -168
    // - 3/4 chibi head: y = -168 -> crown y = -266 (height ~98)
    final hipOrigin = Offset(0, -104 + rig.hipDropY);

    // Layer A: Back-most accessories (`Backpack` + `Rear Hair`)
    if (!showAnatomyBaseOnly && lemari.pakaiRanselPeta) {
      canvas.save();
      canvas.translate(hipOrigin.dx, hipOrigin.dy);
      canvas.rotate(rig.torsoLean);
      _drawGachaBackpack(canvas);
      canvas.restore();
    }

    // Layer B: Articulated Modular Legs (Thigh -> Knee Blush -> Calf -> Boot!)
    // Exact 6 independent leg parts + 2 knee-blush pivots!
    _drawGachaModularLeg(
      canvas,
      hipOrigin + const Offset(-13.0, 2),
      rig.footL + const Offset(0, -10),
      isLeft: true,
    );
    _drawGachaModularLeg(
      canvas,
      hipOrigin + const Offset(12.5, 2),
      rig.footR + const Offset(0, -10),
      isLeft: false,
    );

    // Layer C: Torso Hierarchy + Modular Arms (UpperArm -> Forearm -> Swappable Hand!)
    canvas.save();
    canvas.translate(hipOrigin.dx, hipOrigin.dy);
    canvas.rotate(rig.torsoLean);

    // Subtle 3/4 Gacha shoulder sockets (left slightly wider, right tucked in)
    const shL = Offset(-16.5, -50);
    const shR = Offset(15.5, -50);

    final lArmFront = rig.handL.dy < -18 || rig.handL.dx > -26;
    final rArmFront = rig.handR.dy < -18 || rig.handR.dx < 26;

    if (!lArmFront) {
      _drawGachaModularArm(
        canvas,
        shL,
        rig.handL,
        rig.elbowBendL,
        rig.handPoseL,
        isLeft: true,
      );
    }
    if (!rArmFront) {
      _drawGachaModularArm(
        canvas,
        shR,
        rig.handR,
        rig.elbowBendR,
        rig.handPoseR,
        isLeft: false,
      );
    }

    // Modular Part #2: Sculpted 3/4 Gacha Torso + Integrated Neck + Tailored Vest
    _drawGachaTorsoAndOutfit(canvas);

    // Swinging Waist Lantern (`acc_lentera_pijar`)
    if (!showAnatomyBaseOnly && lemari.pakaiLenteraPijar) {
      _drawGachaLantern(canvas);
    }

    // Modular Part #1: 3/4 Gacha Head + 5-Layer Hair + Approved Eyes & Mouth!
    canvas.save();
    canvas.translate(0, -59 + rig.headBobY - explode * 26.0);
    canvas.rotate(rig.headTilt + look.dx * 0.055 + hairLag.dx * 0.003);
    _drawGachaHeadAndHair(canvas);
    canvas.restore();

    if (lArmFront) {
      _drawGachaModularArm(
        canvas,
        shL,
        rig.handL,
        rig.elbowBendL,
        rig.handPoseL,
        isLeft: true,
      );
    }
    if (rArmFront) {
      _drawGachaModularArm(
        canvas,
        shR,
        rig.handR,
        rig.elbowBendR,
        rig.handPoseR,
        isLeft: false,
      );
    }

    canvas.restore(); // end torso
    canvas.restore(); // end character root

    // Layer D: Living orbiting `Pijar` firefly + celebration sparkles!
    if (!showAnatomyBaseOnly) {
      _drawLivingPijar(canvas);
    }

    canvas.restore();
  }

  // -------------------------------------------------------------------------
  // MODULAR LEG: 3 Independent Parts (`Thigh` -> `Knee Blush` -> `Calf` -> `Boot`)
  // -------------------------------------------------------------------------

  void _drawGachaModularLeg(
    Canvas canvas,
    Offset hip,
    Offset footTarget, {
    required bool isLeft,
  }) {
    // Exact sum = 92.0 matching standing hip(-102) -> ankle(-10) distance so
    // standing posture is sleek & straight, while crouch/jump bends cleanly!
    const thighLen = 46.0;
    const calfLen = 46.0;
    final (knee, ankle) = _gachaSolve2BoneIK(
      hip,
      footTarget,
      thighLen,
      calfLen,
      isLeft ? 1.0 : -1.0,
    );

    final thighAng =
        math.atan2(knee.dy - hip.dy, knee.dx - hip.dx) - math.pi * 0.5;
    final calfAng =
        math.atan2(ankle.dy - knee.dy, ankle.dx - knee.dx) - math.pi * 0.5;

    final side = isLeft ? -1.0 : 1.0;
    // Exact zero-overlap Gacha Life 15-Part sheet layout when exploded!
    final thighOff = Offset(side * explode * 44.0, explode * 34.0);
    final kneeBlushOff = Offset(side * explode * 26.0, explode * 22.0);
    final calfOff = Offset(side * explode * 10.0, explode * 44.0);

    // 1. CALF + SOCK + BOOT PART
    canvas.save();
    canvas.translate(knee.dx + calfOff.dx, knee.dy + calfOff.dy);
    canvas.rotate(calfAng);
    _drawGachaCalfAndBootPart(canvas, calfLen, isLeft: isLeft);
    canvas.restore();

    // 2. THIGH + EXPLORER SHORTS/PANTS CUFF PART
    canvas.save();
    canvas.translate(hip.dx + thighOff.dx, hip.dy + thighOff.dy);
    canvas.rotate(thighAng);
    _drawGachaThighPart(canvas, thighLen, isLeft: isLeft);
    canvas.restore();

    // 3. SEAMLESS GACHA SKIN JOINT BLEND (hides internal capsule seam when
    // assembled `explode == 0`, fades out smoothly to reveal cut-outs on explode!)
    final seamHide = (1.0 - explode * 2.2).clamp(0.0, 1.0);
    if (seamHide > 0.01) {
      canvas.save();
      canvas.translate(knee.dx, knee.dy);
      canvas.rotate((thighAng + calfAng) * 0.5);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 1.0), width: 15.6, height: 11.5),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(-8, 0),
            const Offset(8, 0),
            [
              _skinHi.withValues(alpha: seamHide),
              _skinMid.withValues(alpha: seamHide),
              _skinShade.withValues(alpha: seamHide),
            ],
            const [0.0, 0.58, 1.0],
          ),
      );
      canvas.restore();
    }

    // 4. SIGNATURE GACHA KNEE BLUSH + 2 TINY WHITE SHINE DOTS right at knee joint!
    final kbPos = knee + kneeBlushOff + Offset(side * 0.5, 2.2);
    canvas.drawCircle(
      kbPos,
      7.2,
      Paint()
        ..color = const Color(0x52E2897A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );
    canvas.drawCircle(
      kbPos + const Offset(0, -1.6),
      1.15,
      Paint()..color = const Color(0xEEFFFFFF),
    );
    canvas.drawCircle(
      kbPos + const Offset(0, 1.8),
      0.95,
      Paint()..color = const Color(0xDDFFFFFF),
    );
  }

  /// Sculpted tapered Gacha Thigh part (exact pill-socket silhouette from sheet!)
  void _drawGachaThighPart(Canvas canvas, double len, {required bool isLeft}) {
    // Bare sculpted skin thigh base (rounded hip socket at y=0, rounded knee at y=len)
    final thighPath = Path()
      ..moveTo(-11.2, 0)
      ..cubicTo(-12.2, len * 0.35, -10.4, len * 0.80, -8.5, len)
      ..quadraticBezierTo(0, len + 5.8, 8.5, len)
      ..cubicTo(10.4, len * 0.80, 12.2, len * 0.35, 11.2, 0)
      ..quadraticBezierTo(0, -6.5, -11.2, 0)
      ..close();

    canvas.drawPath(
      thighPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-11, 0),
          const Offset(11, 0),
          const [_skinHi, _skinMid, _skinShade],
          const [0.0, 0.58, 1.0],
        ),
    );
    canvas.drawPath(thighPath, _line(_skinLine, 2.0));

    if (showAnatomyBaseOnly) return;

    // Tailored Gacha Explorer Shorts/Trousers covering upper 82% of thigh,
    // ending with a cute rolled cuff right above the blushing knee!
    final shortLen = len * 0.82;
    final shortsPath = Path()
      ..moveTo(-13.4, -4)
      ..cubicTo(-14.6, shortLen * 0.45, -13.6, shortLen * 0.82, -12.6, shortLen)
      ..quadraticBezierTo(0, shortLen + 4.0, 12.6, shortLen)
      ..cubicTo(13.6, shortLen * 0.82, 14.6, shortLen * 0.45, 13.4, -4)
      ..quadraticBezierTo(0, -9.0, -13.4, -4)
      ..close();

    canvas.drawPath(
      shortsPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-14, 0),
          const Offset(14, 0),
          [_palette.pantsLight, _palette.pantsMid, _palette.pantsDark],
          const [0.0, 0.56, 1.0],
        ),
    );
    // Crisp Gacha rolled trouser cuff band
    final cuffRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(-13.2, shortLen - 6.0, 13.2, shortLen + 1.5),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(cuffRect, Paint()..color = _palette.pantsLight);
    canvas.drawRRect(cuffRect, _line(_palette.pantsLine, 1.7));
    canvas.drawPath(shortsPath, _line(_palette.pantsLine, 2.0));

    if (_palette.hasGoldStars && !isLeft) {
      _drawStar(canvas, const Offset(3, 18), 3.6, const Color(0xFFFFDE7D));
    }
  }

  /// Sculpted Gacha Calf + Knee Sock + Chunky Laced Explorer Boot!
  void _drawGachaCalfAndBootPart(
    Canvas canvas,
    double len, {
    required bool isLeft,
  }) {
    final s = isLeft ? 1.0 : -1.0;
    // Exact gently curved Gacha lower leg silhouette (wide soft calf -> slim ankle!)
    final calfPath = Path()
      ..moveTo(-8.4, -3)
      ..cubicTo(-10.2, len * 0.28, -9.2, len * 0.65, -6.5, len)
      ..quadraticBezierTo(0, len + 7.0, 6.8, len)
      ..cubicTo(9.0, len * 0.65, 9.6, len * 0.28, 8.4, -3)
      ..quadraticBezierTo(0, -8.2, -8.4, -3)
      ..close();

    canvas.drawPath(
      calfPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-9, 0),
          const Offset(9, 0),
          const [_skinHi, _skinMid, _skinShade],
          const [0.0, 0.58, 1.0],
        ),
    );

    if (showAnatomyBaseOnly) {
      // Bare chibi foot with cute Gacha peach toe tint + 2 toe creases!
      canvas.save();
      canvas.clipPath(calfPath);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, len + 4), width: 16, height: 10),
        Paint()
          ..color = const Color(0x55E2897A)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.restore();
      canvas.drawPath(calfPath, _line(_skinLine, 2.0));
      canvas.drawLine(
        Offset(-2.6, len + 5.2),
        Offset(-2.8, len + 1.8),
        _line(_skinLine, 1.4),
      );
      canvas.drawLine(
        Offset(2.6, len + 5.2),
        Offset(2.8, len + 1.8),
        _line(_skinLine, 1.4),
      );
      return;
    }

    // Crisp cream explorer socks peeking cleanly above the boots!
    canvas.save();
    canvas.clipPath(calfPath);
    canvas.drawRect(
      Rect.fromLTRB(-12, len * 0.44, 12, len + 10),
      Paint()..color = const Color(0xFFFFF7E8),
    );
    // Cute themed stripe on top of sock!
    canvas.drawRect(
      Rect.fromLTRB(-12, len * 0.46, 12, len * 0.53),
      Paint()..color = _palette.vestMid,
    );
    canvas.restore();
    canvas.drawPath(calfPath, _line(_skinLine, 2.0));

    // Chunky Cel-Shaded Gacha Laced Explorer Boot!
    final bootTopY = len * 0.56;
    final bootPath = Path()
      ..moveTo(-8.8, bootTopY)
      ..lineTo(-9.6, len + 1.5)
      ..cubicTo(-11.2, len + 9.5, -6.5, len + 13.0, 1.5 * s, len + 13.0)
      ..cubicTo(9.5, len + 13.0, 11.4, len + 9.0, 9.6, len + 1.5)
      ..lineTo(8.8, bootTopY)
      ..quadraticBezierTo(0, bootTopY + 3.2, -8.8, bootTopY)
      ..close();

    canvas.drawPath(
      bootPath,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(-10, bootTopY),
          Offset(10, len + 12),
          const [Color(0xFF966343), Color(0xFF704328), Color(0xFF522E1A)],
          const [0.0, 0.58, 1.0],
        ),
    );

    canvas.save();
    canvas.clipPath(bootPath);
    // Thick dark explorer boot sole
    canvas.drawRect(
      Rect.fromLTRB(-14, len + 8.5, 14, len + 16),
      Paint()..color = const Color(0xFF3E2214),
    );
    // Soft glossy Gacha boot toe highlight!
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-2.5, len + 4.5), width: 7.5, height: 3.6),
      Paint()..color = const Color(0x45FFE2C2),
    );
    canvas.restore();

    // Rolled leather boot cuff + twin criss-cross shoe laces!
    final cuff = RRect.fromRectAndRadius(
      Rect.fromLTRB(-9.8, bootTopY - 3.2, 9.8, bootTopY + 3.2),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(cuff, Paint()..color = const Color(0xFFA8734F));
    canvas.drawRRect(cuff, _line(const Color(0xFF4B2B1A), 1.6));

    // Twin warm cream boot straps/laces
    final lacePaint = _line(const Color(0xFFE7C79C), 1.7);
    canvas.drawLine(Offset(-4.5, bootTopY + 6.5), Offset(4.5, bootTopY + 6.5), lacePaint);
    canvas.drawLine(Offset(-5.0, bootTopY + 10.5), Offset(5.0, bootTopY + 10.5), lacePaint);

    canvas.drawPath(bootPath, _line(const Color(0xFF4B2B1A), 2.0));
  }

  // -------------------------------------------------------------------------
  // MODULAR ARM: 3 Independent Parts (`UpperArm` -> `Forearm` -> `Swappable Hand`)
  // -------------------------------------------------------------------------

  void _drawGachaModularArm(
    Canvas canvas,
    Offset shoulder,
    Offset handTarget,
    double elbowBend,
    _GachaHandPose handPose, {
    required bool isLeft,
  }) {
    const upperLen = 31.0;
    const foreLen = 29.0;
    final (elbow, wrist) = _gachaSolve2BoneIK(
      shoulder,
      handTarget,
      upperLen,
      foreLen,
      elbowBend,
    );

    final upperAng =
        math.atan2(elbow.dy - shoulder.dy, elbow.dx - shoulder.dx) -
        math.pi * 0.5;
    final foreAng =
        math.atan2(wrist.dy - elbow.dy, wrist.dx - elbow.dx) - math.pi * 0.5;

    final side = isLeft ? -1.0 : 1.0;
    // Exact zero-overlap Gacha Life sprite-sheet layout when exploded!
    final upperOff = Offset(side * explode * 56.0, -explode * 8.0);
    final foreOff = Offset(side * explode * 24.0, -explode * 2.0);
    final handOff = Offset(side * explode * 44.0, explode * 16.0);

    // 1. UPPER ARM PART (rounded shoulder ball socket + rolled explorer shirt sleeve!)
    canvas.save();
    canvas.translate(shoulder.dx + upperOff.dx, shoulder.dy + upperOff.dy);
    canvas.rotate(upperAng);
    _drawGachaUpperArmPart(canvas, upperLen);
    canvas.restore();

    // 2. FOREARM PART (rounded elbow socket pill pivoting smoothly!)
    canvas.save();
    canvas.translate(elbow.dx + foreOff.dx, elbow.dy + foreOff.dy);
    canvas.rotate(foreAng);
    _drawGachaForearmPart(canvas, foreLen);
    canvas.restore();

    // 3. SWAPPABLE ARTICULATED GACHA HAND PART (thumb + fingers!)
    canvas.save();
    canvas.translate(wrist.dx + handOff.dx, wrist.dy + handOff.dy);
    canvas.rotate(foreAng);
    _drawGachaHandPart(canvas, handPose, isLeft: isLeft);
    canvas.restore();

    // 4. SEAMLESS ELBOW & WRIST SKIN BLEND (hides internal capsule cut lines
    // when assembled, reveals crisp rounded Gacha cutouts when exploded!)
    final seamHide = (1.0 - explode * 2.2).clamp(0.0, 1.0);
    if (seamHide > 0.01) {
      final blendPaint = Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-6, 0),
          const Offset(6, 0),
          [
            _skinHi.withValues(alpha: seamHide),
            _skinMid.withValues(alpha: seamHide),
            _skinShade.withValues(alpha: seamHide),
          ],
          const [0.0, 0.58, 1.0],
        );
      // Seamless elbow cap
      canvas.save();
      canvas.translate(elbow.dx, elbow.dy);
      canvas.rotate((upperAng + foreAng) * 0.5);
      canvas.drawCircle(Offset.zero, 5.2, blendPaint);
      canvas.restore();
      // Seamless wrist cap
      canvas.save();
      canvas.translate(wrist.dx, wrist.dy);
      canvas.rotate(foreAng);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 8.6, height: 6.2),
        blendPaint,
      );
      canvas.restore();
    }
  }

  void _drawGachaUpperArmPart(Canvas canvas, double len) {
    // Rounded-pill upper arm socket
    final armR = RRect.fromRectAndRadius(
      Rect.fromLTRB(-6.8, -5.5, 6.8, len + 5.5),
      const Radius.circular(6.8),
    );
    canvas.drawRRect(
      armR,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-7, 0),
          const Offset(7, 0),
          const [_skinHi, _skinMid, _skinShade],
          const [0.0, 0.58, 1.0],
        ),
    );
    canvas.drawRRect(armR, _line(_skinLine, 1.9));

    if (showAnatomyBaseOnly) return;

    // Crisp Gacha rolled explorer shirt sleeve covering upper 78% of upper arm!
    final slvLen = len * 0.78;
    final sleevePath = Path()
      ..moveTo(-8.2, -4.5)
      ..quadraticBezierTo(-9.4, slvLen * 0.55, -8.8, slvLen)
      ..quadraticBezierTo(0, slvLen + 3.2, 8.8, slvLen)
      ..quadraticBezierTo(9.4, slvLen * 0.55, 8.2, -4.5)
      ..quadraticBezierTo(0, -9.2, -8.2, -4.5)
      ..close();
    canvas.drawPath(
      sleevePath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-9, 0),
          const Offset(9, 0),
          const [_sleeveHi, _sleeveMid, Color(0xFFE6D4BC)],
          const [0.0, 0.60, 1.0],
        ),
    );
    // Crisp rolled cuff band
    final cuff = RRect.fromRectAndRadius(
      Rect.fromLTRB(-9.2, slvLen - 5.2, 9.2, slvLen + 1.4),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(cuff, Paint()..color = _sleeveHi);
    canvas.drawRRect(cuff, _line(_sleeveLine, 1.6));
    canvas.drawPath(sleevePath, _line(_sleeveLine, 1.9));
  }

  void _drawGachaForearmPart(Canvas canvas, double len) {
    // Gently tapered rounded-socket Gacha forearm (matches exact reference shape!)
    final forePath = Path()
      ..moveTo(-6.2, 0)
      ..lineTo(-5.0, len)
      ..quadraticBezierTo(0, len + 4.8, 5.0, len)
      ..lineTo(6.2, 0)
      ..quadraticBezierTo(0, -6.2, -6.2, 0)
      ..close();
    canvas.drawPath(
      forePath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-6, 0),
          const Offset(6, 0),
          const [_skinHi, _skinMid, _skinShade],
          const [0.0, 0.58, 1.0],
        ),
    );
    canvas.drawPath(forePath, _line(_skinLine, 1.9));
  }

  /// True Gacha Life swappable chibi hand with articulated thumb & fingers!
  /// Exact base hand shape mirrors `media_1796355061539_eefa1bc8.jpg`!
  void _drawGachaHandPart(
    Canvas canvas,
    _GachaHandPose pose, {
    required bool isLeft,
  }) {
    canvas.save();
    if (!isLeft) canvas.scale(-1.0, 1.0);

    final fill = Paint()
      ..shader = ui.Gradient.radial(
        const Offset(-1, 4),
        12,
        const [_skinHi, _skinMid, _skinShade],
        const [0.0, 0.65, 1.0],
      );

    final Path p;
    switch (pose) {
      case _GachaHandPose.relaxed:
        // Exact iconic Gacha relaxed hand with separated thumb & tapered fingers!
        p = Path()
          ..moveTo(-4.6, -2.5)
          ..quadraticBezierTo(-8.2, 4.0, -9.8, 10.5)
          ..quadraticBezierTo(-9.0, 13.0, -6.6, 11.2)
          ..quadraticBezierTo(-4.4, 7.6, -2.6, 5.8)
          ..quadraticBezierTo(-2.2, 9.8, -0.4, 13.0)
          ..quadraticBezierTo(1.6, 14.2, 3.0, 11.8)
          ..quadraticBezierTo(4.6, 12.6, 5.6, 10.0)
          ..quadraticBezierTo(6.2, 4.2, 4.6, -2.5)
          ..quadraticBezierTo(0, -5.0, -4.6, -2.5)
          ..close();

      case _GachaHandPose.openWave:
        // Cheerful spread-fingers open Gacha hand (`Senang` jump cheer!)
        p = Path()
          ..moveTo(-4.6, -2.0)
          ..quadraticBezierTo(-9.5, 1.5, -10.4, 7.2)
          ..quadraticBezierTo(-9.0, 9.2, -6.2, 7.4)
          ..lineTo(-4.8, 12.6)
          ..quadraticBezierTo(-2.8, 14.4, -1.2, 11.8)
          ..lineTo(0.8, 13.4)
          ..quadraticBezierTo(3.0, 14.2, 3.8, 11.2)
          ..lineTo(6.4, 10.4)
          ..quadraticBezierTo(8.0, 8.8, 6.2, 4.4)
          ..lineTo(4.6, -2.0)
          ..quadraticBezierTo(0, -4.8, -4.6, -2.0)
          ..close();

      case _GachaHandPose.point:
        // Cute pointing index finger (`Berpikir` chin tap!)
        p = Path()
          ..moveTo(-4.6, -2.0)
          ..quadraticBezierTo(-6.6, 4.0, -5.2, 8.6)
          ..quadraticBezierTo(-3.2, 9.8, -1.6, 8.2)
          ..lineTo(-0.4, 14.2)
          ..quadraticBezierTo(1.4, 15.6, 2.8, 13.2)
          ..lineTo(3.4, 7.6)
          ..quadraticBezierTo(6.8, 6.6, 6.2, 2.8)
          ..lineTo(4.6, -2.0)
          ..quadraticBezierTo(0, -4.6, -4.6, -2.0)
          ..close();

      case _GachaHandPose.fist:
      case _GachaHandPose.hipRest:
        // Snug tucked chibi fist (`Semangat` fist pump / `Bangga` hip rest)
        p = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTRB(-6.2, -2.5, 6.2, 9.8),
              const Radius.circular(5.8),
            ),
          );
    }

    canvas.drawPath(p, fill);
    canvas.drawPath(p, _line(_skinLine, 1.85));

    if (pose == _GachaHandPose.fist || pose == _GachaHandPose.hipRest) {
      // Subtle cute tucked thumb curve inside fist
      canvas.drawArc(
        const Rect.fromLTWH(-4.2, 1.5, 6.2, 5.2),
        -0.4,
        2.3,
        false,
        _line(_skinLine, 1.4),
      );
    }

    canvas.restore();
  }

  // -------------------------------------------------------------------------
  // MODULAR PART #2: Sculpted 3/4 Gacha Torso + Integrated Neck + Explorer Vest
  // -------------------------------------------------------------------------

  void _drawGachaTorsoAndOutfit(Canvas canvas) {
    final shiftX = look.dx * 2.4;

    // Exact sculpted 3/4 Gacha base torso + integrated neck from user's sheet!
    final baseBody = Path()
      // Integrated narrow neck
      ..moveTo(-6.4, -63)
      ..quadraticBezierTo(0, -66, 6.4, -63)
      ..quadraticBezierTo(6.8, -56, 13.5, -52)
      // Gentle 3/4 right chest curve -> slim waist -> rounded right hip
      ..cubicTo(19.5, -48, 22.0, -37, 17.5, -28)
      ..quadraticBezierTo(14.5, -22, 16.5, -16)
      ..cubicTo(21.5, -7, 25.0, 2, 23.0, 8)
      ..quadraticBezierTo(2.0, 15.5, -22.5, 7.5)
      ..cubicTo(-24.5, 1, -20.0, -8, -15.5, -16)
      ..quadraticBezierTo(-13.5, -23, -16.5, -31)
      ..cubicTo(-19.5, -40, -18.5, -49, -13.5, -52)
      ..quadraticBezierTo(-6.8, -56, -6.4, -63)
      ..close();

    canvas.drawPath(
      baseBody,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-20, -60),
          const Offset(22, 8),
          const [_skinHi, _skinMid, _skinShade],
          const [0.0, 0.56, 1.0],
        ),
    );
    // Subtle chin shadow on neck + cute delicate collarbone accent (from Gacha sheet!)
    canvas.drawPath(
      Path()
        ..moveTo(-6.0, -61)
        ..lineTo(6.0, -61)
        ..lineTo(0, -54.5)
        ..close(),
      Paint()..color = const Color(0x55A6644B),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-6.0, -49.5)
        ..quadraticBezierTo(-1.0, -47.2, 0.5, -48.2)
        ..quadraticBezierTo(2.2, -47.2, 6.8, -49.5),
      _line(_skinLine.withValues(alpha: 0.45), 1.25),
    );
    canvas.drawPath(baseBody, _line(_skinLine, 2.0));

    if (showAnatomyBaseOnly) return;

    // Tailored Gacha Explorer Shirt Collar + Sculpted Cel-Shaded Explorer Vest!
    final shirt = Path()
      ..moveTo(-14.5, -52)
      ..quadraticBezierTo(0, -55, 14.5, -52)
      ..cubicTo(20.5, -36, 23.5, -14, 24.5, 6)
      ..quadraticBezierTo(0, 13.5, -24.5, 6)
      ..cubicTo(-23.5, -14, -20.5, -36, -14.5, -52)
      ..close();
    canvas.drawPath(
      shirt,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-18, -50),
          const Offset(18, 6),
          const [_sleeveHi, _sleeveMid],
        ),
    );
    canvas.drawPath(shirt, _line(_sleeveLine, 1.8));

    // Tailored 3/4 Gacha Explorer Vest (follows exact sculpted waist/hip taper!)
    final vest = Path()
      ..moveTo(-14.5, -51.5)
      ..lineTo(-6.5 + shiftX * 0.4, -51.5)
      ..lineTo(shiftX * 0.5, -35.5)
      ..lineTo(6.5 + shiftX * 0.4, -51.5)
      ..lineTo(14.5, -51.5)
      ..cubicTo(20.5, -42, 18.5, -27, 17.5, -18)
      ..cubicTo(22.5, -7, 26.0, 2, 25.5, 8.5)
      ..quadraticBezierTo(1.0, 15.5, -25.5, 8.0)
      ..cubicTo(-26.0, 1.5, -22.0, -8, -17.5, -18)
      ..cubicTo(-18.5, -27, -20.5, -42, -14.5, -51.5)
      ..close();

    canvas.drawPath(
      vest,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-24, -50),
          const Offset(24, 10),
          [_palette.vestLight, _palette.vestMid, _palette.vestDark],
          const [0.0, 0.54, 1.0],
        ),
    );

    if (_palette.hasGoldStars) {
      _drawStar(canvas, Offset(-11 + shiftX, -24), 3.8, const Color(0xFFFFDE7D));
      _drawStar(canvas, Offset(12 + shiftX, -14), 3.2, const Color(0xFFFFDE7D));
    }

    // Center placket seam + 2 gleaming brass buttons
    canvas.drawLine(
      Offset(shiftX, -35.5),
      Offset(shiftX, 11.5),
      _line(_palette.vestLine.withValues(alpha: 0.55), 1.35),
    );
    for (final by in [-27.5, -18.0]) {
      canvas.drawCircle(
        Offset(shiftX + 3.8, by),
        2.6,
        Paint()..color = const Color(0xFFF6C15A),
      );
      canvas.drawCircle(
        Offset(shiftX + 3.8, by),
        2.6,
        _line(const Color(0xFF7D4F18), 1.1),
      );
    }

    // Crossbody leather lantern strap
    if (lemari.pakaiLenteraPijar) {
      final strap = Path()
        ..moveTo(11, -50.5)
        ..quadraticBezierTo(-4, -22, -25, 1)
        ..lineTo(-22, 7)
        ..quadraticBezierTo(0, -17, 15, -48)
        ..close();
      canvas.drawPath(
        strap,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(12, -50),
            const Offset(-24, 5),
            const [Color(0xFFA06740), Color(0xFF704224)],
          ),
      );
      canvas.drawPath(strap, _line(const Color(0xFF4F2D18), 1.5));
    }

    // Tiny wooden ruler & explorer pencil peeking from front pocket
    canvas.save();
    canvas.translate(shiftX, -1);
    canvas.save();
    canvas.translate(-5.8, -9);
    canvas.rotate(-0.16);
    final ruler = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-2.8, -6.5, 5.6, 11),
      const Radius.circular(1.2),
    );
    canvas.drawRRect(ruler, Paint()..color = const Color(0xFFEBC378));
    canvas.drawRRect(ruler, _line(const Color(0xFF6B4820), 1.1));
    canvas.restore();
    canvas.save();
    canvas.translate(5.2, -9);
    canvas.rotate(0.20);
    final pen = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-2.0, -6.5, 4.0, 10),
      const Radius.circular(1.2),
    );
    canvas.drawRRect(pen, Paint()..color = const Color(0xFF427F9C));
    canvas.drawRRect(pen, _line(const Color(0xFF214659), 1.1));
    canvas.restore();
    canvas.restore();

    // Front pocket
    final pocket = RRect.fromRectAndCorners(
      Rect.fromCenter(center: Offset(shiftX, 0), width: 23, height: 13.5),
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
      bottomLeft: const Radius.circular(7),
      bottomRight: const Radius.circular(7),
    );
    canvas.drawRRect(pocket, Paint()..color = _palette.vestMid);
    canvas.drawRRect(pocket, _line(_palette.vestLine, 1.4));

    canvas.drawPath(vest, _line(_palette.vestLine, 2.0));

    // Crisp Gacha cream shirt collar flaps
    final colL = Path()
      ..moveTo(-10.5, -52.5)
      ..lineTo(-1.0, -47.0)
      ..lineTo(-7.5, -42.5)
      ..close();
    final colR = Path()
      ..moveTo(10.5, -52.5)
      ..lineTo(1.0, -47.0)
      ..lineTo(7.5, -42.5)
      ..close();
    canvas.drawPath(colL, Paint()..color = _sleeveHi);
    canvas.drawPath(colR, Paint()..color = _sleeveHi);
    canvas.drawPath(colL, _line(_sleeveLine, 1.4));
    canvas.drawPath(colR, _line(_sleeveLine, 1.4));

    // Fluttering golden-ochre neckerchief
    final scarfPaint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-10, -50),
        const Offset(10, -32),
        const [Color(0xFFF9C45E), Color(0xFFD99030)],
      );
    final tailL = Path()
      ..moveTo(shiftX - 2, -46)
      ..quadraticBezierTo(shiftX - 11, -39, shiftX - 9 + scarfFlutter, -31)
      ..lineTo(shiftX - 2.5 + scarfFlutter * 0.5, -34)
      ..close();
    final tailR = Path()
      ..moveTo(shiftX + 2, -46)
      ..quadraticBezierTo(shiftX + 11, -39, shiftX + 9 + scarfFlutter, -32)
      ..lineTo(shiftX + 2.5 + scarfFlutter * 0.5, -35)
      ..close();
    canvas.drawPath(tailL, scarfPaint);
    canvas.drawPath(tailR, scarfPaint);
    canvas.drawPath(tailL, _line(const Color(0xFF8C561B), 1.45));
    canvas.drawPath(tailR, _line(const Color(0xFF8C561B), 1.45));
    final knot = Rect.fromCenter(
      center: Offset(shiftX, -47),
      width: 10.5,
      height: 8.2,
    );
    canvas.drawOval(knot, Paint()..color = const Color(0xFFEDA942));
    canvas.drawOval(knot, _line(const Color(0xFF8C561B), 1.45));
  }

  void _drawGachaBackpack(Canvas canvas) {
    final shift = -look.dx * 3.0;
    canvas.save();
    canvas.translate(20 + shift, -48);
    canvas.rotate(0.28);
    final scrollR = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-7.5, -20, 15, 36),
      const Radius.circular(6.5),
    );
    canvas.drawRRect(
      scrollR,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-7, 0),
          const Offset(7, 0),
          const [Color(0xFFFFF3D4), Color(0xFFDAB67E)],
        ),
    );
    canvas.drawRRect(scrollR, _line(const Color(0xFF7D5930), 1.7));
    canvas.restore();

    final pack = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(shift, -20), width: 58, height: 44),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      pack,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-28, -42),
          const Offset(28, 2),
          const [Color(0xFFAD6D42), Color(0xFF774424)],
        ),
    );
    canvas.drawRRect(pack, _line(const Color(0xFF4F2B16), 1.8));
  }

  void _drawGachaLantern(Canvas canvas) {
    canvas.save();
    canvas.translate(-27, 4);
    canvas.rotate(lanternAngle);

    final glow = 0.35 + 0.65 * intensitasPijar.clamp(0.0, 1.0);
    canvas.drawCircle(
      const Offset(0, 15),
      22 * glow,
      Paint()
        ..color = Color.fromRGBO(255, 206, 94, 0.34 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(
      const Offset(0, 2),
      4.4,
      _line(const Color(0xFFAD742C), 2.0),
    );
    final glass = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-8.2, 6.5, 16.4, 17.5),
      const Radius.circular(4.5),
    );
    canvas.drawRRect(
      glass,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(0, 15),
          12,
          const [Color(0xFFFFFDF0), Color(0xFFFFD86B), Color(0xFFE39632)],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawRRect(glass, _line(const Color(0xFF5A3716), 1.5));
    final topCap = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-10, 4, 20, 4.4),
      const Radius.circular(2.2),
    );
    final botCap = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-10, 23.5, 20, 4.4),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(topCap, Paint()..color = const Color(0xFFA36E29));
    canvas.drawRRect(botCap, Paint()..color = const Color(0xFF80511C));
    canvas.drawRRect(topCap, _line(const Color(0xFF5A3716), 1.4));
    canvas.drawRRect(botCap, _line(const Color(0xFF5A3716), 1.4));
    canvas.restore();
  }

  // -------------------------------------------------------------------------
  // MODULAR PART #1: 3/4 Gacha Chibi Head + 5-Layer Hair + Approved Eyes/Mouth
  // -------------------------------------------------------------------------

  void _drawGachaHeadAndHair(Canvas canvas) {
    final px = look.dx;
    final py = look.dy;

    // 1. Hair Layers 1 & 2 (`Rear Hair` + `Back Hair`)
    if (!showAnatomyBaseOnly) {
      final backShift = Offset(
        -px * 7.0 + hairLag.dx * 0.55,
        -py * 3.8 + hairLag.dy * 0.55,
      );
      canvas.save();
      canvas.translate(backShift.dx, backShift.dy);
      final backHair = Path()
        ..moveTo(-48, -86)
        ..quadraticBezierTo(-71, -88, -76, -77)
        ..quadraticBezierTo(-66, -68, -60, -61)
        ..quadraticBezierTo(-76, -49, -74, -33)
        ..quadraticBezierTo(-64, -37, -57, -35)
        ..quadraticBezierTo(-64, -15, -52, -2)
        ..quadraticBezierTo(-53, 5, -40, 4)
        ..quadraticBezierTo(-28, 2, -20, -6)
        ..quadraticBezierTo(0, -10, 22, -6)
        ..quadraticBezierTo(34, 3, 44, 4)
        ..quadraticBezierTo(56, 3, 53, -5)
        ..quadraticBezierTo(70, -19, 73, -36)
        ..quadraticBezierTo(62, -40, 56, -40)
        ..quadraticBezierTo(68, -58, 61, -78)
        ..quadraticBezierTo(48, -84, 40, -90)
        ..quadraticBezierTo(0, -114, -48, -86)
        ..close();
      canvas.drawPath(backHair, Paint()..color = _hairDark);
      canvas.drawPath(backHair, _line(_hairLine, 2.0));
      canvas.restore();
    }

    // 2. Signature Gacha Left Ear with inner `'c'` ear line (exact detail from sheet!)
    final earLX = -48.5 - px * 3.2;
    final earL = Path()
      ..moveTo(earLX + 4, -44)
      ..cubicTo(earLX - 12, -48, earLX - 13, -29, earLX - 2, -25)
      ..quadraticBezierTo(earLX + 6, -24, earLX + 8, -32)
      ..close();
    canvas.drawPath(earL, Paint()..color = _skinMid);
    canvas.drawPath(earL, _line(_skinLine, 1.9));
    // Inner ear cute `'c'` curve
    canvas.drawPath(
      Path()
        ..moveTo(earLX - 2, -39)
        ..quadraticBezierTo(earLX - 7.5, -36, earLX - 3.5, -31)
        ..quadraticBezierTo(earLX - 1.0, -32.5, earLX - 3.2, -34.5),
      _line(_skinLine.withValues(alpha: 0.72), 1.35),
    );

    // Subtle tiny right ear peek
    final earRX = 48.0 - px * 3.0;
    final earR = Rect.fromCenter(
      center: Offset(earRX, -36),
      width: 12,
      height: 16,
    );
    canvas.drawOval(earR, Paint()..color = _skinMid);
    canvas.drawOval(earR, _line(_skinLine, 1.8));

    // 3. Exact Gacha 3/4 Chibi Head Silhouette (`media_1796355061539_eefa1bc8.jpg`)!
    // Rounded spacious cranium -> gentle 3/4 cheek fullness on right -> cute soft chin!
    final headPath = Path()
      ..moveTo(-2, -96)
      ..cubicTo(36, -96, 52, -74, 51, -46)
      ..cubicTo(52, -22, 48, -10, 32, -3)
      ..cubicTo(16, 3.5, -14, 3.0, -32, -4)
      ..cubicTo(-47, -11, -51, -26, -50, -48)
      ..cubicTo(-50, -76, -34, -96, -2, -96)
      ..close();

    canvas.drawPath(
      headPath,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(-10 + px * 7, -64 + py * 5),
          78,
          const [_skinHi, _skinMid, _skinShade],
          const [0.0, 0.66, 1.0],
        ),
    );
    // Signature Gacha warm chin shadow highlight
    canvas.drawPath(headPath, _line(_skinLine, 2.1));

    if (showAnatomyBaseOnly) return;

    // 4. Face Feature Plane (subtle 3/4 offset + 2.5D eye-tracking parallax!)
    canvas.save();
    canvas.translate(2.2 + px * 9.0, py * 4.5);

    if (rig.blushStrength > 0.05) {
      final blushPaint = Paint()
        ..color = Color.fromRGBO(242, 128, 110, 0.36 * rig.blushStrength)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.5);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-26.5, -24), width: 19, height: 9.5),
        blushPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(27.5, -24), width: 19, height: 9.5),
        blushPaint,
      );
      final dashPaint = Paint()
        ..color = Color.fromRGBO(216, 100, 86, 0.44 * rig.blushStrength)
        ..strokeWidth = 1.35
        ..strokeCap = StrokeCap.round;
      for (final cx in [-26.5, 27.5]) {
        for (final dx in [-3.4, 0.0, 3.4]) {
          canvas.drawLine(
            Offset(cx + dx, -22.8),
            Offset(cx + dx - 1.2, -25.4),
            dashPaint,
          );
        }
      }
    }

    // Approved clean eyes (no extra crease line, horseshoe dome, heart pupil!)
    _drawGachaEye(canvas, const Offset(-19.5, -38.5), isLeft: true);
    _drawGachaEye(canvas, const Offset(19.5, -38.5), isLeft: false);

    // Subtle soft Gacha blush-tint nose dot
    canvas.drawOval(
      Rect.fromCenter(center: Offset(px * 1.8, -27.2), width: 3.4, height: 2.0),
      Paint()..color = const Color(0x32B56C52),
    );

    // Approved coral/rose-brown anime-chibi mouth sheet!
    _drawGachaMouth(canvas);

    // Thin expressive eyebrows
    _drawGachaEyebrow(canvas, Offset(-19.5, -59.5 - rig.browLY), rig.browLTilt);
    _drawGachaEyebrow(canvas, Offset(19.5, -59.5 - rig.browRY), rig.browRTilt);

    canvas.restore(); // end face plane

    // 5. Hair Layers 3, 4 & 5 (`Side Locks` + `Front Bangs w/ Gacha Halo Sheen` + `Star Clip`)
    canvas.save();
    canvas.translate(
      px * 10.5 + hairLag.dx * 0.35,
      py * 5.0 + hairLag.dy * 0.35,
    );
    _drawGachaFrontHairAndSideLocks(canvas);
    canvas.restore();

    // 6. Optional Explorer Hat (`acc_topi_bintang`)
    if (lemari.pakaiTopiBintang) {
      canvas.save();
      canvas.translate(
        px * 8.5 + hairLag.dx * 0.28,
        py * 3.5 + hairLag.dy * 0.25,
      );
      _drawGachaExplorerHat(canvas);
      canvas.restore();
    }
  }

  /// Approved clean anime-chibi eyes (no extra crease, flush bottom-seated iris,
  /// heart pupil, `woahhh` star for `semangat`, connected `crying` tears for `sedih`!)
  void _drawGachaEye(Canvas canvas, Offset center, {required bool isLeft}) {
    final lid = isLeft ? rig.lidL : rig.lidR;
    final slant = isLeft ? rig.lidSlant : -rig.lidSlant;

    if (rig.happyEyeArc > 0.45) {
      final arch = Path()
        ..moveTo(center.dx - 12.2, center.dy + 3.0)
        ..quadraticBezierTo(
          center.dx,
          center.dy - 13.4,
          center.dx + 12.2,
          center.dy + 3.0,
        )
        ..quadraticBezierTo(
          center.dx,
          center.dy - 7.4,
          center.dx - 12.2,
          center.dy + 3.0,
        )
        ..close();
      canvas.drawPath(arch, Paint()..color = const Color(0xFF1E100A));
      return;
    }

    final isCrying = ekspresi == EkspresiMaskot.sedih;
    final isStar = rig.starEyes > 0.45;
    final effLid = isCrying ? 0.0 : lid.clamp(0.0, 1.0);
    final openAmt = (1.0 - effLid).clamp(0.0, 1.0);

    final mirrorX = isLeft ? 1.0 : -1.0;
    final gxRaw = ((look.dx + rig.gazeBiasX) * 3.2).clamp(-3.2, 3.2);
    final gyRaw = ((look.dy + rig.gazeBiasY) * 2.0).clamp(-1.8, 1.4);
    final localGx = gxRaw * mirrorX;
    final localGy = gyRaw;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (isCrying) {
      canvas.rotate(isLeft ? -0.13 : 0.13);
    } else if (effLid > 0.04) {
      canvas.rotate(slant * 0.45);
    }
    canvas.scale(mirrorX, 1.0);

    const botY = 7.2;
    final outerY = ui.lerpDouble(botY - 0.2, 4.4, openAmt)!;
    final innerY = ui.lerpDouble(botY - 0.5, 2.8, openAmt)!;
    final topCtrlY = ui.lerpDouble(botY - 1.4, -12.4, openAmt)!;
    final topCtrlInnerY = ui.lerpDouble(botY - 1.6, -13.0, openAmt)!;

    if (openAmt > 0.07) {
      final scleraPath = Path()
        ..moveTo(-12.2, outerY)
        ..cubicTo(-11.8, topCtrlY, 10.2, topCtrlInnerY, 11.4, innerY)
        ..quadraticBezierTo(-0.4, botY + 1.8, -12.2, outerY)
        ..close();

      canvas.save();
      canvas.clipPath(scleraPath);
      canvas.drawPath(scleraPath, Paint()..color = const Color(0xFFFFFEFA));

      final irisCenter = Offset(1.0 + localGx, 2.2 + localGy);

      if (isStar) {
        canvas.save();
        canvas.translate(irisCenter.dx, irisCenter.dy - 2.3);
        canvas.rotate(-0.12);
        _drawPlumpStar4(canvas, Offset.zero, 7.4, const Color(0xFF1F110B));
        canvas.drawCircle(
          const Offset(-2.0, -2.1),
          1.45,
          Paint()..color = const Color(0xEEFFFDF5),
        );
        canvas.restore();
      } else if (isCrying) {
        final wobble = math.sin(time * 9.0) * 0.45;
        final cPos = irisCenter + Offset(0, wobble - 0.2);
        final cryIrisRect = Rect.fromCenter(
          center: cPos,
          width: 14.2,
          height: 13.8,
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
        _drawHeart(canvas, cPos + const Offset(0, 0.3), 3.8, const Color(0xFF170A05));
        canvas.drawOval(cryIrisRect, _line(const Color(0xFF1B0D07), 1.65));
        canvas.drawCircle(cPos + const Offset(3.2, -3.2), 2.5, Paint()..color = Colors.white);
        canvas.drawOval(
          Rect.fromCenter(center: cPos + const Offset(-1.4, 5.2), width: 10.5, height: 3.8),
          Paint()..color = const Color(0xE0F2FBFF),
        );
      } else {
        final irisRect = Rect.fromCenter(
          center: irisCenter,
          width: 14.0,
          height: 15.4,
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
        _drawHeart(canvas, irisCenter + const Offset(0, 0.4), 4.0, const Color(0xFF160904));
        canvas.drawOval(irisRect, _line(const Color(0xFF1A0C06), 1.7));
        canvas.drawCircle(
          irisCenter + const Offset(3.1, -3.5),
          1.85,
          Paint()..color = const Color(0xE8FFFFFF),
        );
      }

      canvas.restore();
    }

    if (openAmt > 0.25 && !isCrying) {
      final lowerLid = Path()
        ..moveTo(-9.0, botY + 0.3)
        ..quadraticBezierTo(-0.4, botY + 2.0, 8.4, botY + 0.1);
      canvas.drawPath(lowerLid, _line(const Color(0x3D6A4332), 1.25));
    }

    // Thick tapered brush-stroke upper eyelash arch (clean, NO extra line above!)
    final lashThickness = ui.lerpDouble(2.5, 3.6, openAmt)!;
    final upperLash = Path()
      ..moveTo(-13.0, outerY + 1.0)
      ..cubicTo(
        -13.2,
        topCtrlY - lashThickness,
        10.8,
        topCtrlInnerY - lashThickness,
        12.0,
        innerY + 0.6,
      )
      ..cubicTo(
        10.0,
        topCtrlInnerY + 0.4,
        -11.2,
        topCtrlY + 0.4,
        -11.6,
        outerY + 0.4,
      )
      ..quadraticBezierTo(-12.4, outerY + 1.3, -13.0, outerY + 1.0)
      ..close();
    canvas.drawPath(upperLash, Paint()..color = const Color(0xFF1C0E08));

    if (isCrying) {
      final tearPool = Path()
        ..moveTo(-11.8, outerY + 0.8)
        ..cubicTo(-13.2, botY + 4.6, -5.0, botY + 6.2, -2.5, botY + 0.8)
        ..quadraticBezierTo(-7.4, botY + 1.2, -11.8, outerY + 0.8)
        ..close();
      canvas.drawPath(tearPool, Paint()..color = const Color(0xD8E8F7FF));
      canvas.drawPath(
        Path()
          ..moveTo(-11.8, outerY + 0.8)
          ..cubicTo(-13.2, botY + 4.6, -5.0, botY + 6.2, -2.5, botY + 0.8),
        _line(const Color(0xCC2A1710), 1.5),
      );
      canvas.drawCircle(const Offset(-8.4, botY + 1.5), 1.35, Paint()..color = Colors.white);
    }

    canvas.restore();
  }

  void _drawGachaMouth(Canvas canvas) {
    final mx = rig.mouthShiftX;
    const my = -16.0;
    final halfW = 10.6 * rig.mouthWidth;

    const mouthLineColor = Color(0xFF9A524B);
    const mouthFillCoral = Color(0xFFF3968F);
    const mouthRoofRose = Color(0xFFD26D69);
    final linePaint = _line(mouthLineColor, 1.95);

    if (rig.mouthOpen > 0.14) {
      final openH = 13.8 * rig.mouthOpen;
      final isRoundO = rig.mouthSmile < 0.25;

      final mouthPath = Path();
      if (isRoundO) {
        mouthPath.addOval(
          Rect.fromCenter(
            center: Offset(mx, my + openH * 0.20),
            width: math.max(9.0, halfW * 1.42),
            height: math.max(7.2, openH * 1.06),
          ),
        );
        canvas.save();
        canvas.clipPath(mouthPath);
        canvas.drawPath(mouthPath, Paint()..color = mouthFillCoral);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(mx, my + openH * 0.20 - openH * 0.42),
            width: halfW * 1.02,
            height: openH * 0.42,
          ),
          Paint()..color = const Color(0xFFFFFDFB),
        );
        canvas.restore();
        canvas.drawPath(mouthPath, linePaint);
        return;
      }

      mouthPath
        ..moveTo(mx - halfW, my - 1.2)
        ..quadraticBezierTo(mx, my - 2.8, mx + halfW, my - 1.2)
        ..cubicTo(
          mx + halfW * 0.92,
          my + openH + 2.4,
          mx - halfW * 0.92,
          my + openH + 2.4,
          mx - halfW,
          my - 1.2,
        )
        ..close();

      canvas.save();
      canvas.clipPath(mouthPath);
      canvas.drawPath(mouthPath, Paint()..color = mouthRoofRose);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(mx, my + openH * 0.72),
          width: halfW * 2.1,
          height: openH * 1.25,
        ),
        Paint()..color = mouthFillCoral,
      );
      if (rig.mouthOpen > 0.28) {
        final teeth = Path()
          ..moveTo(mx - halfW, my - 3.4)
          ..lineTo(mx + halfW, my - 3.4)
          ..lineTo(mx + halfW * 0.92, my + 2.1)
          ..quadraticBezierTo(mx, my + 3.8, mx - halfW * 0.92, my + 2.1)
          ..close();
        canvas.drawPath(teeth, Paint()..color = const Color(0xFFFFFDFB));
        canvas.drawPath(
          Path()
            ..moveTo(mx - halfW * 0.92, my + 2.1)
            ..quadraticBezierTo(mx, my + 3.8, mx + halfW * 0.92, my + 2.1),
          _line(mouthLineColor.withValues(alpha: 0.75), 1.35),
        );
      }
      canvas.restore();
      canvas.drawPath(mouthPath, linePaint);
      return;
    }

    if (ekspresi == EkspresiMaskot.bangga) {
      final smirk = Path()
        ..moveTo(mx - halfW * 0.95, my + 0.5)
        ..quadraticBezierTo(mx - halfW * 0.25, my + 3.0, mx + halfW * 0.35, my)
        ..quadraticBezierTo(mx + halfW * 0.75, my - 1.8, mx + halfW, my - 2.5);
      canvas.drawPath(smirk, linePaint);
      final fang = Path()
        ..moveTo(mx + halfW * 0.42, my - 0.3)
        ..lineTo(mx + halfW * 0.62, my + 4.0)
        ..lineTo(mx + halfW * 0.80, my - 1.5)
        ..close();
      canvas.drawPath(fang, Paint()..color = const Color(0xFFFFFDFB));
      canvas.drawPath(fang, _line(mouthLineColor, 1.55));
    } else if (ekspresi == EkspresiMaskot.sedih) {
      final sad = Path()
        ..moveTo(mx - halfW * 0.92, my + 2.8)
        ..cubicTo(
          mx - halfW * 0.34,
          my - 3.0,
          mx + halfW * 0.34,
          my - 3.0,
          mx + halfW * 0.92,
          my + 2.8,
        );
      canvas.drawPath(sad, linePaint);
    } else if (ekspresi == EkspresiMaskot.berpikir) {
      final think = Path()
        ..moveTo(mx - halfW * 0.72, my + 1.1)
        ..quadraticBezierTo(mx, my - 0.8, mx + halfW * 0.72, my - 1.0);
      canvas.drawPath(think, linePaint);
    } else {
      final smile = Path()
        ..moveTo(mx - halfW, my - 0.7)
        ..quadraticBezierTo(mx - halfW * 0.48, my + 4.2, mx, my + 1.5)
        ..quadraticBezierTo(mx + halfW * 0.48, my + 4.2, mx + halfW, my - 0.7);
      canvas.drawPath(smile, linePaint);
    }
  }

  void _drawGachaEyebrow(Canvas canvas, Offset center, double tilt) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tilt);
    canvas.drawPath(
      Path()
        ..moveTo(-7.2, 1.2)
        ..quadraticBezierTo(0, -2.4, 7.2, 1.2),
      _line(const Color(0xFF4B3025), 1.95),
    );
    canvas.restore();
  }

  /// Gacha Life Layers 3, 4 & 5: Curved Face-Framing Side Locks + Feathered Bangs
  /// + Signature Gacha Translucent Curved Hair Halo Sheen + Golden Star Clip!
  void _drawGachaFrontHairAndSideLocks(Canvas canvas) {
    final hairGrad = ui.Gradient.linear(
      const Offset(-46, -110),
      const Offset(48, -12),
      const [_hairHi, _hairMid, _hairDark],
      const [0.0, 0.56, 1.0],
    );
    final swayTip = hairLag.dx * 0.24;

    // Soft cast shadow under bangs + side locks
    final bangShadow = Path()
      ..moveTo(-45, -22)
      ..quadraticBezierTo(-47, -44, -43, -54)
      ..quadraticBezierTo(-28, -72, -14, -52)
      ..quadraticBezierTo(-4, -70, 3, -46)
      ..quadraticBezierTo(16, -72, 31, -54)
      ..quadraticBezierTo(43, -64, 45, -50)
      ..quadraticBezierTo(48, -36, 44, -22)
      ..lineTo(50, -76)
      ..lineTo(-50, -76)
      ..close();
    canvas.drawPath(bangShadow, Paint()..color = const Color(0x265A2F1B));

    // Secondary outer feathered wisps tucked behind main side locks
    final wispL = Path()
      ..moveTo(-53, -38)
      ..quadraticBezierTo(-62, -24, -52 + swayTip * 0.8, -12)
      ..quadraticBezierTo(-51, -24, -48, -35)
      ..close();
    final wispR = Path()
      ..moveTo(53, -38)
      ..quadraticBezierTo(62, -24, 52 + swayTip * 0.8, -13)
      ..quadraticBezierTo(51, -24, 48, -35)
      ..close();
    canvas.drawPath(wispL, Paint()..color = _hairMid);
    canvas.drawPath(wispR, Paint()..color = _hairMid);
    canvas.drawPath(wispL, _line(_hairLine, 1.7));
    canvas.drawPath(wispR, _line(_hairLine, 1.7));

    // Main Gacha Front Hair + Face-Framing Side Locks + Bouncy Crown Ahoge
    final hairMain = Path()
      ..moveTo(-38 + swayTip, -8)
      ..quadraticBezierTo(-53 + swayTip * 0.6, -19, -56, -40)
      ..quadraticBezierTo(-62, -54, -57, -70)
      ..quadraticBezierTo(-72, -78, -66, -88)
      ..quadraticBezierTo(-52, -89, -44, -96)
      ..quadraticBezierTo(-40, -110, -24, -112)
      ..quadraticBezierTo(-16, -106, -9, -108)
      ..quadraticBezierTo(5, -121, 22, -111)
      ..quadraticBezierTo(37, -114, 45, -101)
      ..quadraticBezierTo(54, -100, 53, -90)
      ..quadraticBezierTo(68, -85, 61, -73)
      ..quadraticBezierTo(68, -58, 56, -40)
      ..quadraticBezierTo(54 + swayTip * 0.6, -19, 39 + swayTip, -9)
      ..quadraticBezierTo(45 + swayTip * 0.4, -27, 43, -50)
      ..quadraticBezierTo(43, -58, 39, -65)
      ..quadraticBezierTo(34, -54, 29, -50)
      ..quadraticBezierTo(28, -68, 17, -76)
      ..quadraticBezierTo(9, -60, 2, -50)
      ..quadraticBezierTo(-4, -66, -9, -78)
      ..quadraticBezierTo(-21, -62, -29, -54)
      ..quadraticBezierTo(-29, -68, -39, -73)
      ..quadraticBezierTo(-42, -58, -42, -48)
      ..quadraticBezierTo(-44 + swayTip * 0.4, -26, -38 + swayTip, -8)
      ..close();

    canvas.drawPath(hairMain, Paint()..shader = hairGrad);

    // Signature Gacha Life curved translucent anime hair halo sheen!
    canvas.save();
    canvas.clipPath(hairMain);
    final haloPaint = Paint()..color = const Color(0x52C99A7E);
    canvas.drawPath(
      Path()
        ..moveTo(-40, -82)
        ..quadraticBezierTo(-16, -95, 10, -90)
        ..quadraticBezierTo(28, -88, 44, -76)
        ..quadraticBezierTo(24, -81, 8, -83)
        ..quadraticBezierTo(-15, -86, -36, -75)
        ..close(),
      haloPaint,
    );
    // Tiny secondary specular shard next to halo (classic Gacha highlight!)
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-20, -83), width: 12, height: 4.5),
      Paint()..color = const Color(0x45FFE2CC),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(16, -84), width: 14, height: 4.2),
      Paint()..color = const Color(0x45FFE2CC),
    );
    canvas.restore();

    // Subtle interior hair strand flow lines
    final flow = _line(_hairDark.withValues(alpha: 0.45), 1.45);
    canvas.drawPath(
      Path()
        ..moveTo(-8, -98)
        ..quadraticBezierTo(-19, -85, -27, -69),
      flow,
    );
    canvas.drawPath(
      Path()
        ..moveTo(7, -100)
        ..quadraticBezierTo(19, -87, 30, -69),
      flow,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-46, -56)
        ..quadraticBezierTo(-50, -34, -43 + swayTip * 0.7, -16),
      flow,
    );
    canvas.drawPath(
      Path()
        ..moveTo(46, -56)
        ..quadraticBezierTo(50, -34, 44 + swayTip * 0.7, -17),
      flow,
    );

    canvas.drawPath(hairMain, _line(_hairLine, 2.0));

    // Golden Star Hair Clip
    const starC = Offset(39, -72);
    _drawStar(canvas, starC, 10.6, _hairLine);
    _drawStar(canvas, starC, 9.0, const Color(0xFFF4B645));
    _drawStar(canvas, starC + const Offset(-0.7, -0.7), 5.2, const Color(0xFFFFE89C));
  }

  void _drawGachaExplorerHat(Canvas canvas) {
    final brim = Rect.fromCenter(
      center: const Offset(0, -93),
      width: 132,
      height: 28,
    );
    canvas.drawOval(
      brim,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(-66, -93),
          const Offset(66, -93),
          const [Color(0xFFEDD398), Color(0xFFDBB168), Color(0xFFBA8A44)],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawOval(brim, _line(const Color(0xFF5D3C1D), 2.0));

    final crown = Path()
      ..moveTo(-41, -94)
      ..quadraticBezierTo(-39, -132, 0, -132)
      ..quadraticBezierTo(39, -132, 41, -94)
      ..close();
    canvas.drawPath(
      crown,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(-11, -118),
          52,
          const [Color(0xFFF7DFA2), Color(0xFFD9AB60), Color(0xFFB5843F)],
          const [0.0, 0.65, 1.0],
        ),
    );
    canvas.drawPath(crown, _line(const Color(0xFF5D3C1D), 2.0));

    final band = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-41, -104, 82, 11.0),
      const Radius.circular(5.5),
    );
    canvas.drawRRect(band, Paint()..color = const Color(0xFF2A8E9C));
    canvas.drawRRect(band, _line(const Color(0xFF1A5761), 1.5));

    final badgeC = Offset(look.dx * 5.5, -98.5);
    _drawStar(canvas, badgeC, 10.6, const Color(0xFF4D2E16));
    _drawStar(canvas, badgeC, 9.0, const Color(0xFFFFDA6E));
  }

  void _drawLivingPijar(Canvas canvas) {
    final glow = 0.35 + 0.65 * intensitasPijar.clamp(0.0, 1.0);
    final speed = 1.6 + sparkleBurst * 1.4;
    final orbitX = math.cos(time * speed) * 82.0 + 16.0;
    final orbitY = -156.0 + math.sin(time * speed * 1.5) * 24.0 - rig.jumpY * 0.5;
    final pos = Offset(orbitX, orbitY);

    canvas.drawCircle(
      pos,
      22.0 * glow,
      Paint()
        ..color = Color.fromRGBO(255, 194, 64, 0.36 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    final wingFlap = math.sin(time * 24.0) * 0.45;
    for (final s in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(s * (0.55 + wingFlap));
      final wingR = Rect.fromCenter(center: Offset(s * 6, -5), width: 9.2, height: 5.2);
      canvas.drawOval(wingR, Paint()..color = const Color(0xDDFFFBE0));
      canvas.drawOval(wingR, _line(const Color(0x88B87624), 1.0));
      canvas.restore();
    }
    canvas.drawCircle(pos, 5.4, Paint()..color = const Color(0xFFFFD859));
    canvas.drawCircle(pos, 2.8, Paint()..color = Colors.white);
    canvas.drawCircle(pos, 5.4, _line(const Color(0x99B87624), 1.2));

    if (sparkleBurst > 0.08) {
      for (var i = 0; i < 6; i++) {
        final ang = (i / 6.0) * math.pi * 2 + time * 1.8;
        final rad = 42.0 + 34.0 * sparkleBurst + (i % 2) * 14.0;
        final sp = Offset(
          math.cos(ang) * rad,
          -148.0 - rig.jumpY * 0.7 + math.sin(ang) * rad * 0.75,
        );
        _drawStar(
          canvas,
          sp,
          6.2 * sparkleBurst,
          Color.fromRGBO(255, 224, 118, (0.9 * sparkleBurst).clamp(0, 1)),
        );
      }
    }
  }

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
  bool shouldRepaint(covariant _GachaLifePainter old) => true;
}
