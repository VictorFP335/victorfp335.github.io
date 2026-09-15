import 'package:flutter/material.dart';
import '../utils/theme.dart';
import '../widgets/beta_badge_widget.dart';

class AppsParceirosScreen extends StatefulWidget {
  const AppsParceirosScreen({super.key});

  @override
  State<AppsParceirosScreen> createState() => _AppsParceirosScreenState();
}

class _AppsParceirosScreenState extends State<AppsParceirosScreen> {
  final Map<String, bool> _connectedApps = {
    'Strava': false,
    'Google Fit': false,
    'Samsung Health': false,
    'Apple Health': false,
    'Fitbit': false,
    'Garmin Connect': false,
    'Adidas Running': false,
    'Nike Run Club': false,
  };

  final Map<String, IconData> _appIcons = {
    'Strava': Icons.directions_bike,
    'Google Fit': Icons.favorite,
    'Samsung Health': Icons.health_and_safety,
    'Apple Health': Icons.monitor_heart,
    'Fitbit': Icons.watch,
    'Garmin Connect': Icons.map,
    'Adidas Running': Icons.directions_run,
    'Nike Run Club': Icons.directions_run,
  };

  void _toggleConnection(String appName) {
    if (_connectedApps[appName] == true) {
      setState(() {
        _connectedApps[appName] = false;
      });
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(_appIcons[appName], color: AppColors.primary),
            const SizedBox(width: 8),
            const Expanded(child: Text('Autorização Necessária')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Permitir sincronização de exercícios e dados com $appName?'),
            const SizedBox(height: 12),
            const Text('Dados importados poderão incluir:\n• Caminhadas\n• Corridas\n• Pedaladas\n• Treinos\n• Distância\n• Calorias gastas\n• Tempo de atividade', style: TextStyle(fontSize: 13, height: 1.5)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Nota (BETA): Tela de consentimento simulada. O status de conexão será salvo apenas localmente.',
                style: TextStyle(fontSize: 12, color: AppColors.warning),
              ),
            ),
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
                _connectedApps[appName] = true;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$appName conectado!'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            child: const Text('Autorizar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Text('Apps Parceiros '),
            BetaBadgeWidget(),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Conecte suas contas para importar atividades automaticamente para o CaloriFit.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _connectedApps.keys.length,
              itemBuilder: (c, i) {
                final appName = _connectedApps.keys.elementAt(i);
                final isConnected = _connectedApps[appName]!;
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: isConnected ? AppColors.success.withValues(alpha: 0.2) : AppColors.bgInput,
                      child: Icon(_appIcons[appName], color: isConnected ? AppColors.success : AppColors.textMuted),
                    ),
                    title: Text(appName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: isConnected 
                      ? Text('Sincronizado há 1h\n3 atividades importadas', style: TextStyle(fontSize: 12, color: AppColors.success))
                      : const Text('Não conectado', style: TextStyle(fontSize: 12)),
                    trailing: OutlinedButton(
                      onPressed: () => _toggleConnection(appName),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isConnected ? AppColors.danger : AppColors.primary,
                        side: BorderSide(color: isConnected ? AppColors.danger : AppColors.primary),
                      ),
                      child: Text(isConnected ? 'Desconectar' : 'Conectar'),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
