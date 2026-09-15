import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/refeicao.dart';
import '../models/user.dart';
import '../services/recommendation_service.dart';
import '../utils/theme.dart';

class RefeicoesScreen extends StatefulWidget {
  final User user;
  const RefeicoesScreen({super.key, required this.user});

  @override
  State<RefeicoesScreen> createState() => _RefeicoesScreenState();
}

class _RefeicoesScreenState extends State<RefeicoesScreen> {
  List<Refeicao> _refeicoes = [];
  List<RecommendedMeal> _recommendations = [];
  final _descCtrl = TextEditingController();
  final _calCtrl = TextEditingController();

  // Calculadora de alimentos
  String _alimentoSel = 'arroz_branco';
  String _unidadeSel = 'gramas';
  final _qtdCtrl = TextEditingController();

  static const _tabelaNutricional = {
    'arroz_branco': {'nome': 'Arroz Branco', 'gramas': 1.3, 'colher_sopa': 26.0, 'unidade': null},
    'feijao_carioca': {'nome': 'Feijão Carioca', 'gramas': 0.76, 'colher_sopa': 15.0, 'unidade': null},
    'frango_grelhado': {'nome': 'Frango Grelhado', 'gramas': 1.6, 'colher_sopa': 32.0, 'unidade': null},
    'carne_moida': {'nome': 'Carne Moída (Patinho)', 'gramas': 1.33, 'colher_sopa': 27.0, 'unidade': null},
    'ovo_cozido': {'nome': 'Ovo Cozido', 'gramas': 1.55, 'colher_sopa': null, 'unidade': 71.0},
    'aveia': {'nome': 'Aveia em Flocos', 'gramas': 3.8, 'colher_sopa': 57.0, 'unidade': null},
    'banana': {'nome': 'Banana Prata', 'gramas': 0.89, 'colher_sopa': null, 'unidade': 65.0},
    'pao_frances': {'nome': 'Pão Francês', 'gramas': 3.0, 'colher_sopa': null, 'unidade': 150.0},
  };

  @override
  void initState() {
    super.initState();
    _loadRefeicoes();
  }

  Future<void> _loadRefeicoes() async {
    final list = await DatabaseHelper.instance.getRefeicoesByUser(widget.user.id!);
    final recs = await RecommendationService.getTopRecommendations(widget.user.id!);
    setState(() {
      _refeicoes = list;
      _recommendations = recs;
    });
  }

  void _calcularCalorias() {
    final qtd = double.tryParse(_qtdCtrl.text.replaceAll(',', '.'));
    if (qtd == null || qtd <= 0) return;
    final alimento = _tabelaNutricional[_alimentoSel]!;
    double cal = 0;
    String sufixo = '';
    if (_unidadeSel == 'gramas') {
      cal = (alimento['gramas'] as double) * qtd;
      sufixo = '${qtd.toStringAsFixed(0)}g';
    } else if (_unidadeSel == 'colher_sopa') {
      final v = alimento['colher_sopa'];
      if (v == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Medida não disponível para este alimento')));
        return;
      }
      cal = (v as double) * qtd;
      sufixo = '${qtd.toStringAsFixed(0)} col.';
    } else {
      final v = alimento['unidade'];
      if (v == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Medida não disponível para este alimento')));
        return;
      }
      cal = (v as double) * qtd;
      sufixo = '${qtd.toStringAsFixed(0)} un.';
    }
    setState(() {
      _descCtrl.text = '${alimento['nome']} ($sufixo)';
      _calCtrl.text = cal.round().toString();
    });
  }

  Future<void> _addRefeicao() async {
    final desc = _descCtrl.text.trim();
    final cal = int.tryParse(_calCtrl.text);
    if (desc.isEmpty || cal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preencha a descrição e as calorias')));
      return;
    }
    final data = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
    await DatabaseHelper.instance.insertRefeicao(
        Refeicao(descricao: desc, calorias: cal, data: data, userId: widget.user.id!));
    _descCtrl.clear();
    _calCtrl.clear();
    _qtdCtrl.clear();
    _loadRefeicoes();
  }

  Future<void> _delete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        title: Text('Confirmar', style: TextStyle(color: AppColors.textMain)),
        content: Text('Excluir esta refeição?',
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
      await DatabaseHelper.instance.deleteRefeicao(id);
      _loadRefeicoes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Refeições')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Calculadora
          Card(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border(top: BorderSide(color: AppColors.secondary, width: 4)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('🧮 Calculadora de Alimentos',
                    style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text('Selecione o alimento e a quantidade',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _alimentoSel,
                  dropdownColor: AppColors.bgInput,
                  style: TextStyle(color: AppColors.textMain),
                  decoration: const InputDecoration(labelText: 'Alimento'),
                  items: _tabelaNutricional.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value['nome'] as String)))
                      .toList(),
                  onChanged: (v) => setState(() => _alimentoSel = v!),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _unidadeSel,
                      dropdownColor: AppColors.bgInput,
                      style: TextStyle(color: AppColors.textMain),
                      decoration: const InputDecoration(labelText: 'Unidade'),
                      items: const [
                        DropdownMenuItem(value: 'gramas', child: Text('Gramas (g)')),
                        DropdownMenuItem(value: 'colher_sopa', child: Text('Colher de Sopa')),
                        DropdownMenuItem(value: 'unidade', child: Text('Unidade')),
                      ],
                      onChanged: (v) => setState(() => _unidadeSel = v!),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _qtdCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: TextStyle(color: AppColors.textMain),
                      decoration: const InputDecoration(labelText: 'Quantidade'),
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _calcularCalorias,
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
                    child: const Text('Calcular ↓'),
                  ),
                ),
              ]),
            ),
          ),

          // Recomendações
          if (_recommendations.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🌟 Recomendados para Você',
                      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _recommendations.map((rec) => _recommendationChip(rec)).toList(),
                    ),
                  ),
                ],
              ),
            ),

          // Adicionar refeição
          Card(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border(top: BorderSide(color: AppColors.success, width: 4)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('➕ Adicionar Refeição',
                    style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                TextField(
                  controller: _descCtrl,
                  style: TextStyle(color: AppColors.textMain),
                  decoration: const InputDecoration(hintText: 'Descrição (ex: Almoço)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _calCtrl,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: AppColors.textMain),
                  decoration: const InputDecoration(hintText: 'Calorias totais (kcal)'),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _addRefeicao,
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                    child: const Text('Salvar Refeição'),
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
                if (_refeicoes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: Text('Nenhuma refeição registrada.',
                        style: TextStyle(color: AppColors.textMuted))),
                  )
                else
                  ..._refeicoes.map((r) => _refeicaoTile(r)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _refeicaoTile(Refeicao r) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.bgInput))),
      child: Row(children: [
        Icon(Icons.restaurant, color: AppColors.textMuted, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.descricao,
                style: TextStyle(color: AppColors.textMain, fontWeight: FontWeight.w500)),
            Text(r.data, style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
          ]),
        ),
        Text('${r.calorias} kcal',
            style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold)),
        IconButton(
          icon: Icon(Icons.delete_outline, color: AppColors.danger, size: 18),
          onPressed: () => _delete(r.id!),
        ),
      ]),
    );
  }

  Widget _recommendationChip(RecommendedMeal rec) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ActionChip(
        backgroundColor: AppColors.bgInput,
        side: BorderSide.none,
        label: Text('${rec.descricao} (${rec.caloriasMedias} kcal)', style: TextStyle(color: AppColors.textMain, fontSize: 13)),
        onPressed: () {
          setState(() {
            _descCtrl.text = rec.descricao;
            _calCtrl.text = rec.caloriasMedias.toString();
          });
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pronto para adicionar!'), duration: Duration(seconds: 1)),
          );
        },
      ),
    );
  }
}
