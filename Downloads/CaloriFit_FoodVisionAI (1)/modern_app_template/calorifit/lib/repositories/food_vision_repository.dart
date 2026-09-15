import 'package:flutter/foundation.dart';
import '../models/food_prediction.dart';
import '../vision/food_detector.dart';
import '../vision/food_label_map.dart';
import '../services/fooddata_central_service.dart';

abstract class IFoodVisionRepository {
  Future<void> warmUp();
  Future<List<FoodPrediction>> analyzeImage(Uint8List imageBytes);
}

class FoodVisionRepository implements IFoodVisionRepository {
  final FoodDetector _detector;
  final FoodDataCentralService _nutritionService;

  FoodVisionRepository({
    FoodDetector? detector,
    FoodDataCentralService? nutritionService,
  })  : _detector = detector ?? FoodDetector(),
        _nutritionService = nutritionService ?? FoodDataCentralService();

  @override
  Future<void> warmUp() => _detector.warmUp();

  @override
  Future<List<FoodPrediction>> analyzeImage(Uint8List imageBytes) async {
    final detections = await _detector.detect(imageBytes);

    // Deduplicar por classe mantendo a de maior confiança
    final byClass = <String, FoodDetection>{};
    for (final d in detections) {
      final current = byClass[d.classId];
      if (current == null || d.confidence > current.confidence) {
        byClass[d.classId] = d;
      }
    }

    final predictions = <FoodPrediction>[];
    for (final d in byClass.values) {
      final nutrition = await _nutritionService.lookup(
        usdaQueryFor(d.classId),
        classId: d.classId,
      );
      predictions.add(FoodPrediction(
        classId: d.classId,
        displayName: displayNameFor(d.classId),
        confidence: d.confidence,
        bbox: d.bbox,
        nutrition: nutrition,
      ));
    }

    predictions.sort((a, b) => b.confidence.compareTo(a.confidence));
    return predictions;
  }
}
