import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/food_prediction.dart';

class FoodDataCentralService {
  static const String _apiKey = 'DEMO_KEY';
  static const String _baseUrl = 'https://api.nal.usda.gov/fdc/v1';

  final http.Client _client;
  FoodDataCentralService({http.Client? client}) : _client = client ?? http.Client();

  final Map<String, NutritionInfo> _cache = {};

  static final Map<String, NutritionInfo> _defaultNutrition = {
    'banana': const NutritionInfo(calories: 89, protein: 1.1, carbs: 22.8, fat: 0.3, fiber: 2.6, sugar: 12.2, sodium: 1),
    'apple': const NutritionInfo(calories: 52, protein: 0.3, carbs: 13.8, fat: 0.2, fiber: 2.4, sugar: 10.4, sodium: 1),
    'sandwich': const NutritionInfo(calories: 250, protein: 12.0, carbs: 28.0, fat: 9.0, fiber: 2.5, sugar: 3.5, sodium: 450),
    'orange': const NutritionInfo(calories: 47, protein: 0.9, carbs: 11.8, fat: 0.1, fiber: 2.4, sugar: 9.4, sodium: 0),
    'broccoli': const NutritionInfo(calories: 34, protein: 2.8, carbs: 6.6, fat: 0.4, fiber: 2.6, sugar: 1.7, sodium: 33),
    'carrot': const NutritionInfo(calories: 41, protein: 0.9, carbs: 9.6, fat: 0.2, fiber: 2.8, sugar: 4.7, sodium: 69),
    'hot dog': const NutritionInfo(calories: 290, protein: 10.0, carbs: 24.0, fat: 16.0, fiber: 1.0, sugar: 4.0, sodium: 560),
    'pizza': const NutritionInfo(calories: 266, protein: 11.0, carbs: 33.0, fat: 10.0, fiber: 2.3, sugar: 3.6, sodium: 598),
    'donut': const NutritionInfo(calories: 452, protein: 4.9, carbs: 51.0, fat: 25.0, fiber: 1.5, sugar: 27.0, sodium: 326),
    'cake': const NutritionInfo(calories: 371, protein: 3.5, carbs: 53.0, fat: 15.0, fiber: 1.0, sugar: 35.0, sodium: 300),
    'bowl': const NutritionInfo(calories: 350, protein: 22.0, carbs: 42.0, fat: 8.0, fiber: 5.0, sugar: 2.0, sodium: 380),
  };

  NutritionInfo getFallback(String classId) {
    for (final entry in _defaultNutrition.entries) {
      if (classId.toLowerCase().contains(entry.key)) {
        return entry.value;
      }
    }
    return const NutritionInfo(calories: 200, protein: 8, carbs: 25, fat: 5, fiber: 2, sugar: 5, sodium: 200);
  }

  Future<NutritionInfo> lookup(String usdaQuery, {String? classId}) async {
    if (usdaQuery.isEmpty) {
      if (classId != null && classId.isNotEmpty) {
        return getFallback(classId);
      }
      return NutritionInfo.zero();
    }
    if (_cache.containsKey(usdaQuery)) return _cache[usdaQuery]!;

    try {
      final uri = Uri.parse('$_baseUrl/foods/search').replace(queryParameters: {
        'api_key': _apiKey,
        'query': usdaQuery,
        'pageSize': '1',
        'dataType': 'Survey (FNDDS),Foundation',
      });

      final response = await _client.get(uri).timeout(const Duration(seconds: 3));
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final foods = body['foods'] as List<dynamic>?;
        if (foods != null && foods.isNotEmpty) {
          final nutrients = (foods.first['foodNutrients'] as List<dynamic>?) ?? [];
          double getNutrient(List<String> names) {
            for (final n in nutrients) {
              final name = (n['nutrientName'] ?? '').toString().toLowerCase();
              if (names.any((target) => name.contains(target))) {
                return (n['value'] as num?)?.toDouble() ?? 0.0;
              }
            }
            return 0.0;
          }

          final info = NutritionInfo(
            calories: getNutrient(['energy']),
            protein: getNutrient(['protein']),
            carbs: getNutrient(['carbohydrate']),
            fat: getNutrient(['total lipid', 'fat']),
            fiber: getNutrient(['fiber']),
            sugar: getNutrient(['sugars']),
            sodium: getNutrient(['sodium']),
          );

          if (info.calories > 0) {
            _cache[usdaQuery] = info;
            return info;
          }
        }
      }
    } catch (_) {}

    // Fallback offline com tabela nutricional rica
    final fallback = getFallback(classId ?? usdaQuery);
    _cache[usdaQuery] = fallback;
    return fallback;
  }
}
