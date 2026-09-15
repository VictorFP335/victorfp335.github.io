import 'package:flutter/material.dart';
import '../utils/theme.dart';
import '../widgets/beta_badge_widget.dart';

class DispositivosFitnessScreen extends StatefulWidget {
  const DispositivosFitnessScreen({super.key});

  @override
  State<DispositivosFitnessScreen> createState() => _DispositivosFitnessScreenState();
}

class _DispositivosFitnessScreenState extends State<DispositivosFitnessScreen> {
  String? _connectedDevice;

  final List<Map<String, String>> _devices = [
    {'name': 'Apple Watch', 'icon': '🍏'},
    {'name': 'Samsung Galaxy Watch', 'icon': '⌚'},
    {'name': 'Garmin', 'icon': '🏃'},
    {'name': 'Fitbit', 'icon': '💖'},
    {'name': 'Huawei Watch', 'icon': '⌚'},
    {'name': 'Amazfit', 'icon': '⌚'},
    {'name': 'Wear OS', 'icon': '📱'},
    {'name': 'Polar', 'icon': '🧊'},
    {'name': 'Coros', 'icon': '🏅'},
    {'name': 'Outros (Bluetooth)', 'icon': '🔗'},
  ];

  void _connectDevice(String deviceName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.privacy_tip, color: AppColors.primary),
            const SizedBox(width: 8),
            const Expanded(child: Text('Permissões Necessárias')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Permitir acesso aos dados de atividade física de $deviceName?'),
            const SizedBox(height: 12),
            const Text('• Passos\n• Distância percorrida\n• Frequência cardíaca\n• Exercícios registrados\n• Calorias gastas\n• Sono', style: TextStyle(fontSize: 13, height: 1.5)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Nota (BETA): A conexão será simulada para fins de testes. Nenhum dado real será transmitido.',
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
                _connectedDevice = deviceName;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Dispositivo conectado com sucesso! (Simulado)'),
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

  void _disconnectDevice() {
    setState(() {
      _connectedDevice = null;
    });
  }

  Widget _buildDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle, color: AppColors.success),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$_connectedDevice Conectado', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const Text('Última sincronização: Agora', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: _disconnectDevice,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: BorderSide(color: AppColors.danger),
                ),
                child: const Text('Desconectar'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text('Dados Sincronizados Hoje', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _statCard('Passos', '8.432', Icons.directions_walk, Colors.blue),
            _statCard('Calorias', '450 kcal', Icons.local_fire_department, Colors.orange),
            _statCard('Exercícios', '1 (Corrida)', Icons.fitness_center, Colors.green),
            _statCard('Tempo Ativo', '45 min', Icons.timer, Colors.purple),
            _statCard('Distância', '5.2 km', Icons.map, Colors.teal),
          ],
        ),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border(top: BorderSide(color: color, width: 4)),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold)),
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
            Text('Dispositivos '),
            BetaBadgeWidget(),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _connectedDevice != null
            ? _buildDashboard()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Conecte seu dispositivo para sincronizar dados automaticamente.',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 24),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _devices.length,
                    separatorBuilder: (c, i) => const Divider(height: 1),
                    itemBuilder: (c, i) {
                      final device = _devices[i];
                      return ListTile(
                        leading: Text(device['icon']!, style: const TextStyle(fontSize: 24)),
                        title: Text(device['name']!),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _connectDevice(device['name']!),
                      );
                    },
                  ),
                ],
              ),
      ),
    );
  }
}
