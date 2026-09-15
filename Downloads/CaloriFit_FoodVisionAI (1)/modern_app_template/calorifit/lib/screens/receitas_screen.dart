import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/user.dart';
import '../models/receita_saudavel.dart';
import '../models/refeicao.dart';
import '../services/receitas_service.dart';
import '../database/database_helper.dart';
import '../utils/theme.dart';

class ReceitasScreen extends StatefulWidget {
  final User user;
  const ReceitasScreen({super.key, required this.user});

  @override
  State<ReceitasScreen> createState() => _ReceitasScreenState();
}

class _ReceitasScreenState extends State<ReceitasScreen> {
  final List<ReceitaSaudavel> _receitas = ReceitasService.getReceitas();

  void _showRecipeDetails(ReceitaSaudavel receita) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (ctx, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: AppColors.textMuted.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: [
                        Row(
                          children: [
                            Text(receita.icone, style: const TextStyle(fontSize: 40)),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    receita.titulo,
                                    style: TextStyle(
                                      color: AppColors.textMain,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    receita.descricao,
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildInfoBadge(Icons.local_fire_department, '${receita.calorias} kcal', AppColors.danger),
                            _buildInfoBadge(Icons.timer, '${receita.tempoPreparoMinutos} min', AppColors.primary),
                          ],
                        ),
                        const SizedBox(height: 30),
                        Text(
                          '📝 Ingredientes',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...receita.ingredientes.map((ing) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('• ', style: TextStyle(color: AppColors.primary, fontSize: 16)),
                                  Expanded(
                                    child: Text(
                                      ing,
                                      style: TextStyle(color: AppColors.textMain, fontSize: 15),
                                    ),
                                  ),
                                ],
                              ),
                            )),
                        const SizedBox(height: 24),
                        Text(
                          '🍳 Modo de Preparo',
                          style: TextStyle(
                            color: AppColors.warning,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...receita.modoPreparo.asMap().entries.map((entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.warning.withValues(alpha: 0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '${entry.key + 1}',
                                      style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        entry.value,
                                        style: TextStyle(color: AppColors.textMain, fontSize: 15),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _registrarReceita(receita),
                      icon: const Icon(Icons.check, size: 20),
                      label: Text('Fiz essa receita! Registrar (${receita.calorias} kcal)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInfoBadge(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Future<void> _registrarReceita(ReceitaSaudavel receita) async {
    final data = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
    await DatabaseHelper.instance.insertRefeicao(
      Refeicao(
        descricao: receita.titulo,
        calorias: receita.calorias,
        data: data,
        userId: widget.user.id!,
      ),
    );
    
    if (mounted) {
      Navigator.pop(context); // Fechar bottom sheet
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${receita.titulo} registrada com sucesso!'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final diaADia = _receitas.where((r) => !r.paraAprender).toList();
    final paraAprender = _receitas.where((r) => r.paraAprender).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Receitas Saudáveis'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Dia a Dia', icon: Icon(Icons.restaurant_menu)),
              Tab(text: 'Aprenda a Cozinhar', icon: Icon(Icons.school)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildReceitasList(diaADia),
            _buildReceitasList(paraAprender),
          ],
        ),
      ),
    );
  }

  Widget _buildReceitasList(List<ReceitaSaudavel> receitasList) {
    if (receitasList.isEmpty) {
      return const Center(child: Text('Nenhuma receita encontrada.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: receitasList.length,
      itemBuilder: (context, index) {
        final receita = receitasList[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: InkWell(
            onTap: () => _showRecipeDetails(receita),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border(left: BorderSide(color: receita.paraAprender ? AppColors.warning : AppColors.primary, width: 4)),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(receita.icone, style: const TextStyle(fontSize: 40)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          receita.titulo,
                          style: TextStyle(
                            color: AppColors.textMain,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (receita.paraAprender) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              receita.nivelDificuldade,
                              style: TextStyle(color: AppColors.warning, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          receita.descricao,
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.local_fire_department, size: 14, color: AppColors.danger),
                            const SizedBox(width: 4),
                            Text('${receita.calorias} kcal',
                                style: TextStyle(color: AppColors.danger, fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(width: 16),
                            Icon(Icons.timer, size: 14, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text('${receita.tempoPreparoMinutos} min',
                                style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
