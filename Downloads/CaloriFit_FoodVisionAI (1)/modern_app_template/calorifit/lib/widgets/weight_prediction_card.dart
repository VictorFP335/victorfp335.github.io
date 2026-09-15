import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../services/data_science_service.dart';
import '../utils/theme.dart';
import 'info_tooltip_widget.dart';

/// Card "Previsão de Peso": mostra peso atual + projeções de 7/30/90 dias
/// e um gráfico combinando o histórico real com a linha de tendência.
class WeightPredictionCard extends StatelessWidget {
  final WeightPrediction prediction;
  final List<double> historicoReal; // valores reais já registrados, em ordem

  const WeightPredictionCard({
    super.key,
    required this.prediction,
    required this.historicoReal,
  });

  @override
  Widget build(BuildContext context) {
    final insuficiente = prediction.method == 'insufficient_data';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.trending_down, color: AppColors.secondary, size: 18),
                const SizedBox(width: 6),
                Text('Previsão de Peso',
                    style: TextStyle(
                        color: AppColors.textMain,
                        fontWeight: FontWeight.bold,
                        fontSize: 15)),
                const InfoTooltipWidget(
                  title: 'Previsão de Peso',
                  description: 'O app utiliza Algoritmos de Regressão Linear Simples (Machine Learning) para traçar uma linha de tendência do seu peso histórico e projetá-lo matematicamente para o futuro. Quanto mais registros você fizer, maior será a precisão e confiança do modelo.',
                ),
                const Spacer(),
                if (!insuficiente)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Confiança ${(prediction.confidence * 100).toStringAsFixed(0)}%',
                      style: TextStyle(color: AppColors.primary, fontSize: 11),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (insuficiente)
              Text(
                'Registre seu peso por mais alguns dias para liberar a previsão (mínimo de 3 registros).',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              )
            else ...[
              Row(
                children: [
                  _predBox('Atual', prediction.currentWeight, AppColors.textMain, highlight: true),
                  _predBox('7 dias', prediction.prediction7, _trendColor(prediction.prediction7)),
                  _predBox('30 dias', prediction.prediction30, _trendColor(prediction.prediction30)),
                  _predBox('90 dias', prediction.prediction90, _trendColor(prediction.prediction90)),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(height: 160, child: _buildChart()),
            ],
          ],
        ),
      ),
    );
  }

  Color _trendColor(double predicted) {
    final diff = predicted - prediction.currentWeight;
    if (diff.abs() < 0.1) return AppColors.textMuted;
    return diff < 0 ? AppColors.success : AppColors.warning;
  }

  Widget _predBox(String label, double value, Color color, {bool highlight = false}) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: highlight ? AppColors.bgInput : AppColors.bgInput.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
            const SizedBox(height: 4),
            Text('${value.toStringAsFixed(1)}kg',
                style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildChart() {
    final realSpots = List.generate(
        historicoReal.length, (i) => FlSpot(i.toDouble(), historicoReal[i]));

    final lastX = historicoReal.isNotEmpty ? (historicoReal.length - 1).toDouble() : 0.0;
    // Eixo X fictício: histórico real + 3 pontos futuros (7/30/90 "dias" representados
    // proporcionalmente como passos seguintes no eixo, para visualização da tendência).
    final futureSpots = [
      FlSpot(lastX + 1, prediction.prediction7),
      FlSpot(lastX + 2, prediction.prediction30),
      FlSpot(lastX + 3, prediction.prediction90),
    ];

    return LineChart(LineChartData(
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 40,
          getTitlesWidget: (v, _) => Text('${v.toStringAsFixed(0)}kg',
              style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
        )),
        bottomTitles: AxisTitles(sideTitles: SideTitles(
          showTitles: true,
          getTitlesWidget: (v, _) {
            if (v == lastX + 1) return Text('7d', style: TextStyle(color: AppColors.textMuted, fontSize: 9));
            if (v == lastX + 2) return Text('30d', style: TextStyle(color: AppColors.textMuted, fontSize: 9));
            if (v == lastX + 3) return Text('90d', style: TextStyle(color: AppColors.textMuted, fontSize: 9));
            return const SizedBox();
          },
        )),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: realSpots,
          isCurved: true,
          color: AppColors.primary,
          barWidth: 2,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: true, color: AppColors.primary.withValues(alpha: 0.08)),
        ),
        LineChartBarData(
          spots: [realSpots.isNotEmpty ? realSpots.last : const FlSpot(0, 0), ...futureSpots],
          isCurved: true,
          color: AppColors.secondary,
          barWidth: 2,
          dashArray: [6, 4],
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, bar, index) =>
                FlDotCirclePainter(radius: 3, color: AppColors.secondary, strokeWidth: 0),
          ),
        ),
      ],
    ));
  }
}
