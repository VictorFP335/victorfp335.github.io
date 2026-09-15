import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../models/refeicao.dart';

class NutritionApiService {
  static const String baseUrl = 'http://127.0.0.1:5000/api/nutrition';

  static Future<bool> syncRefeicoes(String userId, List<Refeicao> refeicoes) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/sync'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'refeicoes': refeicoes.map((r) => r.toMap()).toList(),
        }),
      ).timeout(const Duration(milliseconds: 1500));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Backend Flask offline ou inacessível ($e). Usando modo local.');
      return false;
    }
  }

  static Future<Map<String, dynamic>> getMacros(String userId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/macros?user_id=$userId'))
          .timeout(const Duration(milliseconds: 1500));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('Erro ao buscar macros: $e');
    }
    return {'carbohydrates': 0, 'protein': 0, 'fat': 0};
  }

  static Future<Map<String, dynamic>> getEvolution(String userId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/evolution?user_id=$userId'))
          .timeout(const Duration(milliseconds: 1500));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('Erro ao buscar evolução: $e');
    }
    return {'dates': [], 'carbohydrates': [], 'protein': [], 'fat': []};
  }

  static Future<Map<String, dynamic>> getCategories(String userId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/categories?user_id=$userId'))
          .timeout(const Duration(milliseconds: 1500));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('Erro ao buscar categorias: $e');
    }
    return {};
  }

  static Future<Map<String, dynamic>> getScore(String userId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/score?user_id=$userId'))
          .timeout(const Duration(milliseconds: 1500));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      debugPrint('Erro ao buscar score: $e');
    }
    return {'score': 0, 'classification': 'Sem Dados'};
  }

  static Future<List<String>> getInsights(String userId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/insights?user_id=$userId'))
          .timeout(const Duration(milliseconds: 1500));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<String>.from(data['insights'] ?? []);
      }
    } catch (e) {
      debugPrint('Erro ao buscar insights: $e');
    }
    return ['Não foi possível carregar os insights.'];
  }

  // ── MÉTODOS DE FALLBACK LOCAL (OFFLINE FIRST) ───────────────
  static Map<String, dynamic> computeLocalMacros(List<Refeicao> refeicoes) {
    if (refeicoes.isEmpty) return {'carbohydrates': 0, 'protein': 0, 'fat': 0};
    final totalCarbs = refeicoes.fold(0.0, (s, r) => s + r.carboidratos);
    final totalProt = refeicoes.fold(0.0, (s, r) => s + r.proteinas);
    final totalFat = refeicoes.fold(0.0, (s, r) => s + r.lipidios);
    final total = totalCarbs + totalProt + totalFat;
    if (total == 0) return {'carbohydrates': 0, 'protein': 0, 'fat': 0};
    return {
      'carbohydrates': double.parse(((totalCarbs / total) * 100).toStringAsFixed(1)),
      'protein': double.parse(((totalProt / total) * 100).toStringAsFixed(1)),
      'fat': double.parse(((totalFat / total) * 100).toStringAsFixed(1)),
    };
  }

  static Map<String, dynamic> computeLocalEvolution(List<Refeicao> refeicoes) {
    final today = DateTime.now();
    final dates = List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      return DateFormat('yyyy-MM-dd').format(d);
    });

    final carbs = List<double>.filled(7, 0.0);
    final proteins = List<double>.filled(7, 0.0);
    final fats = List<double>.filled(7, 0.0);

    for (final r in refeicoes) {
      if (r.data.length < 10) continue;
      final dStr = r.data.substring(0, 10);
      final idx = dates.indexOf(dStr);
      if (idx >= 0) {
        carbs[idx] += r.carboidratos;
        proteins[idx] += r.proteinas;
        fats[idx] += r.lipidios;
      }
    }

    return {
      'dates': dates.map((d) => d.length >= 5 ? d.substring(5) : d).toList(),
      'carbohydrates': carbs,
      'protein': proteins,
      'fat': fats,
    };
  }

  static Map<String, dynamic> computeLocalCategories(List<Refeicao> refeicoes) {
    if (refeicoes.isEmpty) return {};
    final Map<String, int> categories = {};
    for (final r in refeicoes) {
      final cat = r.categoria.isNotEmpty ? r.categoria : 'Outros';
      categories[cat] = (categories[cat] ?? 0) + 1;
    }
    final total = refeicoes.length;
    final Map<String, dynamic> result = {};
    categories.forEach((k, v) {
      result[k] = double.parse(((v / total) * 100).toStringAsFixed(1));
    });
    return result;
  }

  static Map<String, dynamic> computeLocalScore(List<Refeicao> refeicoes) {
    if (refeicoes.isEmpty) return {'score': 0, 'classification': 'Sem Dados'};
    int score = 100;
    final dates = refeicoes.map((r) => r.data.length >= 10 ? r.data.substring(0, 10) : '').where((d) => d.isNotEmpty).toSet();
    final dias = dates.isNotEmpty ? dates.length : 1;

    final totalAcucar = refeicoes.fold(0.0, (s, r) => s + r.acucares);
    final totalSodio = refeicoes.fold(0.0, (s, r) => s + r.sodio);
    final totalFibras = refeicoes.fold(0.0, (s, r) => s + r.fibras);

    if (totalAcucar > 50 * dias) score -= 15;
    if (totalSodio > 2000 * dias) score -= 15;
    if (totalFibras < 25 * dias) score -= 10;

    score = score.clamp(0, 100);
    String classification;
    if (score < 40) {
      classification = 'Ruim';
    } else if (score < 60) {
      classification = 'Regular';
    } else if (score < 80) {
      classification = 'Bom';
    } else {
      classification = 'Excelente';
    }

    return {'score': score, 'classification': classification};
  }

  static List<String> computeLocalInsights(List<Refeicao> refeicoes) {
    if (refeicoes.isEmpty) return ['Registre refeições para ver seus insights!'];
    final List<String> insights = [];
    final dates = refeicoes.map((r) => r.data.length >= 10 ? r.data.substring(0, 10) : '').where((d) => d.isNotEmpty).toSet();
    final dias = dates.isNotEmpty ? dates.length : 1;

    final totalProteinas = refeicoes.fold(0.0, (s, r) => s + r.proteinas);
    final totalSodio = refeicoes.fold(0.0, (s, r) => s + r.sodio);
    final totalFibras = refeicoes.fold(0.0, (s, r) => s + r.fibras);

    final avgProt = totalProteinas / dias;
    if (avgProt < 50) {
      insights.add('Seu consumo de proteína está abaixo da recomendação (ideal > 50g/dia).');
    }

    final avgSodium = totalSodio / dias;
    if (avgSodium > 2000) {
      insights.add('Cuidado: Seu consumo de sódio está acima do recomendado.');
    }

    final avgFibras = totalFibras / dias;
    if (avgFibras > 25) {
      insights.add('Ótimo trabalho! Seu consumo de fibras está adequado.');
    } else {
      insights.add('Tente aumentar seu consumo de fibras (frutas, vegetais e grãos integrais).');
    }

    if (insights.isEmpty) {
      insights.add('Sua dieta está equilibrada. Continue assim!');
    }

    return insights;
  }
}
