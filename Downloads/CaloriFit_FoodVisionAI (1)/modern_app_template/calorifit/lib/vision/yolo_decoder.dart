/// yolo_decoder.dart
///
/// Decodifica o tensor de saída de um modelo YOLOv8/YOLO11 exportado para
/// TFLite (formato padrão do Ultralytics: saída [1, 4+nc, 8400], onde
/// nc = número de classes) e aplica Non-Max Suppression (NMS).
///
/// Mantido isolado do FoodDetector para que a lógica de pós-processamento
/// possa ser testada (unit test) sem precisar carregar um modelo real.
library;

import 'dart:math';
import '../models/food_prediction.dart';

class YoloDecoder {
  /// [output] é o tensor já lido do interpreter, no formato
  /// `List<List<double>>` com shape `[4+nc][numBoxes]` (transposto, como o
  /// Ultralytics exporta por padrão) OU `[numBoxes][4+nc]` — ambos suportados
  /// via o parâmetro [transposed].
  ///
  /// [inputSize] é o lado da imagem quadrada usada na inferência (ex: 640),
  /// necessário para converter coordenadas normalizadas em pixels.
  static List<FoodDetection> decode({
    required List<List<double>> output,
    required List<String> classNames,
    required int inputSize,
    double confidenceThreshold = 0.45,
    double iouThreshold = 0.45,
    bool transposed = true,
  }) {
    final numClasses = classNames.length;
    final raw = <FoodDetection>[];

    // Normaliza para o formato [numBoxes][4+nc]
    final boxes = transposed ? _transpose(output) : output;

    for (final row in boxes) {
      if (row.length < 4 + numClasses) continue;

      final cx = row[0];
      final cy = row[1];
      final w = row[2];
      final h = row[3];

      // Encontra a classe com maior score entre os nc valores seguintes.
      double bestScore = 0;
      int bestClass = -1;
      for (var c = 0; c < numClasses; c++) {
        final score = row[4 + c];
        if (score > bestScore) {
          bestScore = score;
          bestClass = c;
        }
      }

      if (bestClass == -1 || bestScore < confidenceThreshold) continue;

      // Coordenadas normalizadas (0-1) ou já em pixels do inputSize,
      // dependendo da versão do export; aqui assumimos normalizado ao
      // inputSize (padrão do export float32 do Ultralytics).
      final x1 = (cx - w / 2);
      final y1 = (cy - h / 2);
      final x2 = (cx + w / 2);
      final y2 = (cy + h / 2);

      raw.add(FoodDetection(
        classId: classNames[bestClass],
        confidence: bestScore,
        bbox: BoundingBox(x1, y1, x2, y2),
      ));
    }

    return _nonMaxSuppression(raw, iouThreshold);
  }

  static List<List<double>> _transpose(List<List<double>> matrix) {
    if (matrix.isEmpty) return [];
    final rows = matrix.length;
    final cols = matrix[0].length;
    final result = List.generate(cols, (_) => List<double>.filled(rows, 0));
    for (var i = 0; i < rows; i++) {
      for (var j = 0; j < cols; j++) {
        result[j][i] = matrix[i][j];
      }
    }
    return result;
  }

  static double _iou(BoundingBox a, BoundingBox b) {
    final interX1 = max(a.x1, b.x1);
    final interY1 = max(a.y1, b.y1);
    final interX2 = min(a.x2, b.x2);
    final interY2 = min(a.y2, b.y2);

    final interW = max(0.0, interX2 - interX1);
    final interH = max(0.0, interY2 - interY1);
    final interArea = interW * interH;

    final unionArea = a.area + b.area - interArea;
    if (unionArea <= 0) return 0;
    return interArea / unionArea;
  }

  /// NMS simples por classe: ordena por confiança e descarta caixas
  /// sobrepostas da mesma classe acima do limiar de IoU.
  static List<FoodDetection> _nonMaxSuppression(
      List<FoodDetection> detections, double iouThreshold) {
    final byClass = <String, List<FoodDetection>>{};
    for (final d in detections) {
      byClass.putIfAbsent(d.classId, () => []).add(d);
    }

    final result = <FoodDetection>[];
    for (final group in byClass.values) {
      group.sort((a, b) => b.confidence.compareTo(a.confidence));
      final kept = <FoodDetection>[];
      for (final candidate in group) {
        final overlaps = kept.any((k) => _iou(k.bbox, candidate.bbox) > iouThreshold);
        if (!overlaps) kept.add(candidate);
      }
      result.addAll(kept);
    }
    return result;
  }
}
