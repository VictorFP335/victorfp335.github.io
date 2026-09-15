import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Gauge circular animado para exibir % gordura e outras métricas circulares.
class CircularProgressGauge extends StatefulWidget {
  final double value; // valor atual
  final double min;
  final double max;
  final String label;
  final String unit;
  final Color color;
  final double size;

  const CircularProgressGauge({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.label,
    required this.unit,
    required this.color,
    this.size = 160,
  });

  @override
  State<CircularProgressGauge> createState() => _CircularProgressGaugeState();
}

class _CircularProgressGaugeState extends State<CircularProgressGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _anim = Tween<double>(begin: 0, end: _progress()).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
  }

  double _progress() {
    final range = widget.max - widget.min;
    if (range <= 0) return 0;
    return ((widget.value - widget.min) / range).clamp(0.0, 1.0);
  }

  @override
  void didUpdateWidget(covariant CircularProgressGauge old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _anim = Tween<double>(begin: _anim.value, end: _progress()).animate(
          CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
      _ctrl
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, _) => CustomPaint(
          painter: _GaugePainter(
            progress: _anim.value,
            color: widget.color,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${widget.value.toStringAsFixed(1)}${widget.unit}',
                  style: TextStyle(
                    fontSize: widget.size * 0.18,
                    fontWeight: FontWeight.bold,
                    color: widget.color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: widget.size * 0.09,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double progress;
  final Color color;

  const _GaugePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = (size.width / 2) - 10;
    const strokeWidth = 10.0;
    const startAngle = 3 * math.pi / 4; // 135°
    const sweepMax = 3 * math.pi / 2; // 270°

    // Track arc (background)
    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: radius),
      startAngle,
      sweepMax,
      false,
      trackPaint,
    );

    if (progress <= 0) return;

    // Progress arc
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweepMax * progress,
        colors: [color.withValues(alpha: 0.5), color],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepMax * progress, false, progressPaint);

    // Glow dot at the arc endpoint
    final endAngle = startAngle + sweepMax * progress;
    final dotX = cx + radius * math.cos(endAngle);
    final dotY = cy + radius * math.sin(endAngle);

    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawCircle(Offset(dotX, dotY), 7, glowPaint);

    final dotPaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(dotX, dotY), 4, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.progress != progress || old.color != color;
}
