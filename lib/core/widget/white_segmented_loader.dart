import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

/// Compact white segmented spinner (used inside buttons).
class WhiteSegmentedLoader extends StatefulWidget {
  final double size;
  final Color color;
  final int segmentCount;
  final Duration duration;

  const WhiteSegmentedLoader({
    super.key,
    this.size = 24.0,
    this.color = Colors.white,
    this.segmentCount = 24,
    this.duration = const Duration(milliseconds: 1000),
  });

  @override
  State<WhiteSegmentedLoader> createState() => _WhiteSegmentedLoaderState();
}

class _WhiteSegmentedLoaderState extends State<WhiteSegmentedLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) => CustomPaint(
          painter: _SimpleSegmentedPainter(
            progress: _controller.value,
            color: widget.color,
            segmentCount: widget.segmentCount,
          ),
        ),
      ),
    );
  }
}

class _SimpleSegmentedPainter extends CustomPainter {
  final double progress;
  final Color color;
  final int segmentCount;

  _SimpleSegmentedPainter({
    required this.progress,
    required this.color,
    required this.segmentCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2;
    final innerRadius = outerRadius * 0.65;
    final strokeWidth = (size.width * 0.075).clamp(1.6, 3.6);

    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    final headIndex = progress * segmentCount;
    for (int i = 0; i < segmentCount; i++) {
      final diff = (headIndex - i) % segmentCount;
      final normalized = 1.0 - (diff / segmentCount);
      final opacity = (0.16 + 0.84 * math.pow(normalized, 1.8)).clamp(0.16, 1.0);

      final angle = (i * 2 * math.pi / segmentCount) - (math.pi / 2);
      final start = Offset(
        center.dx + innerRadius * math.cos(angle),
        center.dy + innerRadius * math.sin(angle),
      );
      final end = Offset(
        center.dx + (outerRadius - strokeWidth / 2) * math.cos(angle),
        center.dy + (outerRadius - strokeWidth / 2) * math.sin(angle),
      );

      paint.color = color.withOpacity(opacity);
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SimpleSegmentedPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Big twinkling-glass dual-arc segmented ring covering the centered KhmerREX logo.
class LogoRingLoader extends StatefulWidget {
  final double ringSize;
  final String title;
  final String subtitle;
  final bool showProgressBar;
  final Color accentColor;

  const LogoRingLoader({
    super.key,
    this.ringSize = 174.0,
    this.title = 'KhmerREX',
    this.subtitle = 'Preparing your workspace...',
    this.showProgressBar = true,
    this.accentColor = Colors.white,
  });

  @override
  State<LogoRingLoader> createState() => _LogoRingLoaderState();
}

class _LogoRingLoaderState extends State<LogoRingLoader>
    with TickerProviderStateMixin {
  late final AnimationController _spinCtrl;
  late final AnimationController _twinkleCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat();
    _twinkleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    _twinkleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logoBoxSize = widget.ringSize * 0.56;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: widget.ringSize,
          height: widget.ringSize,
          child: AnimatedBuilder(
            animation: Listenable.merge([_spinCtrl, _twinkleCtrl]),
            builder: (context, child) {
              final twinkle = _twinkleCtrl.value;
              final scale = 0.97 + 0.04 * twinkle;

              return Stack(
                alignment: Alignment.center,
                children: [
                  // Outer twinkling glass aura
                  Container(
                    width: widget.ringSize * 0.86,
                    height: widget.ringSize * 0.86,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.14 + 0.16 * twinkle),
                          blurRadius: 28 + 14 * twinkle,
                          spreadRadius: 4 + 5 * twinkle,
                        ),
                        BoxShadow(
                          color: const Color(0xFF7AC35D)
                              .withOpacity(0.18 + 0.16 * twinkle),
                          blurRadius: 34,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),

                  // Big dual-arc rotating segmented ring around the logo
                  CustomPaint(
                    size: Size(widget.ringSize, widget.ringSize),
                    painter: _DualArcLogoRingPainter(
                      progress: _spinCtrl.value,
                      twinkle: twinkle,
                      color: widget.accentColor,
                    ),
                  ),

                  // Frosted glass circle holding the centered logo
                  Transform.scale(
                    scale: scale,
                    child: ClipOval(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          width: logoBoxSize + 18,
                          height: logoBoxSize + 18,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.white.withOpacity(0.24 + 0.08 * twinkle),
                                Colors.white.withOpacity(0.08),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white
                                  .withOpacity(0.45 + 0.30 * twinkle),
                              width: 1.5,
                            ),
                          ),
                          child: child,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.eco,
                size: 58,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          widget.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: 0.8,
            decoration: TextDecoration.none,
            shadows: [
              Shadow(
                color: Colors.black38,
                offset: Offset(0, 3),
                blurRadius: 8,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            widget.subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.88),
              fontWeight: FontWeight.w500,
              decoration: TextDecoration.none,
            ),
          ),
        ),
        if (widget.showProgressBar) ...[
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 190,
              height: 5,
              child: LinearProgressIndicator(
                backgroundColor: Colors.white.withOpacity(0.20),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DualArcLogoRingPainter extends CustomPainter {
  final double progress;
  final double twinkle;
  final Color color;
  static const int _segmentCount = 48;

  _DualArcLogoRingPainter({
    required this.progress,
    required this.twinkle,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2;
    final headAngle = progress * 2 * math.pi;

    for (int i = 0; i < _segmentCount; i++) {
      final angle = (i * 2 * math.pi / _segmentCount) - (math.pi / 2);

      // Angular distance to the two opposite rotating bright arcs (180° apart)
      final d1 = _angleDiff(angle, headAngle);
      final d2 = _angleDiff(angle, headAngle + math.pi);
      final d = math.min(d1, d2);

      // Smooth falloff from bright/long arc (d < 0.72 rad) to short subtle tick
      final arcFactor = (1.0 - (d / 0.75)).clamp(0.0, 1.0);
      final eased = math.pow(arcFactor, 1.4).toDouble();

      final segLength =
          (size.width * 0.045) + eased * (size.width * 0.068); // short vs long
      final strokeWidth = 2.0 + eased * 2.2;
      final opacity =
      (0.28 + eased * (0.62 + 0.10 * twinkle)).clamp(0.25, 1.0);

      final rOut = outerRadius - 2.0 - (1.0 - eased) * 3.0;
      final rIn = rOut - segLength;

      final p1 = Offset(
        center.dx + rIn * math.cos(angle),
        center.dy + rIn * math.sin(angle),
      );
      final p2 = Offset(
        center.dx + rOut * math.cos(angle),
        center.dy + rOut * math.sin(angle),
      );

      final paint = Paint()
        ..color = color.withOpacity(opacity)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth;

      canvas.drawLine(p1, p2, paint);
    }
  }

  double _angleDiff(double a, double b) {
    double diff = (a - b) % (2 * math.pi);
    if (diff > math.pi) diff -= 2 * math.pi;
    if (diff < -math.pi) diff += 2 * math.pi;
    return diff.abs();
  }

  @override
  bool shouldRepaint(covariant _DualArcLogoRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.twinkle != twinkle ||
        oldDelegate.color != color;
  }
}

/// Full-screen twinkling glass logo-ring overlay for page transitions.
Future<void> showWhiteTransitionOverlay(
    BuildContext context, {
      Duration delay = const Duration(milliseconds: 700),
      String subtitle = 'Loading...',
    }) async {
  if (!context.mounted) return;
  BuildContext? overlayCtx;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    barrierColor: const Color(0xFF1B3A1B).withOpacity(0.84),
    builder: (ctx) {
      overlayCtx = ctx;
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Center(
          child: LogoRingLoader(
            ringSize: 160,
            title: 'KhmerREX',
            subtitle: subtitle,
            showProgressBar: true,
          ),
        ),
      );
    },
  );

  await Future.delayed(delay);

  if (overlayCtx != null && overlayCtx!.mounted) {
    Navigator.of(overlayCtx!, rootNavigator: true).pop();
  }
}