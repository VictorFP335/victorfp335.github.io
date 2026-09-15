import 'package:flutter/foundation.dart';
import '../models/food_prediction.dart';
import '../repositories/food_vision_repository.dart';
import '../utils/vision_exceptions.dart';

enum FoodVisionStatus { idle, warmingUp, analyzing, success, error }

class FoodVisionProvider extends ChangeNotifier {
  final IFoodVisionRepository _repository;
  FoodVisionProvider({IFoodVisionRepository? repository})
      : _repository = repository ?? FoodVisionRepository();

  FoodVisionStatus status = FoodVisionStatus.idle;
  Uint8List? imageBytes;
  List<FoodPrediction> predictions = [];
  String? errorMessage;

  double get totalCalories =>
      predictions.where((p) => p.confirmed).fold(0.0, (s, p) => s + p.nutrition.calories);

  Future<void> warmUpModel() async {
    status = FoodVisionStatus.warmingUp;
    notifyListeners();
    try {
      await _repository.warmUp();
    } catch (_) {
    } finally {
      status = FoodVisionStatus.idle;
      notifyListeners();
    }
  }

  Future<void> analyze(Uint8List bytes) async {
    imageBytes = bytes;
    status = FoodVisionStatus.analyzing;
    errorMessage = null;
    predictions = [];
    notifyListeners();

    try {
      final result = await _repository.analyzeImage(bytes);
      predictions = result;
      status = FoodVisionStatus.success;
    } on FoodVisionException catch (e) {
      errorMessage = e.message;
      status = FoodVisionStatus.error;
    } catch (e) {
      errorMessage = 'Erro ao analisar a imagem: $e';
      status = FoodVisionStatus.error;
    }
    notifyListeners();
  }

  void toggleItem(int index, bool value) {
    predictions[index].confirmed = value;
    notifyListeners();
  }

  void reset() {
    imageBytes = null;
    predictions = [];
    errorMessage = null;
    status = FoodVisionStatus.idle;
    notifyListeners();
  }
}
