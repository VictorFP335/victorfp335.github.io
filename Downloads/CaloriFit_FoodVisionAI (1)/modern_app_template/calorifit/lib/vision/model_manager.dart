/// model_manager.dart
///
/// Responsável exclusivamente por carregar e manter em memória o
/// interpretador TFLite (Singleton) — requisito de performance pedido
/// ("carregamento único do modelo"). Nenhuma lógica de detecção mora aqui;
/// apenas o ciclo de vida do modelo (Single Responsibility Principle).
library;

import 'tflite_stub.dart' if (dart.library.io) 'package:tflite_flutter/tflite_flutter.dart';
import '../utils/vision_exceptions.dart';

class ModelManager {
  static final ModelManager instance = ModelManager._internal();
  ModelManager._internal();

  Interpreter? _interpreter;
  bool _loading = false;

  /// Caminho do modelo dentro de assets/. Troque aqui quando treinar um
  /// modelo customizado de comida (basta manter o mesmo formato de saída
  /// do Ultralytics, [1, 4+nc, numBoxes]).
  static const String modelAssetPath = 'assets/models/food_model.tflite';
  static const int inputSize = 640; // lado da imagem quadrada esperada pelo modelo

  bool get isLoaded => _interpreter != null;

  Future<Interpreter> getInterpreter() async {
    if (_interpreter != null) return _interpreter!;
    if (_loading) {
      // Evita carregamentos concorrentes; espera o carregamento em curso.
      while (_loading) {
        await Future.delayed(const Duration(milliseconds: 50));
      }
      if (_interpreter != null) return _interpreter!;
    }

    _loading = true;
    try {
      final options = InterpreterOptions()..threads = 4;
      _interpreter = await Interpreter.fromAsset(modelAssetPath, options: options);
      return _interpreter!;
    } catch (e) {
      throw ModelLoadException(
          'Não foi possível carregar o modelo em $modelAssetPath. '
          'Verifique se o arquivo .tflite foi adicionado em assets/models '
          'e declarado no pubspec.yaml. Detalhe: $e');
    } finally {
      _loading = false;
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
