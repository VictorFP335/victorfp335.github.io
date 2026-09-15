/// food_label_map.dart
///
/// Camada de "tradução" entre os rótulos crus do modelo (hoje: COCO,
/// pré-treinado, 80 classes) e o domínio de alimentos do CaloriFit.
///
/// IMPORTANTE — limitação conhecida:
/// O dataset COCO tem apenas ~10 classes de alimentos genéricos. Ele NÃO
/// reconhece arroz, feijão, frango, peixe, pão, ovo, etc. Este mapa filtra
/// o output do modelo para manter apenas essas classes relevantes.
///
/// Quando um modelo customizado de comida for treinado (ver seção
/// "Melhorias Futuras"), basta substituir [foodRelevantClassNames] e
/// [classNameToDisplay]/[classNameToUsdaQuery] pelas classes do novo
/// modelo — nenhum outro código precisa mudar (Open/Closed Principle).
library;

/// Classes do COCO (na ordem oficial de índice 0-79) que o YOLO pré-treinado
/// pode retornar. Mantido completo para que o decoder saiba o índice -> nome.
const List<String> cocoClassNames = [
  'person', 'bicycle', 'car', 'motorcycle', 'airplane', 'bus', 'train',
  'truck', 'boat', 'traffic light', 'fire hydrant', 'stop sign',
  'parking meter', 'bench', 'bird', 'cat', 'dog', 'horse', 'sheep', 'cow',
  'elephant', 'bear', 'zebra', 'giraffe', 'backpack', 'umbrella', 'handbag',
  'tie', 'suitcase', 'frisbee', 'skis', 'snowboard', 'sports ball', 'kite',
  'baseball bat', 'baseball glove', 'skateboard', 'surfboard',
  'tennis racket', 'bottle', 'wine glass', 'cup', 'fork', 'knife', 'spoon',
  'bowl', 'banana', 'apple', 'sandwich', 'orange', 'broccoli', 'carrot',
  'hot dog', 'pizza', 'donut', 'cake', 'chair', 'couch', 'potted plant',
  'bed', 'dining table', 'toilet', 'tv', 'laptop', 'mouse', 'remote',
  'keyboard', 'cell phone', 'microwave', 'oven', 'toaster', 'sink',
  'refrigerator', 'book', 'clock', 'vase', 'scissors', 'teddy bear',
  'hair drier', 'toothbrush'
];

/// Subconjunto das classes COCO que tratamos como "alimento". Qualquer
/// outra classe detectada (ex: "person", "chair") é descartada pelo
/// FoodDetector antes de chegar na tela.
const Set<String> foodRelevantClassNames = {
  'banana', 'apple', 'sandwich', 'orange', 'broccoli', 'carrot', 'hot dog',
  'pizza', 'donut', 'cake', 'bowl', // bowl ajuda a indicar "prato" genérico
};

/// Nome amigável em PT-BR exibido na UI.
const Map<String, String> classNameToDisplay = {
  'banana': 'Banana',
  'apple': 'Maçã',
  'sandwich': 'Sanduíche',
  'orange': 'Laranja',
  'broccoli': 'Brócolis',
  'carrot': 'Cenoura',
  'hot dog': 'Cachorro-quente',
  'pizza': 'Pizza',
  'donut': 'Donut',
  'cake': 'Bolo',
  'bowl': 'Prato/Tigela (não identificado)',
};

/// Termo de busca a ser usado na consulta ao FoodData Central (em inglês,
/// pois a API da USDA indexa em inglês).
const Map<String, String> classNameToUsdaQuery = {
  'banana': 'banana, raw',
  'apple': 'apple, raw',
  'sandwich': 'sandwich',
  'orange': 'orange, raw',
  'broccoli': 'broccoli, raw',
  'carrot': 'carrot, raw',
  'hot dog': 'hot dog, plain',
  'pizza': 'pizza, cheese',
  'donut': 'donut, plain',
  'cake': 'cake, plain',
  'bowl': '',
};

String displayNameFor(String classId) =>
    classNameToDisplay[classId] ?? classId;

String usdaQueryFor(String classId) => classNameToUsdaQuery[classId] ?? classId;
