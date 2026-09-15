import 'package:flutter/material.dart';
import 'dart:math';
import '../services/data_science_service.dart';
import '../utils/theme.dart';
import 'info_tooltip_widget.dart';

/// Indicador circular de Health Score (0-100), no estilo de anéis de
/// atividade de apps fitness (Apple Health / Google Fit).
class HealthScoreWidget extends StatelessWidget {
  final HealthScoreBreakdown score;
  const HealthScoreWidget({super.key, required this.score});

  Color get _color {
    if (score.total < 40) return AppColors.danger;
    if (score.total < 60) return AppColors.warning;
    if (score.total < 80) return AppColors.primary;
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.favorite, color: _color, size: 18),
                const SizedBox(width: 6),
                Text('Health Score',
                    style: TextStyle(
                        color: AppColors.textMain,
                        fontWeight: FontWeight.bold,
                        fontSize: 15)),
                const InfoTooltipWidget(
                  title: 'Health Score',
                  description: 'Um algoritmo inteligente que analisa simultaneamente sua consistência, ingestão calórica (se está de acordo com a TMB), hidratação, frequência de exercícios e tendência do peso. Juntos, esses dados geram uma pontuação de saúde geral de 0 a 100.',
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 160,
              height: 160,
              child: CustomPaint(
                painter: _RingPainter(progress: score.total / 100, color: _color),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${score.total}',
                          style: TextStyle(
                              color: _color,
                              fontSize: 38,
                              fontWeight: FontWeight.bold)),
                      Text(score.classification,
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _breakdownRow('Meta calórica', score.caloricGoalScore, 30),
            _breakdownRow('Água', score.waterScore, 25),
            _breakdownRow('Exercícios', score.exerciseScore, 20),
            _breakdownRow('Consistência', score.consistencyScore, 15),
            _breakdownRow('Tendência de peso', score.weightTrendScore, 10),
          ],
        ),
      ),
    );
  }

  Widget _breakdownRow(String label, int value, int max) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ),
          SizedBox(
            width: 90,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value / max,
                minHeight: 6,
                backgroundColor: AppColors.bgInput,
                color: _color,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 36,
            child: Text('$value/$max',
                textAlign: TextAlign.right,
                style: TextStyle(color: AppColors.textMain, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress; // 0.0 - 1.0
  final Color color;
  _RingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 8;

    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    final sweep = 2 * pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweep,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
