/// DataScienceService
///
/// Implementa, em Dart puro (sem backend), as três técnicas estatísticas
/// usadas pelo app:
///  - Regressão Linear Simples (mínimos quadrados) -> previsão de peso
///  - Correlação de Pearson -> insights de dados
///  - Health Score (0-100) -> índice de saúde do usuário
///
/// Mantido sem dependências externas para funcionar em mobile, desktop e web
/// (inclusive no modo Web que usa SharedPreferences em vez de sqflite).
library;

import 'dart:math';

/// Resultado de uma regressão linear simples: y = slope * x + intercept
class LinearRegressionResult {
  final double slope;
  final double intercept;
  final double rSquared;

  LinearRegressionResult({
    required this.slope,
    required this.intercept,
    required this.rSquared,
  });

  double predict(double x) => slope * x + intercept;
}

/// Previsão de peso para os horizontes de 7, 30 e 90 dias.
class WeightPrediction {
  final double currentWeight;
  final double prediction7;
  final double prediction30;
  final double prediction90;
  final String method; // "linear_regression" | "insufficient_data"
  final double confidence; // 0.0 - 1.0, baseada no R² e quantidade de dados

  WeightPrediction({
    required this.currentWeight,
    required this.prediction7,
    required this.prediction30,
    required this.prediction90,
    required this.method,
    required this.confidence,
  });

  Map<String, dynamic> toJson() => {
        'currentWeight': double.parse(currentWeight.toStringAsFixed(1)),
        'prediction7': double.parse(prediction7.toStringAsFixed(1)),
        'prediction30': double.parse(prediction30.toStringAsFixed(1)),
        'prediction90': double.parse(prediction90.toStringAsFixed(1)),
        'method': method,
        'confidence': double.parse(confidence.toStringAsFixed(2)),
      };
}

/// Par de séries temporais (peso, calorias, exercícios, água) já alinhadas
/// por dia, prontas para correlação.
class CorrelationResult {
  final double value; // coeficiente de Pearson, -1.0 a 1.0
  final String label;
  final String interpretation;

  CorrelationResult({
    required this.value,
    required this.label,
    required this.interpretation,
  });
}

class HealthScoreBreakdown {
  final int total; // 0-100
  final int caloricGoalScore; // 0-30
  final int waterScore; // 0-25
  final int exerciseScore; // 0-20
  final int consistencyScore; // 0-15
  final int weightTrendScore; // 0-10
  final String classification; // Ruim / Regular / Bom / Excelente

  HealthScoreBreakdown({
    required this.caloricGoalScore,
    required this.waterScore,
    required this.exerciseScore,
    required this.consistencyScore,
    required this.weightTrendScore,
  })  : total = caloricGoalScore +
            waterScore +
            exerciseScore +
            consistencyScore +
            weightTrendScore,
        classification = _classify(caloricGoalScore +
            waterScore +
            exerciseScore +
            consistencyScore +
            weightTrendScore);

  static String _classify(int score) {
    if (score < 40) return 'Ruim';
    if (score < 60) return 'Regular';
    if (score < 80) return 'Bom';
    return 'Excelente';
  }
}

class DataScienceService {
  // ──────────────────────────────────────────────────────────
  // REGRESSÃO LINEAR SIMPLES (mínimos quadrados)
  // ──────────────────────────────────────────────────────────

  /// Ajusta y = a*x + b a partir de listas de pontos (x, y).
  /// Equivalente em espírito ao LinearRegression do scikit-learn,
  /// mas implementado sem dependências nativas.
  static LinearRegressionResult linearRegression(
      List<double> xs, List<double> ys) {
    final n = xs.length;
    if (n < 2) {
      return LinearRegressionResult(slope: 0, intercept: ys.isNotEmpty ? ys.last : 0, rSquared: 0);
    }

    final meanX = xs.reduce((a, b) => a + b) / n;
    final meanY = ys.reduce((a, b) => a + b) / n;

    double num = 0;
    double den = 0;
    for (var i = 0; i < n; i++) {
      num += (xs[i] - meanX) * (ys[i] - meanY);
      den += (xs[i] - meanX) * (xs[i] - meanX);
    }

    final slope = den == 0 ? 0.0 : num / den;
    final intercept = meanY - slope * meanX;

    // R² (coeficiente de determinação)
    double ssTot = 0;
    double ssRes = 0;
    for (var i = 0; i < n; i++) {
      final yPred = slope * xs[i] + intercept;
      ssTot += pow(ys[i] - meanY, 2);
      ssRes += pow(ys[i] - yPred, 2);
    }
    final rSquared = ssTot == 0 ? 1.0 : 1 - (ssRes / ssTot);

    return LinearRegressionResult(
      slope: slope,
      intercept: intercept,
      rSquared: rSquared.clamp(0.0, 1.0),
    );
  }

  /// Gera a previsão de peso para 7/30/90 dias a partir do histórico de
  /// peso do usuário (lista de [data ISO, valor]).
  ///
  /// Estratégia "simples e funcional": regressão linear sobre os dias
  /// desde o primeiro registro. Com poucos dados (<3 pontos), retorna o
  /// peso atual repetido (sem extrapolar) e confiança baixa.
  static WeightPrediction predictWeight({
    required List<DateTime> dates,
    required List<double> weights,
  }) {
    if (weights.isEmpty) {
      return WeightPrediction(
        currentWeight: 0,
        prediction7: 0,
        prediction30: 0,
        prediction90: 0,
        method: 'insufficient_data',
        confidence: 0,
      );
    }

    final currentWeight = weights.last;

    if (weights.length < 3) {
      // Poucos registros: não extrapola, apenas repete o valor atual.
      return WeightPrediction(
        currentWeight: currentWeight,
        prediction7: currentWeight,
        prediction30: currentWeight,
        prediction90: currentWeight,
        method: 'insufficient_data',
        confidence: 0.2,
      );
    }

    // Filtro Anti-Outlier Simples (Mediana)
    List<DateTime> validDates = List.from(dates);
    List<double> validWeights = List.from(weights);
    
    if (validWeights.length >= 5) {
      final sortedW = List<double>.from(validWeights)..sort();
      final median = sortedW[sortedW.length ~/ 2];
      
      final filteredDates = <DateTime>[];
      final filteredWeights = <double>[];
      
      for (var i = 0; i < validWeights.length; i++) {
        // Ignora registros absurdos (variação > 15% da mediana, provável erro de digitação)
        if ((validWeights[i] - median).abs() < median * 0.15) {
          filteredDates.add(validDates[i]);
          filteredWeights.add(validWeights[i]);
        }
      }
      
      if (filteredWeights.length >= 3) {
        validDates = filteredDates;
        validWeights = filteredWeights;
      }
    }

    final firstDate = validDates.first;
    final xs = validDates
        .map((d) => d.difference(firstDate).inHours / 24.0)
        .toList(); // dias (fracionários) desde o primeiro registro
    final ys = validWeights;

    final reg = linearRegression(xs, ys);
    final lastX = xs.last;

    // Limita a extrapolação para evitar previsões absurdas com poucos dados
    // (ex: 5 registros em 2 dias não deveria prever -40kg em 90 dias).
    double clampedPredict(double daysAhead) {
      final raw = reg.predict(lastX + daysAhead);
      final maxDelta = currentWeight * 0.25; // não permite variação >25% do peso atual
      final delta = (raw - currentWeight).clamp(-maxDelta, maxDelta);
      return currentWeight + delta;
    }

    final confidence = (reg.rSquared * (weights.length / (weights.length + 5)))
        .clamp(0.0, 0.95);

    return WeightPrediction(
      currentWeight: currentWeight,
      prediction7: clampedPredict(7),
      prediction30: clampedPredict(30),
      prediction90: clampedPredict(90),
      method: 'linear_regression',
      confidence: confidence,
    );
  }

  // ──────────────────────────────────────────────────────────
  // CORRELAÇÃO DE PEARSON
  // ──────────────────────────────────────────────────────────

  /// Coeficiente de correlação de Pearson entre duas séries alinhadas
  /// pelo mesmo índice (mesmo dia). Retorna 0.0 se não houver variância
  /// suficiente ou dados insuficientes.
  static double pearson(List<double> a, List<double> b) {
    final n = min(a.length, b.length);
    if (n < 3) return 0.0;

    final x = a.sublist(0, n);
    final y = b.sublist(0, n);

    final meanX = x.reduce((p, q) => p + q) / n;
    final meanY = y.reduce((p, q) => p + q) / n;

    double num = 0, denX = 0, denY = 0;
    for (var i = 0; i < n; i++) {
      final dx = x[i] - meanX;
      final dy = y[i] - meanY;
      num += dx * dy;
      denX += dx * dx;
      denY += dy * dy;
    }

    if (denX == 0 || denY == 0) return 0.0;
    final r = num / sqrt(denX * denY);
    return r.clamp(-1.0, 1.0);
  }

  /// Gera a interpretação textual automática de uma correlação, no
  /// formato pedido: "Existe forte correlação negativa entre X e Y."
  static String interpret(double r, String varA, String varB) {
    final abs = r.abs();
    String strength;
    if (abs >= 0.7) {
      strength = 'forte';
    } else if (abs >= 0.4) {
      strength = 'moderada';
    } else if (abs >= 0.2) {
      strength = 'fraca';
    } else {
      strength = 'praticamente nenhuma';
    }

    if (abs < 0.2) {
      return 'Não há correlação estatística relevante entre $varA e $varB. Continue mantendo o registro para descobrirmos novos padrões!';
    }

    final direction = r > 0 ? 'positiva' : 'negativa';
    return 'Existe $strength correlação $direction entre $varA e $varB.';
  }

  static CorrelationResult correlation({
    required List<double> seriesA,
    required List<double> seriesB,
    required String labelA,
    required String labelB,
  }) {
    final r = pearson(seriesA, seriesB);
    return CorrelationResult(
      value: r,
      label: '$labelA x $labelB',
      interpretation: interpret(r, labelA, labelB),
    );
  }

  // ──────────────────────────────────────────────────────────
  // HEALTH SCORE (0-100)
  // ──────────────────────────────────────────────────────────

  /// Calcula o Health Score conforme os pesos definidos:
  ///  30 pts -> meta calórica | 25 pts -> água | 20 pts -> exercícios
  ///  15 pts -> consistência  | 10 pts -> tendência de peso
  ///
  /// Todos os parâmetros de entrada já vêm normalizados em "razão atingida"
  /// (0.0 a 1.0+) calculados pelo AnalyticsService a partir do banco local.
  static HealthScoreBreakdown calculateHealthScore({
    required double caloricGoalAdherence, // 0.0-1.0+ (1.0 = bateu a meta)
    required double waterAdherence, // 0.0-1.0+
    required double exerciseAdherence, // 0.0-1.0+ (dias com exercício / dias totais, normalizado a uma meta)
    required double consistency, // 0.0-1.0 (dias com registro / dias do período)
    required double weightTrendScoreRatio, // 0.0-1.0 (1.0 = tendência alinhada ao objetivo)
  }) {
    // Meta calórica: penaliza tanto exceder muito quanto faltar muito.
    // adherence = 1.0 é o ideal; quanto mais distante de 1.0, menor a pontuação.
    int scoreFromAdherence(double adherence, int maxPoints) {
      final distance = (1.0 - adherence).abs();
      final ratio = (1.0 - distance).clamp(0.0, 1.0);
      return (ratio * maxPoints).round();
    }

    final caloric = scoreFromAdherence(caloricGoalAdherence, 30);
    final water = (waterAdherence.clamp(0.0, 1.0) * 25).round();
    final exercise = (exerciseAdherence.clamp(0.0, 1.0) * 20).round();
    final cons = (consistency.clamp(0.0, 1.0) * 15).round();
    final trend = (weightTrendScoreRatio.clamp(0.0, 1.0) * 10).round();

    return HealthScoreBreakdown(
      caloricGoalScore: caloric.clamp(0, 30),
      waterScore: water.clamp(0, 25),
      exerciseScore: exercise.clamp(0, 20),
      consistencyScore: cons.clamp(0, 15),
      weightTrendScore: trend.clamp(0, 10),
    );
  }
}
