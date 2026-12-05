import 'dart:async';

import 'package:flutter/material.dart';

/// Displays the full-bleed splash artwork briefly on cold start and fades out
/// cleanly into the underlying app content.
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({
    super.key,
    required this.child,
    this.holdDuration = const Duration(milliseconds: 900),
    this.fadeDuration = const Duration(milliseconds: 350),
  });

  static const String assetPath = 'assets/splash/splash.webp';

  final Widget child;
  final Duration holdDuration;
  final Duration fadeDuration;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  Timer? _holdTimer;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.fadeDuration,
    );
    _opacity = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _dismissed = true;
        });
      }
    });
    _holdTimer = Timer(widget.holdDuration, () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_dismissed)
          IgnorePointer(
            child: FadeTransition(
              opacity: _opacity,
              child: ColoredBox(
                color: const Color(0xFFFDF8ED),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      SplashOverlay.assetPath,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                    ),
                    const Align(
                      alignment: Alignment(0, 0.85),
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3.5,
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
