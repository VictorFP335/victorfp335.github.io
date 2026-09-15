/// AnalyticsService
///
/// Camada de repositório/agregação que lê os dados já existentes no SQLite
/// local (via DatabaseHelper) e os transforma em séries prontas para o
/// DataScienceService (regressão, correlação, health score) e para os
/// gráficos da aba Analytics.
library;

import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/user.dart';
import 'data_science_service.dart';

class DailyAggregate {
  final DateTime date;
  final int calorias; // ingeridas
  final int exercicio; // calorias gastas
  final int aguaMl;
  final double? peso; // null se não houve registro de peso nesse dia

  DailyAggregate({
    required this.date,
    required this.calorias,
    required this.exercicio,
    required this.aguaMl,
    this.peso,
  });
}

class AnalyticsSummary {
  final double avgCalorias7;
  final double avgCalorias30;
  final double avgCalorias90;
  final double weightTrendKgPerWeek; // negativo = perdendo peso
  final double intakeTrendKcalPerWeek;
  final double exerciseTrendKcalPerWeek;
  final double consistency; // 0.0-1.0: dias com pelo menos um registro / dias do período
  final WeightPrediction weightPrediction;
  final List<CorrelationResult> correlations;
  final HealthScoreBreakdown healthScore;
  final Map<int, double> heatmapByWeekday; // 1=segunda ... 7=domingo -> média kcal ingeridas

  AnalyticsSummary({
    required this.avgCalorias7,
    required this.avgCalorias30,
    required this.avgCalorias90,
    required this.weightTrendKgPerWeek,
    required this.intakeTrendKcalPerWeek,
    required this.exerciseTrendKcalPerWeek,
    required this.consistency,
    required this.weightPrediction,
    required this.correlations,
    required this.healthScore,
    required this.heatmapByWeekday,
  });
}

class AnalyticsService {
  static const int waterGoalDefaultRatio = 1; // meta real vem de user.calcularMetaAgua()

  /// Monta a série diária unificada (últimos [days] dias) cruzando
  /// refeições, exercícios, água e peso.
  static Future<List<DailyAggregate>> buildDailySeries(
    User user, {
    int days = 90,
  }) async {
    final db = DatabaseHelper.instance;
    final today = DateTime.now();
    final start = today.subtract(Duration(days: days - 1));

    final refeicoes = await db.getRefeicoesByUser(user.id!);
    final exercicios = await db.getExerciciosByUser(user.id!);
    final pesos = await db.getPesoLogsByUser(user.id!);
    final aguas = await db.getAguaByUser(user.id!);

    final Map<String, int> caloriasPorDia = {};
    final Map<String, int> gastoPorDia = {};
    final Map<String, double> pesoPorDia = {};
    final Map<String, int> aguaPorDia = {};

    for (final r in refeicoes) {
      final dia = _normalizeDate(r.data);
      if (dia == null) continue;
      caloriasPorDia[dia] = (caloriasPorDia[dia] ?? 0) + r.calorias;
    }
    for (final e in exercicios) {
      final dia = _normalizeDate(e.data);
      if (dia == null) continue;
      gastoPorDia[dia] = (gastoPorDia[dia] ?? 0) + e.calorias;
    }
    for (final p in pesos) {
      final dia = _normalizeDate(p.dataCrua) ?? _normalizeDate(p.data);
      if (dia == null) continue;
      pesoPorDia[dia] = p.valor; // último registro do dia "vence" naturalmente pela ordem
    }
    for (final a in aguas) {
      final dia = _normalizeDate(a.data);
      if (dia == null) continue;
      aguaPorDia[dia] = (aguaPorDia[dia] ?? 0) + a.quantidadeMl;
    }

    final result = <DailyAggregate>[];
    for (var i = 0; i < days; i++) {
      final d = DateTime(start.year, start.month, start.day + i);
      final key = DateFormat('yyyy-MM-dd').format(d);
      result.add(DailyAggregate(
        date: d,
        calorias: caloriasPorDia[key] ?? 0,
        exercicio: gastoPorDia[key] ?? 0,
        aguaMl: aguaPorDia[key] ?? 0,
        peso: pesoPorDia[key],
      ));
    }
    return result;
  }

  /// Aceita tanto "yyyy-MM-dd...", "yyyy-MM-ddTHH:mm:ss" (ISO) quanto
  /// "dd/MM/yyyy" (formato usado em alguns registros de peso) e devolve
  /// sempre "yyyy-MM-dd".
  static String? _normalizeDate(String raw) {
    try {
      if (raw.contains('-')) {
        return raw.substring(0, 10);
      }
      if (raw.contains('/')) {
        final parts = raw.split(' ')[0].split('/');
        if (parts.length == 3) {
          final dd = parts[0].padLeft(2, '0');
          final mm = parts[1].padLeft(2, '0');
          final yyyy = parts[2];
          return '$yyyy-$mm-$dd';
        }
      }
    } catch (_) {}
    return null;
  }

  static double _avg(Iterable<num> values) {
    final list = values.toList();
    if (list.isEmpty) return 0;
    return list.fold<num>(0, (a, b) => a + b) / list.length;
  }

  /// Calcula a inclinação semanal (kg/semana ou kcal/semana) de uma série
  /// usando a mesma regressão linear do DataScienceService.
  static double _weeklyTrend(List<DateTime> dates, List<double> values) {
    if (values.length < 3) return 0;
    final first = dates.first;
    final xsDays = dates.map((d) => d.difference(first).inHours / 24.0).toList();
    final reg = DataScienceService.linearRegression(xsDays, values);
    return reg.slope * 7; // por dia -> por semana
  }

  /// Constrói o resumo completo de Analytics: médias, tendências,
  /// previsão de peso, correlações e health score.
  static Future<AnalyticsSummary> buildSummary(User user) async {
    final daily = await buildDailySeries(user, days: 90);

    final last7 = daily.sublist(daily.length - 7);
    final last30 = daily.sublist(daily.length - 30);
    final last90 = daily;

    final avg7 = _avg(last7.map((d) => d.calorias));
    final avg30 = _avg(last30.map((d) => d.calorias));
    final avg90 = _avg(last90.map((d) => d.calorias));

    // Série de peso real (apenas dias com registro) para regressão/previsão.
    final pesoLogsRaw = daily.where((d) => d.peso != null).toList();
    final pesoDates = pesoLogsRaw.map((d) => d.date).toList();
    final pesoValues = pesoLogsRaw.map((d) => d.peso!).toList();
    if (pesoValues.isEmpty) {
      pesoValues.add(user.peso);
      pesoDates.add(DateTime.now());
    }

    final prediction = DataScienceService.predictWeight(
      dates: pesoDates,
      weights: pesoValues,
    );

    final weightTrend = _weeklyTrend(pesoDates, pesoValues);
    final intakeTrend = _weeklyTrend(
        last30.map((d) => d.date).toList(), last30.map((d) => d.calorias.toDouble()).toList());
    final exerciseTrend = _weeklyTrend(
        last30.map((d) => d.date).toList(), last30.map((d) => d.exercicio.toDouble()).toList());

    // Consistência: dias dos últimos 30 com pelo menos 1 refeição OU 1 exercício registrado.
    final diasComRegistro = last30.where((d) => d.calorias > 0 || d.exercicio > 0).length;
    final consistency = diasComRegistro / last30.length;

    // ── Correlações (apenas nos dias em que há registro de peso) ──
    final pesoSeries = <double>[];
    final caloriasSeries = <double>[];
    final exercicioSeries = <double>[];
    final aguaSeries = <double>[];
    for (final d in daily) {
      if (d.peso == null) continue;
      pesoSeries.add(d.peso!);
      caloriasSeries.add(d.calorias.toDouble());
      exercicioSeries.add(d.exercicio.toDouble());
      aguaSeries.add(d.aguaMl.toDouble());
    }

    final correlations = <CorrelationResult>[
      DataScienceService.correlation(
        seriesA: pesoSeries, seriesB: exercicioSeries, labelA: 'Peso', labelB: 'Exercícios'),
      DataScienceService.correlation(
        seriesA: pesoSeries, seriesB: caloriasSeries, labelA: 'Peso', labelB: 'Calorias'),
      DataScienceService.correlation(
        seriesA: pesoSeries, seriesB: aguaSeries, labelA: 'Peso', labelB: 'Água'),
      DataScienceService.correlation(
        seriesA: caloriasSeries, seriesB: exercicioSeries, labelA: 'Calorias', labelB: 'Exercícios'),
    ];

    // ── Health Score ──
    final bmr = user.calcularBMR();
    final metaAgua = user.calcularMetaAgua();
    const exerciseGoalKcalPerDay = 300.0; // meta de referência (configurável no futuro)

    final caloricAdherenceAvg = _avg(last7.map((d) {
      final meta = bmr;
      if (meta == 0) return 1.0;
      return (d.calorias / meta).clamp(0.0, 2.0);
    }));

    final waterAdherenceAvg = _avg(last7.map((d) {
      if (metaAgua == 0) return 0.0;
      return (d.aguaMl / metaAgua).clamp(0.0, 1.5);
    }));

    final exerciseAdherenceAvg = _avg(last7.map((d) {
      return (d.exercicio / exerciseGoalKcalPerDay).clamp(0.0, 1.5);
    }));

    // Tendência de peso alinhada ao objetivo do usuário (perder/manter/ganhar).
    double weightTrendRatio;
    final objetivo = (user.objetivo ?? '').toLowerCase();
    if (objetivo.contains('perder') || objetivo.contains('redu')) {
      weightTrendRatio = weightTrend <= 0 ? 1.0 : (1.0 - (weightTrend / 1.0)).clamp(0.0, 1.0);
    } else if (objetivo.contains('ganhar') || objetivo.contains('massa') || objetivo.contains('bulk')) {
      weightTrendRatio = weightTrend >= 0 ? 1.0 : (1.0 + (weightTrend / 1.0)).clamp(0.0, 1.0);
    } else {
      // Manter peso: quanto mais perto de zero a tendência, melhor.
      weightTrendRatio = (1.0 - weightTrend.abs() / 1.0).clamp(0.0, 1.0);
    }

    final healthScore = DataScienceService.calculateHealthScore(
      caloricGoalAdherence: caloricAdherenceAvg,
      waterAdherence: waterAdherenceAvg,
      exerciseAdherence: exerciseAdherenceAvg,
      consistency: consistency,
      weightTrendScoreRatio: weightTrendRatio,
    );

    // ── Heatmap por dia da semana (1=segunda ... 7=domingo) ──
    final Map<int, List<int>> caloriasPorDiaSemana = {};
    for (final d in last90) {
      caloriasPorDiaSemana.putIfAbsent(d.date.weekday, () => []).add(d.calorias);
    }
    final heatmap = <int, double>{};
    for (var w = 1; w <= 7; w++) {
      heatmap[w] = _avg(caloriasPorDiaSemana[w] ?? []);
    }

    return AnalyticsSummary(
      avgCalorias7: avg7,
      avgCalorias30: avg30,
      avgCalorias90: avg90,
      weightTrendKgPerWeek: weightTrend,
      intakeTrendKcalPerWeek: intakeTrend,
      exerciseTrendKcalPerWeek: exerciseTrend,
      consistency: consistency,
      weightPrediction: prediction,
      correlations: correlations,
      healthScore: healthScore,
      heatmapByWeekday: heatmap,
    );
  }
}
