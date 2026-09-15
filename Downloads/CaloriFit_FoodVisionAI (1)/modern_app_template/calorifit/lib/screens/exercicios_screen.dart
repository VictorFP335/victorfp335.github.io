import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/exercicio.dart';
import '../models/user.dart';
import '../services/recommendation_service.dart';
import '../utils/theme.dart';
import 'parceiros_treino_screen.dart';

class ExerciciosScreen extends StatefulWidget {
  final User user;
  const ExerciciosScreen({super.key, required this.user});

  @override
  State<ExerciciosScreen> createState() => _ExerciciosScreenState();
}

class _ExerciciosScreenState extends State<ExerciciosScreen> {
  List<Exercicio> _exercicios = [];
  final _nomeCtrl = TextEditingController();
  final _calCtrl = TextEditingController();
  final _tempoCtrl = TextEditingController();
  String _exercicioSel = 'caminhada';

  static const _tabelaMET = {
    'caminhada': {'nome': 'Caminhada', 'met': 4.0},
    'corrida': {'nome': 'Corrida', 'met': 9.8},
    'academia': {'nome': 'Musculação', 'met': 4.5},
    'bicicleta': {'nome': 'Bicicleta', 'met': 7.5},
    'natacao': {'nome': 'Natação', 'met': 7.0},
    'corda': {'nome': 'Pular Corda', 'met': 11.0},
    'futebol': {'nome': 'Futebol', 'met': 7.0},
    'danca': {'nome': 'Dança / Aeróbica', 'met': 5.0},
  };

  @override
  void initState() {
    super.initState();
    _loadExercicios();
  }

  Future<void> _loadExercicios() async {
    final list = await DatabaseHelper.instance.getExerciciosByUser(widget.user.id!);
    setState(() => _exercicios = list);
  }

  void _calcularExercicio() {
    final minutos = double.tryParse(_tempoCtrl.text.replaceAll(',', '.'));
    if (minutos == null || minutos <= 0) return;
    final ex = _tabelaMET[_exercicioSel]!;
    final cal = (ex['met'] as double) * widget.user.peso * (minutos / 60);
    setState(() {
      _nomeCtrl.text = '${ex['nome']} (${minutos.toStringAsFixed(0)} min)';
      _calCtrl.text = cal.round().toString();
    });
  }

  Future<void> _addExercicio() async {
    final nome = _nomeCtrl.text.trim();
    final cal = int.tryParse(_calCtrl.text);
    if (nome.isEmpty || cal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preencha o nome e as calorias')));
      return;
    }
    final data = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
    await DatabaseHelper.instance.insertExercicio(
        Exercicio(nome: nome, calorias: cal, data: data, userId: widget.user.id!));
    _nomeCtrl.clear();
    _calCtrl.clear();
    _tempoCtrl.clear();
    _loadExercicios();
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        title: Text('Confirmar', style: TextStyle(color: AppColors.textMain)),
        content: Text('Excluir este exercício?',
            style: TextStyle(color: AppColors.textMuted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: Text('Cancelar', style: TextStyle(color: AppColors.textMuted))),
          TextButton(onPressed: () => Navigator.pop(context, true),
              child: Text('Excluir', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseHelper.instance.deleteExercicio(id);
      _loadExercicios();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Exercícios')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Calculadora
          Card(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border(top: BorderSide(color: AppColors.primary, width: 4)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('🏃 Calculadora de Exercícios',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                Text('Baseado no seu peso (${widget.user.peso} kg)',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _exercicioSel,
                  dropdownColor: AppColors.bgInput,
                  style: TextStyle(color: AppColors.textMain),
                  decoration: const InputDecoration(labelText: 'Exercício'),
                  items: _tabelaMET.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value['nome'] as String)))
                      .toList(),
                  onChanged: (v) => setState(() => _exercicioSel = v!),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _tempoCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(color: AppColors.textMain),
                  decoration: const InputDecoration(labelText: 'Tempo (minutos)'),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _calcularExercicio,
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                    child: const Text('Calcular ↓'),
                  ),
                ),
              ]),
            ),
          ),

          // Recomendações
          _buildRecommendationsCard(),

          // Adicionar exercício
          Card(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border(top: BorderSide(color: AppColors.success, width: 4)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('➕ Adicionar Exercício',
                    style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                TextField(
                  controller: _nomeCtrl,
                  style: TextStyle(color: AppColors.textMain),
                  decoration: const InputDecoration(hintText: 'Ex: Corrida 30 min'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _calCtrl,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: AppColors.textMain),
                  decoration: const InputDecoration(hintText: 'Calorias gastas (kcal)'),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _addExercicio,
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                    child: const Text('Salvar Exercício'),
                  ),
                ),
              ]),
            ),
          ),

          // Parceiros de Treino
          Card(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border(top: BorderSide(color: AppColors.secondary, width: 4)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(
                  children: [
                    Icon(Icons.people, color: AppColors.secondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Parceiros de Treino',
                          style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Encontre pessoas próximas a você para treinar junto.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ParceirosTreinoScreen(user: widget.user)),
                      );
                    },
                    icon: const Icon(Icons.location_on, size: 18),
                    label: const Text('Encontrar Parceiros Próximos'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
                  ),
                ),
              ]),
            ),
          ),

          // Histórico
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('📜 Histórico',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                if (_exercicios.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: Text('Nenhum exercício registrado.',
                        style: TextStyle(color: AppColors.textMuted))),
                  )
                else
                  ..._exercicios.map((e) => _exercicioTile(e)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _exercicioTile(Exercicio e) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.bgInput))),
      child: Row(children: [
        Icon(Icons.fitness_center, color: AppColors.textMuted, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.nome,
                style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.w500)),
            Text(e.data, style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
          ]),
        ),
        Text('${e.calorias} kcal',
            style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
        IconButton(
          icon: Icon(Icons.delete_outline, color: AppColors.danger, size: 18),
          onPressed: () => _delete(e.id!),
        ),
      ]),
    );
  }

  Widget _buildRecommendationsCard() {
    final recommendations = RecommendationService.getExerciseRecommendations(widget.user.idade);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: const Border(top: BorderSide(color: Colors.blueAccent, width: 4)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_outline, color: Colors.blueAccent),
              SizedBox(width: 8),
              Expanded(
                child: Text('Recomendações para Você',
                    style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(widget.user.idade >= 60 
            ? 'Opções mais leves e seguras (Sênior)' 
            : 'Sugestões baseadas no seu perfil',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 12),
          ...recommendations.map((rec) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check_circle_outline, color: AppColors.success, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${rec.nome} - ${rec.nivel}', 
                          style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 2),
                      Text(rec.descricao, 
                          style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          )),
        ]),
      ),
    );
  }
}
