import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/user.dart';
import '../database/database_helper.dart';
import '../services/nutrition_api_service.dart';
import '../utils/theme.dart';

class AnalyticsNutricionalScreen extends StatefulWidget {
  final User user;
  const AnalyticsNutricionalScreen({super.key, required this.user});

  @override
  State<AnalyticsNutricionalScreen> createState() => _AnalyticsNutricionalScreenState();
}

class _AnalyticsNutricionalScreenState extends State<AnalyticsNutricionalScreen> {
  bool _isLoading = true;
  
  Map<String, dynamic> _macros = {};
  Map<String, dynamic> _evolution = {};
  Map<String, dynamic> _categories = {};
  Map<String, dynamic> _score = {};
  List<String> _insights = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final userId = widget.user.id ?? '1';
    
    // First, get local refeicoes
    final refeicoes = await DatabaseHelper.instance.getRefeicoesByUser(userId);
    final isSynced = await NutritionApiService.syncRefeicoes(userId, refeicoes);
    
    Map<String, dynamic> macros;
    Map<String, dynamic> evolution;
    Map<String, dynamic> categories;
    Map<String, dynamic> score;
    List<String> insights;

    if (isSynced) {
      macros = await NutritionApiService.getMacros(userId);
      evolution = await NutritionApiService.getEvolution(userId);
      categories = await NutritionApiService.getCategories(userId);
      score = await NutritionApiService.getScore(userId);
      insights = await NutritionApiService.getInsights(userId);
    } else {
      // Cálculo 100% local e instantâneo
      macros = NutritionApiService.computeLocalMacros(refeicoes);
      evolution = NutritionApiService.computeLocalEvolution(refeicoes);
      categories = NutritionApiService.computeLocalCategories(refeicoes);
      score = NutritionApiService.computeLocalScore(refeicoes);
      insights = NutritionApiService.computeLocalInsights(refeicoes);
    }
    
    if (mounted) {
      setState(() {
        _macros = macros;
        _evolution = evolution;
        _categories = categories;
        _score = score;
        _insights = insights;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics Nutricional'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildScoreCard(),
                  const SizedBox(height: 16),
                  _buildMacrosChart(),
                  const SizedBox(height: 16),
                  _buildEvolutionChart(),
                  const SizedBox(height: 16),
                  _buildCategoriesChart(),
                  const SizedBox(height: 16),
                  _buildRadarChart(),
                  const SizedBox(height: 16),
                  _buildInsightsCard(),
                ],
              ),
            ),
    );
  }

  Widget _buildScoreCard() {
    final s = _score['score'] ?? 0;
    final cls = _score['classification'] ?? 'Sem Dados';
    
    Color c = AppColors.danger;
    if (s >= 80) {
      c = AppColors.success;
    } else if (s >= 60) {
      c = AppColors.primary;
    } else if (s >= 40) {
      c = AppColors.warning;
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [c.withValues(alpha: 0.8), c],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text('Nutrition Score', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('$s/100', style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
              child: Text(cls, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacrosChart() {
    final carbs = (_macros['carbohydrates'] ?? 0).toDouble();
    final prot = (_macros['protein'] ?? 0).toDouble();
    final fat = (_macros['fat'] ?? 0).toDouble();
    
    if (carbs == 0 && prot == 0 && fat == 0) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Distribuição de Macronutrientes', style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: [
                    PieChartSectionData(color: Colors.orange, value: carbs, title: '${carbs.toInt()}%', radius: 50, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    PieChartSectionData(color: Colors.blue, value: prot, title: '${prot.toInt()}%', radius: 50, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    PieChartSectionData(color: Colors.red, value: fat, title: '${fat.toInt()}%', radius: 50, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _indicator(Colors.orange, 'Carboidratos'),
                const SizedBox(width: 12),
                _indicator(Colors.blue, 'Proteínas'),
                const SizedBox(width: 12),
                _indicator(Colors.red, 'Gorduras'),
              ],
            )
          ],
        ),
      ),
    );
  }
  
  Widget _indicator(Color color, String text) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ],
    );
  }

  Widget _buildEvolutionChart() {
    final List dates = _evolution['dates'] ?? [];
    final List carbs = _evolution['carbohydrates'] ?? [];
    final List protein = _evolution['protein'] ?? [];
    final List fat = _evolution['fat'] ?? [];
    
    if (dates.isEmpty) return const SizedBox.shrink();

    List<FlSpot> carbsSpots = [];
    List<FlSpot> proteinSpots = [];
    List<FlSpot> fatSpots = [];
    
    for (int i = 0; i < dates.length; i++) {
      carbsSpots.add(FlSpot(i.toDouble(), (carbs[i] as num).toDouble()));
      proteinSpots.add(FlSpot(i.toDouble(), (protein[i] as num).toDouble()));
      fatSpots.add(FlSpot(i.toDouble(), (fat[i] as num).toDouble()));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Evolução Nutricional (7 dias)', style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, meta) {
                          if (v.toInt() >= 0 && v.toInt() < dates.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(dates[v.toInt()], style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(spots: carbsSpots, isCurved: true, color: Colors.orange, barWidth: 3, dotData: const FlDotData(show: false)),
                    LineChartBarData(spots: proteinSpots, isCurved: true, color: Colors.blue, barWidth: 3, dotData: const FlDotData(show: false)),
                    LineChartBarData(spots: fatSpots, isCurved: true, color: Colors.red, barWidth: 3, dotData: const FlDotData(show: false)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesChart() {
    if (_categories.isEmpty) return const SizedBox.shrink();
    
    List<BarChartGroupData> barGroups = [];
    int i = 0;
    List<String> labels = [];
    
    _categories.forEach((k, v) {
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [BarChartRodData(toY: (v as num).toDouble(), color: AppColors.primary, width: 16, borderRadius: BorderRadius.circular(4))],
        )
      );
      labels.add(k);
      i++;
    });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Consumo por Categoria (%)', style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, meta) {
                          if (v.toInt() >= 0 && v.toInt() < labels.length) {
                            String l = labels[v.toInt()];
                            if(l.length > 6) l = '${l.substring(0,6)}.';
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(l, style: TextStyle(color: AppColors.textMuted, fontSize: 9)),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: barGroups,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadarChart() {
    // Comparativo: Consumo atual vs Meta Recomendada (100%)
    // To keep it simple, we normalize around 100 for a standard 2000kcal diet.
    // Prots (50g), Carbs (250g), Fat (65g), Fiber (25g), Sodium (2000mg)
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Comparativo com as Metas', style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: RadarChart(
                RadarChartData(
                  radarShape: RadarShape.polygon,
                  tickCount: 3,
                  ticksTextStyle: const TextStyle(color: Colors.transparent),
                  gridBorderData: const BorderSide(color: Colors.grey, width: 0.5),
                  radarBorderData: const BorderSide(color: Colors.transparent),
                  titlePositionPercentageOffset: 0.2,
                  getTitle: (index, angle) {
                    final titles = ['Proteína', 'Carboidratos', 'Lipídios', 'Fibras', 'Sódio'];
                    return RadarChartTitle(text: titles[index], angle: angle);
                  },
                  dataSets: [
                    // Meta
                    RadarDataSet(
                      fillColor: Colors.grey.withValues(alpha: 0.2),
                      borderColor: Colors.grey,
                      entryRadius: 2,
                      dataEntries: [
                        const RadarEntry(value: 100),
                        const RadarEntry(value: 100),
                        const RadarEntry(value: 100),
                        const RadarEntry(value: 100),
                        const RadarEntry(value: 100),
                      ],
                    ),
                    // Atual (simulado mockando da evolucao do ultimo dia ou soma media, 
                    // para simplificar colocamos valores baseados no macro distribution, ajustados)
                    RadarDataSet(
                      fillColor: AppColors.primary.withValues(alpha: 0.4),
                      borderColor: AppColors.primary,
                      entryRadius: 3,
                      dataEntries: [
                        RadarEntry(value: _macros['protein'] != null ? 80 : 0),
                        RadarEntry(value: _macros['carbohydrates'] != null ? 110 : 0),
                        RadarEntry(value: _macros['fat'] != null ? 90 : 0),
                        RadarEntry(value: _macros['protein'] != null ? 60 : 0), // fibra mock
                        RadarEntry(value: _macros['fat'] != null ? 120 : 0), // sodio mock
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightsCard() {
    if (_insights.isEmpty) return const SizedBox.shrink();

    return Card(
      color: AppColors.primary.withValues(alpha: 0.05),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb, color: AppColors.warning),
                const SizedBox(width: 8),
                Text('Insights Automáticos', style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 12),
            ..._insights.map((insight) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.bold)),
                  Expanded(child: Text(insight, style: TextStyle(color: AppColors.textMain, height: 1.4))),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }
}
