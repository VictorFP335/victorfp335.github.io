import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/composicao_corporal.dart';

enum _Period { semanal, mensal, anual }

enum _Metric {
  percGordura,
  massaMagra,
  massaMuscular,
  peso,
  imc,
  aguaCorporal,
  tmb,
  tdee,
}

extension _MetricLabel on _Metric {
  String get label {
    switch (this) {
      case _Metric.percGordura: return '% Gordura';
      case _Metric.massaMagra: return 'M. Magra (kg)';
      case _Metric.massaMuscular: return 'M. Muscular (kg)';
      case _Metric.peso: return 'Peso (kg)';
      case _Metric.imc: return 'IMC';
      case _Metric.aguaCorporal: return 'Água (%)';
      case _Metric.tmb: return 'TMB (kcal)';
      case _Metric.tdee: return 'TDEE (kcal)';
    }
  }

  double valueOf(ComposicaoCorporal c) {
    switch (this) {
      case _Metric.percGordura: return c.percGordura;
      case _Metric.massaMagra: return c.massaMagra;
      case _Metric.massaMuscular: return c.massaMuscular;
      case _Metric.peso: return c.peso;
      case _Metric.imc: return c.imc;
      case _Metric.aguaCorporal: return c.aguaCorporal;
      case _Metric.tmb: return c.tmb;
      case _Metric.tdee: return c.tdee;
    }
  }

  Color get color {
    switch (this) {
      case _Metric.percGordura: return const Color(0xFFEF4444);
      case _Metric.massaMagra: return const Color(0xFF38BDF8);
      case _Metric.massaMuscular: return const Color(0xFF8B5CF6);
      case _Metric.peso: return const Color(0xFFF59E0B);
      case _Metric.imc: return const Color(0xFF10B981);
      case _Metric.aguaCorporal: return const Color(0xFF06B6D4);
      case _Metric.tmb: return const Color(0xFFEC4899);
      case _Metric.tdee: return const Color(0xFFF97316);
    }
  }
}

/// Gráfico de evolução histórica das métricas de composição corporal.
class EvolutionChart extends StatefulWidget {
  final List<ComposicaoCorporal> historico;

  const EvolutionChart({super.key, required this.historico});

  @override
  State<EvolutionChart> createState() => _EvolutionChartState();
}

class _EvolutionChartState extends State<EvolutionChart> {
  _Period _period = _Period.mensal;
  _Metric _metric = _Metric.percGordura;

  List<ComposicaoCorporal> get _filtered {
    final sorted = List<ComposicaoCorporal>.from(widget.historico)
      ..sort((a, b) => a.dataCrua.compareTo(b.dataCrua));

    final now = DateTime.now();
    final cutoff = switch (_period) {
      _Period.semanal => now.subtract(const Duration(days: 7)),
      _Period.mensal => now.subtract(const Duration(days: 30)),
      _Period.anual => now.subtract(const Duration(days: 365)),
    };

    return sorted
        .where((c) =>
            (DateTime.tryParse(c.dataCrua) ?? now).isAfter(cutoff))
        .toList();
  }

  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    return switch (_period) {
      _Period.semanal => '${dt.day}/${dt.month}',
      _Period.mensal => '${dt.day}/${dt.month}',
      _Period.anual => '${dt.month}/${dt.year.toString().substring(2)}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgCard = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textMuted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final data = _filtered;

    return Container(
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title + period selector
          Row(children: [
            Expanded(
              child: Text('📈 Evolução',
                  style: TextStyle(
                      color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
                      fontWeight: FontWeight.bold,
                      fontSize: 15)),
            ),
            _PeriodToggle(
              selected: _period,
              onSelect: (p) => setState(() => _period = p),
            ),
          ]),
          const SizedBox(height: 10),

          // Metric selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _Metric.values.map((m) {
                final sel = m == _metric;
                return GestureDetector(
                  onTap: () => setState(() => _metric = m),
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: sel
                          ? m.color.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: sel
                            ? m.color
                            : textMuted.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(m.label,
                        style: TextStyle(
                          color: sel ? m.color : textMuted,
                          fontSize: 11,
                          fontWeight:
                              sel ? FontWeight.bold : FontWeight.normal,
                        )),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Chart
          if (data.length < 2)
            SizedBox(
              height: 140,
              child: Center(
                child: Text(
                  'Registre mais medições para ver a evolução.',
                  style: TextStyle(color: textMuted, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            SizedBox(
              height: 160,
              child: LineChart(
                LineChartData(
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => spots.map((s) {
                        final entry = data[s.x.toInt()];
                        final date = _formatDate(entry.dataCrua);
                        return LineTooltipItem(
                          '$date\n${s.y.toStringAsFixed(1)}',
                          TextStyle(
                              color: _metric.color,
                              fontWeight: FontWeight.bold,
                              fontSize: 11),
                        );
                      }).toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(data.length,
                          (i) => FlSpot(i.toDouble(), _metric.valueOf(data[i]))),
                      isCurved: true,
                      curveSmoothness: 0.35,
                      color: _metric.color,
                      barWidth: 2.5,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, pct, bar, idx) =>
                            FlDotCirclePainter(
                          radius: 3,
                          color: _metric.color,
                          strokeWidth: 1.5,
                          strokeColor: Colors.white,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            _metric.color.withValues(alpha: 0.25),
                            _metric.color.withValues(alpha: 0.0),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: textMuted.withValues(alpha: 0.1),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 38,
                        getTitlesWidget: (v, _) => Text(
                          v.toStringAsFixed(0),
                          style: TextStyle(color: textMuted, fontSize: 9),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: data.length > 10
                            ? (data.length / 5).ceilToDouble()
                            : 1,
                        getTitlesWidget: (v, _) {
                          final idx = v.toInt();
                          if (idx < 0 || idx >= data.length) {
                            return const SizedBox();
                          }
                          return Text(
                            _formatDate(data[idx].dataCrua),
                            style: TextStyle(color: textMuted, fontSize: 9),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PeriodToggle extends StatelessWidget {
  final _Period selected;
  final ValueChanged<_Period> onSelect;

  const _PeriodToggle({required this.selected, required this.onSelect});

  static const _items = <Map<String, dynamic>>[
    {'period': _Period.semanal, 'label': '7d'},
    {'period': _Period.mensal, 'label': '30d'},
    {'period': _Period.anual, 'label': '1a'},
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _items.map((item) {
          final p = item['period'] as _Period;
          final l = item['label'] as String;
          final sel = p == selected;
          return GestureDetector(
            onTap: () => onSelect(p),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: sel ? const Color(0xFF38BDF8) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                l,
                style: TextStyle(
                  color: sel
                      ? Colors.white
                      : isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                  fontSize: 11,
                  fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
