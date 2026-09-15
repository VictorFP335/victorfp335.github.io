import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../models/refeicao.dart';
import '../models/user.dart';
import '../providers/food_vision_provider.dart';
import '../utils/theme.dart';
import '../widgets/info_tooltip_widget.dart';
import '../widgets/camera/camera_dialog.dart';

/// Tela "Food Vision": fluxo completo de captura -> detecção -> nutrição
/// -> confirmação, criando automaticamente os registros de refeição.
class FoodVisionScreen extends StatefulWidget {
  final User user;
  const FoodVisionScreen({super.key, required this.user});

  @override
  State<FoodVisionScreen> createState() => _FoodVisionScreenState();
}

class _FoodVisionScreenState extends State<FoodVisionScreen> {
  final ImagePicker _picker = ImagePicker();
  late FoodVisionProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = FoodVisionProvider();
    _provider.warmUpModel();
  }

  @override
  void dispose() {
    _provider.dispose();
    super.dispose();
  }

  Future<void> _openCamera() async {
    try {
      if (kIsWeb) {
        // Abre o diálogo da webcam com preview ao vivo e permissão do navegador
        final bytes = await showWebCameraDialog(context);
        if (bytes != null) {
          await _provider.analyze(bytes);
          return;
        }
      } else {
        final picked = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
        if (picked != null) {
          final bytes = await picked.readAsBytes();
          await _provider.analyze(bytes);
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível acessar a câmera: $e')),
      );
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      await _provider.analyze(bytes);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível carregar a imagem: $e')),
      );
    }
  }

  Future<void> _confirmarRefeicao() async {
    final confirmados = _provider.predictions.where((p) => p.confirmed).toList();
    if (confirmados.isEmpty) return;

    final db = DatabaseHelper.instance;
    final agora = DateTime.now().toIso8601String();

    for (final p in confirmados) {
      await db.insertRefeicao(Refeicao(
        descricao: '${p.displayName} (Food Vision AI, ${(p.confidence * 100).toStringAsFixed(0)}%)',
        calorias: p.nutrition.calories.round(),
        data: agora,
        userId: widget.user.id!,
        proteinas: p.nutrition.protein,
        carboidratos: p.nutrition.carbs,
        lipidios: p.nutrition.fat,
        fibras: p.nutrition.fiber,
        acucares: p.nutrition.sugar,
        sodio: p.nutrition.sodium,
      ));
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${confirmados.length} item(ns) adicionados à refeição!'),
        backgroundColor: AppColors.success,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _provider,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Food Vision AI'),
          actions: const [
            InfoTooltipWidget(
              title: 'Food Vision AI',
              description:
                  'Usa Visão Computacional para identificar alimentos em fotos tiradas pela câmera do navegador ou celular. A IA reconhece os alimentos e cruza com a tabela nutricional para calcular calorias e macronutrientes automaticamente.',
            ),
            SizedBox(width: 16),
          ],
        ),
        body: Consumer<FoodVisionProvider>(
          builder: (context, provider, _) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _captureButtons(provider),
                const SizedBox(height: 16),
                if (provider.imageBytes != null) _imagePreview(provider),
                const SizedBox(height: 16),
                if (provider.status == FoodVisionStatus.analyzing) _loadingState(),
                if (provider.status == FoodVisionStatus.error) _errorState(provider),
                if (provider.status == FoodVisionStatus.success) _resultsState(provider),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _captureButtons(FoodVisionProvider provider) {
    final busy = provider.status == FoodVisionStatus.analyzing ||
        provider.status == FoodVisionStatus.warmingUp;
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: busy ? null : _openCamera,
            icon: const Icon(Icons.camera_alt),
            label: const Text(kIsWeb ? 'Abrir Câmera Web' : 'Tirar Foto'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: busy ? null : _pickImageFromGallery,
            icon: const Icon(Icons.photo_library),
            label: const Text('Galeria / Arquivo'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _imagePreview(FoodVisionProvider provider) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.memory(
        provider.imageBytes!,
        height: 220,
        width: double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }

  Widget _loadingState() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 14),
            Text('IA analisando a foto...', style: TextStyle(color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }

  Widget _errorState(FoodVisionProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.error_outline, color: AppColors.danger, size: 32),
            const SizedBox(height: 10),
            Text(
              provider.errorMessage ?? 'Erro desconhecido.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMain),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () => provider.reset(),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultsState(FoodVisionProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'IA detectou:',
          style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 10),
        ...List.generate(provider.predictions.length, (i) {
          final p = provider.predictions[i];
          return Card(
            child: CheckboxListTile(
              value: p.confirmed,
              onChanged: (v) => provider.toggleItem(i, v ?? true),
              title: Text(
                '${p.displayName}  (${(p.confidence * 100).toStringAsFixed(0)}%)',
                style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${p.nutrition.calories.toStringAsFixed(0)} kcal · '
                'P: ${p.nutrition.protein.toStringAsFixed(1)}g · '
                'C: ${p.nutrition.carbs.toStringAsFixed(1)}g · '
                'G: ${p.nutrition.fat.toStringAsFixed(1)}g',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              activeColor: AppColors.success,
            ),
          );
        }),
        const SizedBox(height: 8),
        Card(
          color: AppColors.primary.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  'Total estimado:',
                  style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  '${provider.totalCalories.toStringAsFixed(0)} kcal',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: provider.totalCalories > 0 || provider.predictions.any((p) => p.confirmed)
                ? _confirmarRefeicao
                : null,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Confirmar Refeição'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}
