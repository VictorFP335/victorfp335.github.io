import 'package:flutter/material.dart';
import '../models/parceiro_treino.dart';
import '../models/user.dart';
import '../utils/theme.dart';

class ParceirosTreinoScreen extends StatefulWidget {
  final User user;
  const ParceirosTreinoScreen({super.key, required this.user});

  @override
  State<ParceirosTreinoScreen> createState() => _ParceirosTreinoScreenState();
}

class _ParceirosTreinoScreenState extends State<ParceirosTreinoScreen> {
  bool _isLoading = true;
  List<ParceiroTreino> _parceiros = [];

  @override
  void initState() {
    super.initState();
    _buscarParceiros();
  }

  Future<void> _buscarParceiros() async {
    try {
      final parceiros = await ParceiroTreinoService.buscarParceirosProximos();
      if (mounted) {
        setState(() {
          _parceiros = parceiros;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro ao buscar parceiros próximos.')),
        );
      }
    }
  }

  void _conectarComParceiro(ParceiroTreino parceiro) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Solicitação de amizade enviada para ${parceiro.nome}!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parceiros Próximos'),
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Buscando pessoas ao redor...',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ],
              ),
            )
          : _parceiros.isEmpty
              ? Center(
                  child: Text(
                    'Nenhum parceiro encontrado na sua região.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _parceiros.length,
                  itemBuilder: (context, index) {
                    final p = _parceiros[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundImage: NetworkImage(p.fotoUrl),
                              backgroundColor: AppColors.bgInput,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.nome,
                                    style: TextStyle(
                                      color: AppColors.textMain,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(Icons.location_on, size: 14, color: AppColors.danger),
                                      const SizedBox(width: 4),
                                      Text(
                                        'A ${p.distanciaKm} km de você',
                                        style: TextStyle(color: AppColors.danger, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 4,
                                    children: p.esportesFavoritos.map((esporte) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(alpha: 0.2),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          esporte,
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.person_add, color: AppColors.success),
                              onPressed: () => _conectarComParceiro(p),
                              tooltip: 'Conectar',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
