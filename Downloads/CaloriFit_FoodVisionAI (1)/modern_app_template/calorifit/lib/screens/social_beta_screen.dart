import 'package:flutter/material.dart';
import '../utils/theme.dart';
import '../widgets/beta_badge_widget.dart';
import '../utils/mock_data.dart';

class SocialBetaScreen extends StatefulWidget {
  const SocialBetaScreen({super.key});

  @override
  State<SocialBetaScreen> createState() => _SocialBetaScreenState();
}

class _SocialBetaScreenState extends State<SocialBetaScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<Map<String, dynamic>> _pessoas = List.from(MockData.pessoas);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _conectar(int index) {
    if (_pessoas[index]['status'] == 'Enviar') {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.privacy_tip, color: AppColors.primary),
              const SizedBox(width: 8),
              const Expanded(child: Text('Permissões Sociais')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Permitir participação em recursos sociais Beta?'),
              const SizedBox(height: 12),
              const Text('Ao continuar, seu perfil ficará visível para outros usuários e você poderá interagir com eles.', style: TextStyle(fontSize: 13)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancelar', style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _pessoas[index]['status'] = 'Conectado';
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Conectado! (Simulado)'),
                    backgroundColor: AppColors.success,
                  ),
                );
              },
              child: const Text('Permitir e Conectar'),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildPessoasTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pessoas.length,
      itemBuilder: (ctx, i) {
        final p = _pessoas[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  child: Text(p['nome'][0], style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p['nome'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('${p['nivel']} • ${p['objetivos']}', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        children: (p['esportes'] as List<String>).map((e) => Chip(
                          label: Text(e, style: const TextStyle(fontSize: 10)),
                          padding: EdgeInsets.zero,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        )).toList(),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: p['status'] == 'Conectado' ? null : () => _conectar(i),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p['status'] == 'Conectado' ? Colors.grey : AppColors.primary,
                    minimumSize: const Size(80, 36),
                  ),
                  child: Text(p['status'] == 'Conectado' ? 'Conectado' : 'Conectar'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesafiosTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: MockData.desafios.length,
      itemBuilder: (ctx, i) {
        final d = MockData.desafios[i];
        final pct = d['progresso'] / d['meta'];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(d['titulo'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                    Icon(Icons.people, size: 16, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text('${d['participantes']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: pct,
                  backgroundColor: AppColors.bgInput,
                  color: AppColors.warning,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Progresso: ${d['progresso'].toStringAsFixed(0)}', style: const TextStyle(fontSize: 12)),
                    Text('Faltam: ${d['restante'].toStringAsFixed(0)}', style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEventosTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: MockData.eventos.length,
      itemBuilder: (ctx, i) {
        final e = MockData.eventos[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.event, color: AppColors.success),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e['titulo'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.access_time, size: 14, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(e['data'], style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.location_on, size: 14, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(e['local'], style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${e['inscritos']} interessados', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    OutlinedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: const Text('Interesse registrado! (Simulado)'), backgroundColor: AppColors.success),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(color: AppColors.primary),
                      ),
                      child: const Text('Tenho interesse'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Text('Social '),
            BetaBadgeWidget(),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Pessoas'),
            Tab(text: 'Desafios'),
            Tab(text: 'Eventos'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPessoasTab(),
          _buildDesafiosTab(),
          _buildEventosTab(),
        ],
      ),
    );
  }
}
