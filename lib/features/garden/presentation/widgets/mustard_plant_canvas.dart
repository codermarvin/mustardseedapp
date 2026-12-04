import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../domain/growth_engine.dart';

/// Original animated botanical illustration of the Mustard Seed across
/// all 7 growth stages, continuous intra-stage progress, and 4 plant conditions.
class MustardPlantCanvas extends StatefulWidget {
  const MustardPlantCanvas({
    super.key,
    required this.stage,
    required this.condition,
    this.stageProgress = 0.0,
    this.lifetimeSessions = 0,
    this.size = 240,
  });

  final GrowthStage stage;
  final PlantCondition condition;

  /// Continuous progress (`0.0..1.0`) within [stage].
  final double stageProgress;

  /// Lifetime completed reading sessions; increments trigger a nourishment pulse.
  final int lifetimeSessions;

  final double size;

  @override
  State<MustardPlantCanvas> createState() => _MustardPlantCanvasState();
}

class _MustardPlantCanvasState extends State<MustardPlantCanvas>
    with TickerProviderStateMixin {
  late final AnimationController _swayController;
  late final AnimationController _growthController;
  late final AnimationController _nourishController;

  late double _fromProgress;
  late double _toProgress;
  bool _disableAnimations = false;

  @override
  void initState() {
    super.initState();
    _fromProgress = widget.stageProgress.clamp(0.0, 1.0);
    _toProgress = _fromProgress;

    _swayController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _growthController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
      value: 1.0,
    );
    _nourishController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (_disableAnimations) {
      if (_swayController.isAnimating) {
        _swayController.stop();
      }
      _swayController.value = 0.5;
      _growthController.value = 1.0;
      _fromProgress = _toProgress;
      if (_nourishController.isAnimating) {
        _nourishController.stop();
      }
      _nourishController.value = 0.0;
    } else if (!_swayController.isAnimating) {
      _swayController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant MustardPlantCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextProgress = widget.stageProgress.clamp(0.0, 1.0);
    final stageUpgraded = widget.stage.index > oldWidget.stage.index;
    final sessionsIncreased =
        widget.lifetimeSessions > oldWidget.lifetimeSessions;
    final progressChanged =
        (nextProgress - _toProgress).abs() > 0.0001 ||
        widget.stage != oldWidget.stage;

    if (progressChanged) {
      if (_disableAnimations) {
        _fromProgress = nextProgress;
        _toProgress = nextProgress;
        _growthController.value = 1.0;
      } else {
        _fromProgress = stageUpgraded ? 0.0 : _displayedProgress;
        _toProgress = nextProgress;
        _growthController.forward(from: 0.0);
      }
    }

    if ((sessionsIncreased || stageUpgraded) && !_disableAnimations) {
      _nourishController.forward(from: 0.0);
    }
  }

  double get _displayedProgress {
    final t = Curves.easeOutCubic.transform(_growthController.value);
    return (lerpDouble(_fromProgress, _toProgress, t) ?? _toProgress).clamp(
      0.0,
      1.0,
    );
  }

  @override
  void dispose() {
    _swayController.dispose();
    _growthController.dispose();
    _nourishController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mergedAnimation = Listenable.merge([
      _swayController,
      _growthController,
      _nourishController,
    ]);
    final pct = (widget.stageProgress.clamp(0.0, 1.0) * 100).round();

    return Semantics(
      label: l10n.plantCanvasSemanticLabel(
        widget.stage.localizedTitle(l10n),
        pct,
        widget.condition.localizedLabel(l10n),
      ),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: mergedAnimation,
            builder: (context, _) {
              final sway =
                  math.sin((_swayController.value - 0.5) * math.pi) * 0.035;
              final nourishPulse = _nourishController.isAnimating
                  ? _nourishController.value
                  : 0.0;
              return CustomPaint(
                painter: _MustardPlantPainter(
                  stage: widget.stage,
                  condition: widget.condition,
                  stageProgress: _displayedProgress,
                  nourishPulse: nourishPulse,
                  sway: sway,
                  isDark: isDark,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MustardPlantPainter extends CustomPainter {
  _MustardPlantPainter({
    required this.stage,
    required this.condition,
    required this.stageProgress,
    required this.nourishPulse,
    required this.sway,
    required this.isDark,
  });

  final GrowthStage stage;
  final PlantCondition condition;
  final double stageProgress;
  final double nourishPulse;
  final double sway;
  final bool isDark;

  Color get _leafPrimary {
    switch (condition) {
      case PlantCondition.healthy:
        return const Color(0xFF3E7B4F);
      case PlantCondition.thirsty:
        return const Color(0xFF6B8450);
      case PlantCondition.drooping:
        return const Color(0xFF7E8458);
      case PlantCondition.dormant:
        return const Color(0xFF8C7B5C);
    }
  }

  Color get _leafHighlight {
    switch (condition) {
      case PlantCondition.healthy:
        return const Color(0xFF6BA96B);
      case PlantCondition.thirsty:
        return const Color(0xFF93A86E);
      case PlantCondition.drooping:
        return const Color(0xFFA09C70);
      case PlantCondition.dormant:
        return const Color(0xFFA89673);
    }
  }

  double get _droopFactor {
    switch (condition) {
      case PlantCondition.healthy:
        return 0.0;
      case PlantCondition.thirsty:
        return 0.12;
      case PlantCondition.drooping:
        return 0.30;
      case PlantCondition.dormant:
        return 0.42;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final groundY = h * 0.78;
    final p = stageProgress.clamp(0.0, 1.0);

    // 1. Soft sunlit botanical halo behind the plant (expands subtly with progress & pulse)
    final pulseWave = nourishPulse > 0
        ? math.sin(nourishPulse * math.pi)
        : 0.0;
    final haloAlpha =
        (condition == PlantCondition.healthy
            ? (isDark ? 0.14 : 0.16)
            : (isDark ? 0.08 : 0.10)) +
        pulseWave * 0.14;
    final haloColor = condition == PlantCondition.healthy
        ? AppColors.mustardGold.withValues(alpha: haloAlpha.clamp(0.0, 1.0))
        : AppColors.sageGreen.withValues(alpha: haloAlpha.clamp(0.0, 1.0));
    canvas.drawCircle(
      Offset(cx, h * 0.46),
      w * (0.37 + p * 0.03 + pulseWave * 0.04),
      Paint()..color = haloColor,
    );

    // Expanding nourishment ring & gentle sunlit particles during a completion pulse
    if (nourishPulse > 0 && nourishPulse < 1.0) {
      _drawNourishBurst(canvas, cx, groundY, w, h, nourishPulse);
    }

    // 2. Soil mound
    final soilPaint = Paint()
      ..color = isDark ? const Color(0xFF5A3F32) : AppColors.earthBrown;
    final soilRect = Rect.fromCenter(
      center: Offset(cx, groundY + h * 0.05),
      width: w * 0.64,
      height: h * 0.18,
    );
    canvas.drawArc(soilRect, math.pi, math.pi, true, soilPaint);

    // Subtle darker soil base line
    canvas.drawLine(
      Offset(cx - w * 0.34, groundY + h * 0.05),
      Offset(cx + w * 0.34, groundY + h * 0.05),
      Paint()
        ..color = AppColors.soilDark.withValues(alpha: 0.4)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // 3. Draw stage-specific plant with gentle sway and subtle nourishment bloom bounce
    final bounceScale = 1.0 + pulseWave * 0.045;
    canvas.save();
    canvas.translate(cx, groundY);
    canvas.scale(1.0 + pulseWave * 0.02, bounceScale);
    canvas.rotate(sway * (1 - _droopFactor * 0.5));

    switch (stage) {
      case GrowthStage.mustardSeed:
        _drawMustardSeed(canvas, w, h, p);
        break;
      case GrowthStage.germinatingSeed:
        _drawGerminatingSeed(canvas, w, h, p);
        break;
      case GrowthStage.sprout:
        _drawSprout(canvas, w, h, p);
        break;
      case GrowthStage.youngPlant:
        _drawYoungPlant(canvas, w, h, p);
        break;
      case GrowthStage.growingPlant:
        _drawGrowingPlant(canvas, w, h, p);
        break;
      case GrowthStage.flourishingPlant:
        _drawFlourishingPlant(canvas, w, h, p);
        break;
      case GrowthStage.matureTree:
        _drawMatureTree(canvas, w, h, p);
        break;
    }

    canvas.restore();
  }

  void _drawNourishBurst(
    Canvas canvas,
    double cx,
    double groundY,
    double w,
    double h,
    double t,
  ) {
    final fade = (1.0 - t).clamp(0.0, 1.0);
    final ringRadius = w * (0.14 + t * 0.30);
    canvas.drawCircle(
      Offset(cx, h * 0.48),
      ringRadius,
      Paint()
        ..color = AppColors.mustardGold.withValues(alpha: fade * 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * fade + 0.8,
    );

    // Rising golden sunlit dew sparkles
    final sparklePaint = Paint()
      ..color = AppColors.mustardGold.withValues(alpha: fade * 0.85);
    const offsets = <double>[-0.20, -0.10, 0.0, 0.11, 0.21];
    for (var i = 0; i < offsets.length; i++) {
      final dx = cx + w * offsets[i];
      final dy = groundY - h * (0.10 + t * (0.34 + (i % 3) * 0.07));
      final r = w * (0.012 + (i % 2) * 0.005) * fade;
      canvas.drawCircle(Offset(dx, dy), r, sparklePaint);
    }
  }

  void _drawMustardSeed(Canvas canvas, double w, double h, double p) {
    // Warm golden glow grows brighter and wider as the seed absorbs nourishment
    final glowRadius = w * (0.082 + p * 0.032);
    final glowAlpha = 0.24 + p * 0.16;
    canvas.drawCircle(
      Offset(0, -h * 0.04),
      glowRadius,
      Paint()..color = AppColors.mustardGold.withValues(alpha: glowAlpha),
    );

    // Emerging root hairline beneath the seed once session 1 is completed
    if (p >= 0.25) {
      final rootFactor = ((p - 0.25) / 0.75).clamp(0.0, 1.0);
      final rootPaint = Paint()
        ..color = const Color(0xFFD6C28E)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final rootPath = Path()
        ..moveTo(0, -h * 0.015)
        ..quadraticBezierTo(
          w * 0.018 * rootFactor,
          h * 0.015 * rootFactor,
          -w * 0.008 * rootFactor,
          h * 0.042 * rootFactor,
        );
      canvas.drawPath(rootPath, rootPaint);
    }

    // The tiny mustard seed itself plumps slightly with progress
    final seedScale = 1.0 + p * 0.16;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, -h * 0.04),
        width: w * 0.075 * seedScale,
        height: w * 0.06 * seedScale,
      ),
      Paint()..color = AppColors.mustardGold,
    );
    canvas.drawCircle(
      Offset(-w * 0.012 * seedScale, -h * 0.048),
      w * 0.012 * seedScale,
      Paint()..color = const Color(0xFFFFE699),
    );

    // First tiny green tip peeking out on session 2 (p >= 0.6)
    if (p >= 0.6) {
      final tipFactor = ((p - 0.6) / 0.4).clamp(0.0, 1.0);
      final tipPaint = Paint()
        ..color = _leafHighlight
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(0, -h * 0.06),
        Offset(w * 0.012 * tipFactor, -h * (0.06 + 0.055 * tipFactor)),
        tipPaint,
      );
      _drawLeaf(
        canvas,
        Offset(w * 0.012 * tipFactor, -h * (0.06 + 0.055 * tipFactor)),
        w * (0.025 + 0.02 * tipFactor),
        -0.55 + _droopFactor,
        _leafHighlight,
      );
    }
  }

  void _drawGerminatingSeed(Canvas canvas, double w, double h, double p) {
    // Grounded seed base
    _drawMustardSeed(canvas, w, h, 0.35);

    // Emerging shoot grows from 65% to 105% height across sessions 3..6
    final shootTop = -h * (0.145 + p * 0.075);
    final shootPaint = Paint()
      ..color = _leafHighlight
      ..strokeWidth = 3.5 + p * 0.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(0, -h * 0.06)
      ..quadraticBezierTo(w * 0.03, shootTop * 0.65, w * 0.01, shootTop);
    canvas.drawPath(path, shootPaint);

    // Primary bud tip unfurls larger with progress
    _drawLeaf(
      canvas,
      Offset(w * 0.01, shootTop),
      w * (0.058 + p * 0.032),
      -0.45 + _droopFactor,
      _leafHighlight,
    );

    // Second tiny cotyledon leaf unfolds midway through germination
    if (p >= 0.33) {
      final pairFactor = ((p - 0.33) / 0.67).clamp(0.0, 1.0);
      _drawLeaf(
        canvas,
        Offset(w * 0.01, shootTop + h * 0.008),
        w * (0.035 + pairFactor * 0.045),
        0.55 + _droopFactor,
        _leafPrimary,
      );
    }
  }

  void _drawSprout(Canvas canvas, double w, double h, double p) {
    final stemHeight = h * (0.24 + p * 0.10);
    _drawStem(canvas, stemHeight, 4.5 + p * 1.0);

    final topLeafLen = w * (0.115 + p * 0.035);
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.92),
      topLeafLen,
      -0.65 - _droopFactor,
      _leafPrimary,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.92),
      topLeafLen,
      0.65 + _droopFactor,
      _leafHighlight,
    );

    // Progressive lower leaf pair as sprout approaches Young Plant
    if (p >= 0.35) {
      final midFactor = ((p - 0.35) / 0.65).clamp(0.0, 1.0);
      final midLen = w * (0.06 + midFactor * 0.06);
      _drawLeaf(
        canvas,
        Offset(0, -stemHeight * 0.56),
        midLen,
        -0.82 - _droopFactor,
        _leafHighlight,
      );
      _drawLeaf(
        canvas,
        Offset(0, -stemHeight * 0.56),
        midLen,
        0.82 + _droopFactor,
        _leafPrimary,
      );
    }

    // Center crown bud near stage graduation
    if (p >= 0.72) {
      final budFactor = ((p - 0.72) / 0.28).clamp(0.0, 1.0);
      _drawLeaf(
        canvas,
        Offset(0, -stemHeight),
        w * (0.05 + budFactor * 0.045),
        0.0,
        _leafHighlight,
      );
    }
  }

  void _drawYoungPlant(Canvas canvas, double w, double h, double p) {
    final stemHeight = h * (0.36 + p * 0.09);
    _drawStem(canvas, stemHeight, 5.5 + p * 1.2);

    final lowerLen = w * (0.125 + p * 0.03);
    final upperLen = w * (0.135 + p * 0.035);

    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.45),
      lowerLen,
      -0.85 - _droopFactor,
      _leafPrimary,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.55),
      lowerLen,
      0.85 + _droopFactor,
      _leafHighlight,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.88),
      upperLen,
      -0.55 - _droopFactor,
      _leafHighlight,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.88),
      upperLen,
      0.55 + _droopFactor,
      _leafPrimary,
    );

    // Emerging side shoots & crown foliage across sessions 30..59
    if (p >= 0.30) {
      final shootFactor = ((p - 0.30) / 0.70).clamp(0.0, 1.0);
      final leftEnd = Offset(
        -w * (0.07 + shootFactor * 0.06),
        -stemHeight * (0.64 + shootFactor * 0.06),
      );
      final rightEnd = Offset(
        w * (0.07 + shootFactor * 0.06),
        -stemHeight * (0.68 + shootFactor * 0.06),
      );
      _drawBranch(canvas, Offset(0, -stemHeight * 0.52), leftEnd, 3.2);
      _drawBranch(canvas, Offset(0, -stemHeight * 0.56), rightEnd, 3.2);
      _drawLeaf(
        canvas,
        leftEnd,
        w * (0.06 + shootFactor * 0.05),
        -0.65 - _droopFactor,
        _leafHighlight,
      );
      _drawLeaf(
        canvas,
        rightEnd,
        w * (0.06 + shootFactor * 0.05),
        0.65 + _droopFactor,
        _leafPrimary,
      );
    }

    if (p >= 0.65) {
      final crownFactor = ((p - 0.65) / 0.35).clamp(0.0, 1.0);
      _drawLeaf(
        canvas,
        Offset(0, -stemHeight),
        w * (0.07 + crownFactor * 0.05),
        0.0,
        _leafHighlight,
      );
    }
  }

  void _drawGrowingPlant(Canvas canvas, double w, double h, double p) {
    final stemHeight = h * (0.45 + p * 0.06);
    _drawStem(canvas, stemHeight, 7.0 + p * 1.2);

    final reach = w * (0.145 + p * 0.035);
    final leftTip = Offset(-reach, -stemHeight * (0.63 + p * 0.05));
    final rightTip = Offset(reach, -stemHeight * (0.70 + p * 0.05));

    _drawBranch(canvas, Offset(0, -stemHeight * 0.42), leftTip, 4.2 + p * 0.8);
    _drawBranch(canvas, Offset(0, -stemHeight * 0.48), rightTip, 4.2 + p * 0.8);

    final leafLen = w * (0.13 + p * 0.025);
    _drawLeaf(canvas, leftTip, leafLen, -0.7 - _droopFactor, _leafPrimary);
    _drawLeaf(canvas, rightTip, leafLen, 0.7 + _droopFactor, _leafHighlight);
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.78),
      leafLen,
      -0.5 - _droopFactor,
      _leafHighlight,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.78),
      leafLen,
      0.5 + _droopFactor,
      _leafPrimary,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight),
      w * (0.12 + p * 0.025),
      0.0,
      _leafHighlight,
    );

    // Extra mid foliage clusters as growing plant matures
    if (p >= 0.35) {
      final f = ((p - 0.35) / 0.65).clamp(0.0, 1.0);
      _drawLeaf(
        canvas,
        Offset(-w * 0.08, -stemHeight * 0.88),
        w * (0.07 + f * 0.06),
        -0.38 - _droopFactor,
        _leafPrimary,
      );
      _drawLeaf(
        canvas,
        Offset(w * 0.08, -stemHeight * 0.88),
        w * (0.07 + f * 0.06),
        0.38 + _droopFactor,
        _leafPrimary,
      );
    }

    // Early golden buds appear in the last 40% of Growing Plant
    if (p >= 0.60 && condition != PlantCondition.dormant) {
      final budFactor = ((p - 0.60) / 0.40).clamp(0.0, 1.0);
      _drawBlossom(
        canvas,
        Offset(0, -stemHeight * 1.01),
        w * (0.018 + budFactor * 0.014),
      );
    }
  }

  void _drawFlourishingPlant(Canvas canvas, double w, double h, double p) {
    _drawGrowingPlant(canvas, w, h, 0.55 + p * 0.45);
    final stemHeight = h * (0.50 + p * 0.04);

    // Extra foliage clusters fill out with progress
    final clusterLen = w * (0.135 + p * 0.03);
    _drawLeaf(
      canvas,
      Offset(-w * 0.11, -stemHeight * 0.88),
      clusterLen,
      -0.4 - _droopFactor,
      _leafPrimary,
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.11, -stemHeight * 0.88),
      clusterLen,
      0.4 + _droopFactor,
      _leafPrimary,
    );

    // Progressive golden mustard blossoms (3 -> 7 blossoms across sessions 90..179)
    if (condition != PlantCondition.dormant) {
      final blossoms = <(Offset, double, double)>[
        (Offset(-w * 0.18, -stemHeight * 0.66), w * 0.032, 0.0),
        (Offset(w * 0.17, -stemHeight * 0.74), w * 0.032, 0.0),
        (Offset(0, -stemHeight * 1.02), w * 0.038, 0.0),
        (Offset(-w * 0.11, -stemHeight * 0.92), w * 0.028, 0.25),
        (Offset(w * 0.12, -stemHeight * 0.90), w * 0.028, 0.50),
        (Offset(-w * 0.05, -stemHeight * 0.78), w * 0.026, 0.72),
        (Offset(w * 0.06, -stemHeight * 0.80), w * 0.026, 0.88),
      ];
      for (final (offset, radius, threshold) in blossoms) {
        if (p >= threshold) {
          final bloomScale = threshold == 0.0
              ? (0.9 + p * 0.15)
              : ((p - threshold) / (1.0 - threshold)).clamp(0.45, 1.0);
          _drawBlossom(canvas, offset, radius * bloomScale);
        }
      }
    }
  }

  void _drawMatureTree(Canvas canvas, double w, double h, double p) {
    final trunkHeight = h * (0.43 + p * 0.025);
    final trunkPaint = Paint()
      ..color = AppColors.earthBrown
      ..strokeWidth = 13.5 + p * 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset.zero, Offset(0, -trunkHeight), trunkPaint);

    // Sweeping branches
    _drawBranch(
      canvas,
      Offset(0, -trunkHeight * 0.65),
      Offset(-w * 0.22, -trunkHeight * 1.02),
      7,
      color: AppColors.earthBrown,
    );
    _drawBranch(
      canvas,
      Offset(0, -trunkHeight * 0.70),
      Offset(w * 0.22, -trunkHeight * 1.05),
      7,
      color: AppColors.earthBrown,
    );
    _drawBranch(
      canvas,
      Offset(0, -trunkHeight * 0.85),
      Offset(0, -trunkHeight * 1.18),
      6,
      color: AppColors.earthBrown,
    );

    // Lush layered botanical canopy expands gently from session 180 -> 364
    final canopyScale = 0.96 + p * 0.10;
    final droopOffset = _droopFactor * h * 0.08;
    final canopyDark = Paint()..color = _leafPrimary;
    final canopyLight = Paint()..color = _leafHighlight;

    canvas.drawCircle(
      Offset(-w * 0.20, -trunkHeight * 1.05 + droopOffset),
      w * 0.16 * canopyScale,
      canopyDark,
    );
    canvas.drawCircle(
      Offset(w * 0.20, -trunkHeight * 1.05 + droopOffset),
      w * 0.16 * canopyScale,
      canopyDark,
    );
    canvas.drawCircle(
      Offset(0, -trunkHeight * 1.24 + droopOffset),
      w * 0.20 * canopyScale,
      canopyDark,
    );
    canvas.drawCircle(
      Offset(-w * 0.09, -trunkHeight * 1.16 + droopOffset),
      w * 0.14 * canopyScale,
      canopyLight,
    );
    canvas.drawCircle(
      Offset(w * 0.10, -trunkHeight * 1.14 + droopOffset),
      w * 0.13 * canopyScale,
      canopyLight,
    );

    // Progressive golden mustard blossoms across canopy (4 -> 8 blossoms)
    if (condition != PlantCondition.dormant) {
      final canopyBlossoms = <(Offset, double, double)>[
        (Offset(-w * 0.22, -trunkHeight * 1.10 + droopOffset), w * 0.032, 0.0),
        (Offset(w * 0.21, -trunkHeight * 1.08 + droopOffset), w * 0.032, 0.0),
        (Offset(-w * 0.05, -trunkHeight * 1.32 + droopOffset), w * 0.036, 0.0),
        (Offset(w * 0.08, -trunkHeight * 1.22 + droopOffset), w * 0.030, 0.0),
        (Offset(-w * 0.13, -trunkHeight * 1.20 + droopOffset), w * 0.028, 0.22),
        (Offset(w * 0.14, -trunkHeight * 1.18 + droopOffset), w * 0.028, 0.45),
        (Offset(0, -trunkHeight * 1.10 + droopOffset), w * 0.030, 0.68),
        (Offset(w * 0.04, -trunkHeight * 1.36 + droopOffset), w * 0.032, 0.88),
      ];
      for (final (offset, radius, threshold) in canopyBlossoms) {
        if (p >= threshold) {
          final scale = threshold == 0.0
              ? (0.95 + p * 0.10)
              : ((p - threshold) / (1.0 - threshold)).clamp(0.5, 1.0);
          _drawBlossom(canvas, offset, radius * scale);
        }
      }
    }
  }

  void _drawStem(Canvas canvas, double height, double width) {
    final paint = Paint()
      ..color = _leafPrimary
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(
        _droopFactor * 16,
        -height * 0.5,
        _droopFactor * 22,
        -height,
      );
    canvas.drawPath(path, paint);
  }

  void _drawBranch(
    Canvas canvas,
    Offset start,
    Offset end,
    double width, {
    Color? color,
  }) {
    final paint = Paint()
      ..color = color ?? _leafPrimary
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(start, end, paint);
  }

  void _drawLeaf(
    Canvas canvas,
    Offset anchor,
    double length,
    double angle,
    Color color,
  ) {
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(angle);

    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(length * 0.45, -length * 0.42, length, 0)
      ..quadraticBezierTo(length * 0.45, length * 0.42, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  void _drawBlossom(Canvas canvas, Offset center, double radius) {
    final petalPaint = Paint()..color = AppColors.mustardGold;
    for (var i = 0; i < 4; i++) {
      final a = (i * math.pi / 2) + math.pi / 4;
      canvas.drawCircle(
        Offset(
          center.dx + math.cos(a) * radius * 0.65,
          center.dy + math.sin(a) * radius * 0.65,
        ),
        radius * 0.55,
        petalPaint,
      );
    }
    canvas.drawCircle(
      center,
      radius * 0.38,
      Paint()..color = const Color(0xFFFFF2B2),
    );
  }

  @override
  bool shouldRepaint(covariant _MustardPlantPainter oldDelegate) {
    return oldDelegate.stage != stage ||
        oldDelegate.condition != condition ||
        oldDelegate.stageProgress != stageProgress ||
        oldDelegate.nourishPulse != nourishPulse ||
        oldDelegate.sway != sway ||
        oldDelegate.isDark != isDark;
  }
}
