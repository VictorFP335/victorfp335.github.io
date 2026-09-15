import 'package:flutter/material.dart';
import '../utils/theme.dart';
import '../widgets/beta_badge_widget.dart';
import '../utils/mock_data.dart';

class GamificacaoScreen extends StatelessWidget {
  const GamificacaoScreen({super.key});

  Widget _buildLevelCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primary.withValues(alpha: 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Nível 12', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              Icon(Icons.star, color: Colors.amber, size: 32),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: 0.65,
            backgroundColor: Colors.white.withValues(alpha: 0.3),
            color: Colors.white,
            minHeight: 10,
            borderRadius: BorderRadius.circular(5),
          ),
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('650 XP', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
              Text('1000 XP para Nível 13', style: TextStyle(color: Colors.white, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConquistas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Medalhas e Conquistas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.8,
          ),
          itemCount: MockData.conquistas.length,
          itemBuilder: (ctx, i) {
            final c = MockData.conquistas[i];
            final desbloqueado = c['desbloqueado'] as bool;
            return Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: desbloqueado ? AppColors.warning.withValues(alpha: 0.2) : AppColors.bgInput,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: desbloqueado ? AppColors.warning : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Text(
                    c['icone'],
                    style: TextStyle(
                      fontSize: 32,
                      color: desbloqueado ? null : Colors.grey,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  c['titulo'],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: desbloqueado ? AppColors.textMain : AppColors.textMuted,
                    fontWeight: desbloqueado ? FontWeight.bold : FontWeight.normal,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildRankingSemanal() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Ranking Semanal (Pontos de Atividade)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Text('1', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.amber)),
                title: const Text('Ana Silva'),
                trailing: Text('1.250 pts', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Text('2', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey)),
                title: const Text('Você'),
                trailing: Text('980 pts', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                tileColor: AppColors.primary.withValues(alpha: 0.05),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Text('3', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.brown)),
                title: const Text('Carlos Eduardo'),
                trailing: Text('850 pts', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Text('Gamificação '),
            BetaBadgeWidget(),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLevelCard(),
            const SizedBox(height: 32),
            _buildConquistas(),
            const SizedBox(height: 32),
            _buildRankingSemanal(),
          ],
        ),
      ),
    );
  }
}
