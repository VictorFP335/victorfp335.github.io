import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/analytics_service.dart';
import '../utils/theme.dart';
import '../widgets/health_score_widget.dart';
import '../widgets/weight_prediction_card.dart';
import '../widgets/info_tooltip_widget.dart';

/// Aba "Analytics": dashboard inspirado em Looker Studio / Power BI / Tableau,
/// com KPIs, gráficos de evolução, comparações e heatmap semanal — tudo
/// calculado localmente em Dart a partir do SQLite do dispositivo.
class AnalyticsScreen extends StatefulWidget {
  final User user;
  const AnalyticsScreen({super.key, required this.user});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  AnalyticsSummary? _summary;
  List<double> _pesoHistorico = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final summary = await AnalyticsService.buildSummary(widget.user);
    final daily = await AnalyticsService.buildDailySeries(widget.user, days: 90);
    final pesos = daily.where((d) => d.peso != null).map((d) => d.peso!).toList();
    setState(() {
      _summary = summary;
      _pesoHistorico = pesos;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: _loading || _summary == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _kpiGrid(_summary!),
                  const SizedBox(height: 12),
                  WeightPredictionCard(
                    prediction: _summary!.weightPrediction,
                    historicoReal: _pesoHistorico,
                  ),
                  const SizedBox(height: 12),
                  HealthScoreWidget(score: _summary!.healthScore),
                  const SizedBox(height: 12),
                  _comparisonCard(_summary!),
                  const SizedBox(height: 12),
                  _heatmapCard(_summary!),
                  const SizedBox(height: 12),
                  _insightsCard(_summary!),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  // ── KPIs ────────────────────────────────────────────────
  Widget _kpiGrid(AnalyticsSummary s) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.7,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: [
        _kpiCard('Média Calorias (7d)', '${s.avgCalorias7.toStringAsFixed(0)} kcal', AppColors.primary, Icons.local_fire_department),
        _kpiCard('Média Calorias (30d)', '${s.avgCalorias30.toStringAsFixed(0)} kcal', AppColors.secondary, Icons.local_fire_department),
        _kpiCard('Tendência de Peso', '${s.weightTrendKgPerWeek >= 0 ? "+" : ""}${s.weightTrendKgPerWeek.toStringAsFixed(2)} kg/sem', s.weightTrendKgPerWeek <= 0 ? AppColors.success : AppColors.warning, Icons.show_chart),
        _kpiCard('Consistência', '${(s.consistency * 100).toStringAsFixed(0)}%', AppColors.primary, Icons.event_available),
      ],
    );
  }

  Widget _kpiCard(String label, String value, Color color, IconData icon) {
    return Card(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Expanded(child: Text(label, style: TextStyle(color: AppColors.textMuted, fontSize: 11), maxLines: 2)),
            ]),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  // ── Comparação semanal/mensal ──────────────────────────
  Widget _comparisonCard(AnalyticsSummary s) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Comparação de Médias', style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 14),
            SizedBox(
              height: 160,
              child: BarChart(BarChartData(
                gridData: FlGridData(
                  getDrawingHorizontalLine: (_) => FlLine(color: AppColors.bgInput, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(
                    showTitles: true, reservedSize: 44,
                    getTitlesWidget: (v, _) => Text('${v.toInt()}', style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                  )),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (v, _) {
                      const labels = ['7 dias', '30 dias', '90 dias'];
                      final idx = v.toInt();
                      if (idx < 0 || idx >= labels.length) return const SizedBox();
                      return Text(labels[idx], style: TextStyle(color: AppColors.textMuted, fontSize: 10));
                    },
                  )),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                barGroups: [
                  BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: s.avgCalorias7, color: AppColors.primary, width: 28, borderRadius: BorderRadius.circular(6))]),
                  BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: s.avgCalorias30, color: AppColors.secondary, width: 28, borderRadius: BorderRadius.circular(6))]),
                  BarChartGroupData(x: 2, barRods: [BarChartRodData(toY: s.avgCalorias90, color: AppColors.warning, width: 28, borderRadius: BorderRadius.circular(6))]),
                ],
              )),
            ),
          ],
        ),
      ),
    );
  }

  // ── Heatmap por dia da semana ──────────────────────────
  Widget _heatmapCard(AnalyticsSummary s) {
    const dias = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    final maxVal = s.heatmapByWeekday.values.fold<double>(0, (a, b) => b > a ? b : a);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Heatmap de Consumo por Dia da Semana',
                    style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 15)),
                const InfoTooltipWidget(
                  title: 'Heatmap de Consumo',
                  description: 'O Mapa de Calor consolida todos os seus registros ao longo do tempo e mapeia estatisticamente a intensidade do seu consumo por dia da semana, identificando em quais dias você costuma consumir mais calorias.',
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: List.generate(7, (i) {
                final weekday = i + 1;
                final value = s.heatmapByWeekday[weekday] ?? 0;
                final intensity = maxVal == 0 ? 0.0 : (value / maxVal).clamp(0.0, 1.0);
                return Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 70,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.15 + intensity * 0.65),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(value.toStringAsFixed(0),
                            style: TextStyle(
                                color: intensity > 0.5 ? Colors.white : AppColors.textMain,
                                fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 4),
                      Text(dias[i], style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  // ── Insights de correlação ─────────────────────────────
  Widget _insightsCard(AnalyticsSummary s) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.insights, color: AppColors.secondary, size: 18),
              const SizedBox(width: 6),
              Text('Insights de Dados', style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 15)),
              const InfoTooltipWidget(
                title: 'Insights de Dados',
                description: 'O motor analítico calcula a Correlação de Pearson (de -1 a 1) entre os dados do seu dia a dia (ex: Consumo de Água vs Peso). Esse cálculo estatístico revela padrões de comportamento e ajuda a entender o que mais impacta a sua evolução.',
              ),
            ]),
            const SizedBox(height: 6),
            Text('Correlação de Pearson entre as variáveis monitoradas.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
            const SizedBox(height: 12),
            ...s.correlations.map((c) => _correlationRow(c)),
          ],
        ),
      ),
    );
  }

  Widget _correlationRow(dynamic c) {
    final value = c.value as double;
    final color = value.abs() < 0.2
        ? AppColors.textMuted
        : (value < 0 ? AppColors.success : AppColors.danger);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(c.label, style: TextStyle(color: AppColors.textMain, fontSize: 13, fontWeight: FontWeight.w600))),
              Text(value.toStringAsFixed(2), style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (value.abs()).clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: AppColors.bgInput,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(c.interpretation, style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }
}
