# Modelo TFLite — Food Vision AI

Este diretório deve conter o arquivo `food_model.tflite` referenciado em
`lib/vision/model_manager.dart` (`modelAssetPath`).

## Opção 1 — Modelo genérico (COCO), ponto de partida atual

```bash
pip install ultralytics --break-system-packages

python3 -c "
from ultralytics import YOLO
model = YOLO('yolov8n.pt')          # baixa automaticamente o checkpoint COCO
model.export(format='tflite', imgsz=640)
"
```

Isso gera `yolov8n_float32.tflite`. Renomeie para `food_model.tflite` e
coloque aqui em `assets/models/`.

⚠️ **Limitação importante**: o COCO só tem ~10 classes de alimento
(banana, apple, sandwich, orange, broccoli, carrot, hot dog, pizza, donut,
cake). Ele NÃO reconhece arroz, feijão, frango, peixe, pão, ovo, etc. Use
esse modelo apenas para validar o pipeline (câmera → inferência → lista →
confirmação), não para precisão real de comida brasileira.

## Opção 2 — Modelo customizado de comida (recomendado para produção)

1. Monte um dataset rotulado (bounding boxes) com os pratos do seu domínio
   — pode começar com datasets públicos como **Food-101**, **UECFOOD-256**
   ou um subconjunto do **Open Images** filtrado por classes de comida, e
   complementar com fotos próprias rotuladas (ex: via Roboflow/Label Studio).
2. Treine com Ultralytics:
   ```bash
   yolo train model=yolov8n.pt data=food_dataset.yaml epochs=100 imgsz=640
   ```
3. Exporte para TFLite:
   ```bash
   yolo export model=runs/detect/train/weights/best.pt format=tflite imgsz=640
   ```
4. Substitua `food_model.tflite` aqui e atualize `cocoClassNames` /
   `foodRelevantClassNames` / `classNameToDisplay` / `classNameToUsdaQuery`
   em `lib/vision/food_label_map.dart` para as classes do novo modelo.

Nenhum outro arquivo do app precisa ser alterado — o `FoodDetector` lê o
número de classes diretamente do shape do tensor de saída do modelo.
