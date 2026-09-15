/// vision_exceptions.dart
///
/// Exceções específicas do módulo Food Vision AI, permitindo tratamento de
/// erro granular na UI (cada caso descrito no requisito "Tratamento de
/// Erros" tem sua própria classe).
library;

abstract class FoodVisionException implements Exception {
  final String message;
  FoodVisionException(this.message);
  @override
  String toString() => message;
}

class InvalidImageException extends FoodVisionException {
  InvalidImageException([super.message = 'Imagem inválida ou corrompida.']);
}

class ImageTooLargeException extends FoodVisionException {
  final int sizeBytes;
  final int maxBytes;
  ImageTooLargeException(this.sizeBytes, this.maxBytes)
      : super(
            'Imagem muito grande (${(sizeBytes / 1024 / 1024).toStringAsFixed(1)}MB). '
            'Limite: ${(maxBytes / 1024 / 1024).toStringAsFixed(1)}MB.');
}

class NoFoodDetectedException extends FoodVisionException {
  NoFoodDetectedException()
      : super('Nenhum alimento foi identificado nesta foto. Tente outro ângulo ou iluminação.');
}

class ModelLoadException extends FoodVisionException {
  ModelLoadException(super.message);
}

class ModelInferenceException extends FoodVisionException {
  ModelInferenceException([super.message = 'Falha ao executar o modelo de IA.']);
}

class InferenceTimeoutException extends FoodVisionException {
  InferenceTimeoutException()
      : super('A análise da imagem demorou demais e foi cancelada. Tente novamente.');
}

class NutritionLookupException extends FoodVisionException {
  final String food;
  NutritionLookupException(this.food)
      : super('Não foi possível obter informações nutricionais para "$food".');
}
