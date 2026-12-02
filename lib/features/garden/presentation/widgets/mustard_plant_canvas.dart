import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/growth_engine.dart';

/// Original animated botanical illustration of the Mustard Seed across
/// all 7 growth stages and 4 plant conditions.
class MustardPlantCanvas extends StatefulWidget {
  const MustardPlantCanvas({
    super.key,
    required this.stage,
    required this.condition,
    this.size = 240,
  });

  final GrowthStage stage;
  final PlantCondition condition;
  final double size;

  @override
  State<MustardPlantCanvas> createState() => _MustardPlantCanvasState();
}

class _MustardPlantCanvasState extends State<MustardPlantCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swayController;

  @override
  void initState() {
    super.initState();
    _swayController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _swayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label:
          '${widget.stage.title} illustration, status: ${widget.condition.label}',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _swayController,
          builder: (context, _) {
            final sway = math.sin(_swayController.value * math.pi) * 0.035;
            return CustomPaint(
              painter: _MustardPlantPainter(
                stage: widget.stage,
                condition: widget.condition,
                sway: sway,
                isDark: isDark,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MustardPlantPainter extends CustomPainter {
  _MustardPlantPainter({
    required this.stage,
    required this.condition,
    required this.sway,
    required this.isDark,
  });

  final GrowthStage stage;
  final PlantCondition condition;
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

    // 1. Soft sunlit botanical halo behind the plant
    final haloColor = condition == PlantCondition.healthy
        ? AppColors.mustardGold.withValues(alpha: isDark ? 0.14 : 0.16)
        : AppColors.sageGreen.withValues(alpha: isDark ? 0.08 : 0.10);
    canvas.drawCircle(
      Offset(cx, h * 0.46),
      w * 0.38,
      Paint()..color = haloColor,
    );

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

    // 3. Draw stage-specific plant with gentle sway
    canvas.save();
    canvas.translate(cx, groundY);
    canvas.rotate(sway * (1 - _droopFactor * 0.5));

    switch (stage) {
      case GrowthStage.mustardSeed:
        _drawMustardSeed(canvas, w, h);
        break;
      case GrowthStage.germinatingSeed:
        _drawGerminatingSeed(canvas, w, h);
        break;
      case GrowthStage.sprout:
        _drawSprout(canvas, w, h);
        break;
      case GrowthStage.youngPlant:
        _drawYoungPlant(canvas, w, h);
        break;
      case GrowthStage.growingPlant:
        _drawGrowingPlant(canvas, w, h);
        break;
      case GrowthStage.flourishingPlant:
        _drawFlourishingPlant(canvas, w, h);
        break;
      case GrowthStage.matureTree:
        _drawMatureTree(canvas, w, h);
        break;
    }

    canvas.restore();
  }

  void _drawMustardSeed(Canvas canvas, double w, double h) {
    // Warm golden glow around the tiny seed
    canvas.drawCircle(
      Offset(0, -h * 0.04),
      w * 0.085,
      Paint()..color = AppColors.mustardGold.withValues(alpha: 0.28),
    );
    // The tiny mustard seed itself
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, -h * 0.04),
        width: w * 0.075,
        height: w * 0.06,
      ),
      Paint()..color = AppColors.mustardGold,
    );
    canvas.drawCircle(
      Offset(-w * 0.012, -h * 0.048),
      w * 0.012,
      Paint()..color = const Color(0xFFFFE699),
    );
  }

  void _drawGerminatingSeed(Canvas canvas, double w, double h) {
    // Small seed
    _drawMustardSeed(canvas, w, h);
    // Tiny emerging shoot
    final shootPaint = Paint()
      ..color = _leafHighlight
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(0, -h * 0.06)
      ..quadraticBezierTo(w * 0.03, -h * 0.14, w * 0.01, -h * 0.19);
    canvas.drawPath(path, shootPaint);

    // Tiny bud tip
    _drawLeaf(
      canvas,
      Offset(w * 0.01, -h * 0.19),
      w * 0.07,
      -0.4 + _droopFactor,
      _leafHighlight,
    );
  }

  void _drawSprout(Canvas canvas, double w, double h) {
    final stemHeight = h * 0.28;
    _drawStem(canvas, stemHeight, 5);
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.92),
      w * 0.13,
      -0.65 - _droopFactor,
      _leafPrimary,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.92),
      w * 0.13,
      0.65 + _droopFactor,
      _leafHighlight,
    );
  }

  void _drawYoungPlant(Canvas canvas, double w, double h) {
    final stemHeight = h * 0.40;
    _drawStem(canvas, stemHeight, 6);
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.45),
      w * 0.14,
      -0.85 - _droopFactor,
      _leafPrimary,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.55),
      w * 0.14,
      0.85 + _droopFactor,
      _leafHighlight,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.88),
      w * 0.15,
      -0.55 - _droopFactor,
      _leafHighlight,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.88),
      w * 0.15,
      0.55 + _droopFactor,
      _leafPrimary,
    );
  }

  void _drawGrowingPlant(Canvas canvas, double w, double h) {
    final stemHeight = h * 0.48;
    _drawStem(canvas, stemHeight, 7.5);
    _drawBranch(
      canvas,
      Offset(0, -stemHeight * 0.42),
      Offset(-w * 0.16, -stemHeight * 0.65),
      4.5,
    );
    _drawBranch(
      canvas,
      Offset(0, -stemHeight * 0.48),
      Offset(w * 0.16, -stemHeight * 0.72),
      4.5,
    );

    _drawLeaf(
      canvas,
      Offset(-w * 0.16, -stemHeight * 0.65),
      w * 0.14,
      -0.7 - _droopFactor,
      _leafPrimary,
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.16, -stemHeight * 0.72),
      w * 0.14,
      0.7 + _droopFactor,
      _leafHighlight,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.78),
      w * 0.14,
      -0.5 - _droopFactor,
      _leafHighlight,
    );
    _drawLeaf(
      canvas,
      Offset(0, -stemHeight * 0.78),
      w * 0.14,
      0.5 + _droopFactor,
      _leafPrimary,
    );
    _drawLeaf(canvas, Offset(0, -stemHeight), w * 0.13, 0.0, _leafHighlight);
  }

  void _drawFlourishingPlant(Canvas canvas, double w, double h) {
    _drawGrowingPlant(canvas, w, h);
    final stemHeight = h * 0.52;
    // Extra foliage clusters
    _drawLeaf(
      canvas,
      Offset(-w * 0.11, -stemHeight * 0.88),
      w * 0.15,
      -0.4 - _droopFactor,
      _leafPrimary,
    );
    _drawLeaf(
      canvas,
      Offset(w * 0.11, -stemHeight * 0.88),
      w * 0.15,
      0.4 + _droopFactor,
      _leafPrimary,
    );

    // Golden mustard blossoms
    if (condition != PlantCondition.dormant) {
      _drawBlossom(canvas, Offset(-w * 0.18, -stemHeight * 0.66), w * 0.032);
      _drawBlossom(canvas, Offset(w * 0.17, -stemHeight * 0.74), w * 0.032);
      _drawBlossom(canvas, Offset(0, -stemHeight * 1.02), w * 0.038);
    }
  }

  void _drawMatureTree(Canvas canvas, double w, double h) {
    final trunkHeight = h * 0.44;
    final trunkPaint = Paint()
      ..color = AppColors.earthBrown
      ..strokeWidth = 14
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

    // Lush layered botanical canopy
    final droopOffset = _droopFactor * h * 0.08;
    final canopyDark = Paint()..color = _leafPrimary;
    final canopyLight = Paint()..color = _leafHighlight;

    canvas.drawCircle(
      Offset(-w * 0.20, -trunkHeight * 1.05 + droopOffset),
      w * 0.16,
      canopyDark,
    );
    canvas.drawCircle(
      Offset(w * 0.20, -trunkHeight * 1.05 + droopOffset),
      w * 0.16,
      canopyDark,
    );
    canvas.drawCircle(
      Offset(0, -trunkHeight * 1.24 + droopOffset),
      w * 0.20,
      canopyDark,
    );
    canvas.drawCircle(
      Offset(-w * 0.09, -trunkHeight * 1.16 + droopOffset),
      w * 0.14,
      canopyLight,
    );
    canvas.drawCircle(
      Offset(w * 0.10, -trunkHeight * 1.14 + droopOffset),
      w * 0.13,
      canopyLight,
    );

    // Golden mustard blossoms across canopy
    if (condition != PlantCondition.dormant) {
      _drawBlossom(
        canvas,
        Offset(-w * 0.22, -trunkHeight * 1.10 + droopOffset),
        w * 0.032,
      );
      _drawBlossom(
        canvas,
        Offset(w * 0.21, -trunkHeight * 1.08 + droopOffset),
        w * 0.032,
      );
      _drawBlossom(
        canvas,
        Offset(-w * 0.05, -trunkHeight * 1.32 + droopOffset),
        w * 0.036,
      );
      _drawBlossom(
        canvas,
        Offset(w * 0.08, -trunkHeight * 1.22 + droopOffset),
        w * 0.030,
      );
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
        oldDelegate.sway != sway ||
        oldDelegate.isDark != isDark;
  }
}
