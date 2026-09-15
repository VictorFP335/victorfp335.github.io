/// FoodPrediction
///
/// Representa um alimento detectado pelo modelo de visão computacional,
/// já com a bounding box em coordenadas de pixel da imagem original e,
/// opcionalmente, os dados nutricionais resolvidos via FoodData Central.
class BoundingBox {
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  const BoundingBox(this.x1, this.y1, this.x2, this.y2);

  List<int> toList() => [x1.round(), y1.round(), x2.round(), y2.round()];

  double get width => x2 - x1;
  double get height => y2 - y1;
  double get area => width * height;
}

class NutritionInfo {
  final double calories; // kcal
  final double protein; // g
  final double carbs; // g
  final double fat; // g
  final double fiber; // g
  final double sugar; // g
  final double sodium; // mg

  const NutritionInfo({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.fiber = 0.0,
    this.sugar = 0.0,
    this.sodium = 0.0,
  });

  factory NutritionInfo.zero() =>
      const NutritionInfo(calories: 0, protein: 0, carbs: 0, fat: 0, fiber: 0, sugar: 0, sodium: 0);

  Map<String, dynamic> toJson() => {
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'fiber': fiber,
        'sugar': sugar,
        'sodium': sodium,
      };
}

/// Resultado bruto do detector (antes da consulta nutricional).
class FoodDetection {
  final String classId; // rótulo cru do modelo, ex: "banana"
  final double confidence; // 0.0 - 1.0
  final BoundingBox bbox;

  FoodDetection({
    required this.classId,
    required this.confidence,
    required this.bbox,
  });
}

/// Item final exibido na tela: detecção + nome amigável + nutrição.
class FoodPrediction {
  final String classId;
  final String displayName; // nome traduzido/amigável, ex: "Banana"
  final double confidence;
  final BoundingBox bbox;
  final NutritionInfo nutrition;
  bool confirmed; // controla se o usuário manteve o item na lista (UI)

  FoodPrediction({
    required this.classId,
    required this.displayName,
    required this.confidence,
    required this.bbox,
    required this.nutrition,
    this.confirmed = true,
  });

  Map<String, dynamic> toJson() => {
        'name': classId,
        'confidence': double.parse(confidence.toStringAsFixed(2)),
        'bbox': bbox.toList(),
        'nutrition': nutrition.toJson(),
      };
}
