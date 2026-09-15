import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../database/database_helper.dart';
import '../models/user.dart';
import '../models/agua.dart';
import '../models/lembrete.dart';
import '../models/peso_log.dart';
import '../models/composicao_corporal.dart';
import '../utils/auth_service.dart';
import '../utils/theme.dart';
import 'login_screen.dart';
import 'refeicoes_screen.dart';
import 'exercicios_screen.dart';
import 'analytics_screen.dart';
import 'analytics_nutricional_screen.dart';
import 'food_vision_screen.dart';
import 'composicao_corporal_screen.dart';
import 'dispositivos_fitness_screen.dart';
import 'apps_parceiros_screen.dart';
import 'social_beta_screen.dart';
import 'gamificacao_screen.dart';
import '../utils/copyright_widget.dart';
import '../widgets/info_tooltip_widget.dart';
import '../widgets/beta_badge_widget.dart';


class HomeScreen extends StatefulWidget {
  final User user;
  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late User _user;
  DateTime _selectedDate = DateTime.now();
  int _totalConsumido = 0;
  int _totalGasto = 0;
  int _aguaConsumida = 0;
  List<Lembrete> _lembretes = [];
  List<PesoLog> _pesos = [];
  List<ComposicaoCorporal> _composicoes = [];
  Map<String, int> _consumoPorDia = {};
  Map<String, int> _gastoPorDia = {};

  final _pesoCtrl = TextEditingController();
  final _alturaCtrl = TextEditingController();
  final _lembreteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _pesoCtrl.text = _user.peso.toString();
    _alturaCtrl.text = _user.altura.toStringAsFixed(0);
    _loadData();
  }

  String get _dateKey => DateFormat('dd/MM/yyyy').format(_selectedDate);
  String get _dateKeyISO => DateFormat('yyyy-MM-dd').format(_selectedDate);

  Future<void> _loadData() async {
    final db = DatabaseHelper.instance;
    final refeicoes = await db.getRefeicoesByDate(_user.id!, _dateKeyISO);
    final exercicios = await db.getExerciciosByDate(_user.id!, _dateKeyISO);
    final aguas = await db.getAguaByDate(_user.id!, _dateKeyISO);
    final lembretes = await db.getLembretesByUser(_user.id!);
    final pesos = await db.getPesoLogsByUser(_user.id!);
    final consumo = await db.getCaloriasPorDia(_user.id!, 'refeicoes');
    final gasto = await db.getCaloriasPorDia(_user.id!, 'exercicios');

    setState(() {
      _totalConsumido = refeicoes.fold(0, (s, r) => s + r.calorias);
      _totalGasto = exercicios.fold(0, (s, e) => s + e.calorias);
      _aguaConsumida = aguas.fold(0, (s, a) => s + a.quantidadeMl);
      _lembretes = lembretes;
      _pesos = pesos;
      _consumoPorDia = consumo;
      _gastoPorDia = gasto;
    });
    // Load body composition asynchronously
    DatabaseHelper.instance.getComposicoesByUser(_user.id!).then((c) {
      if (mounted) setState(() => _composicoes = c);
    });
  }

  Future<void> _addAgua(int ml) async {
    await DatabaseHelper.instance.insertAgua(Agua(
      quantidadeMl: ml,
      data: '$_dateKeyISO 00:00',
      userId: _user.id!,
    ));
    _loadData();
  }

  Future<void> _savePerfil() async {
    final pesoVal = double.tryParse(_pesoCtrl.text.replaceAll(',', '.'));
    final alturaVal = double.tryParse(_alturaCtrl.text.replaceAll(',', '.'));
    if (pesoVal == null || alturaVal == null) return;

    bool pesoAlterado = _user.peso != pesoVal;

    _user.peso = pesoVal;
    _user.altura = alturaVal;

    await DatabaseHelper.instance.updateUser(_user);

    if (pesoAlterado) {
      final log = PesoLog(
        valor: pesoVal,
        data: _dateKey,
        dataCrua: DateTime.now().toIso8601String(),
        userId: _user.id!,
      );
      await DatabaseHelper.instance.insertPesoLog(log);
    }

    _loadData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('Perfil atualizado!'), backgroundColor: AppColors.success));
    }
  }

  Future<void> _addLembrete() async {
    final texto = _lembreteCtrl.text.trim();
    if (texto.isEmpty) return;
    await DatabaseHelper.instance
        .insertLembrete(Lembrete(texto: texto, userId: _user.id!));
    _lembreteCtrl.clear();
    _loadData();
  }

  Future<void> _toggleLembrete(Lembrete l) async {
    l.concluido = !l.concluido;
    await DatabaseHelper.instance.updateLembrete(l);
    _loadData();
  }

  Future<void> _deleteLembrete(String id) async {
    await DatabaseHelper.instance.deleteLembrete(id);
    _loadData();
  }

  Widget _statCard(String label, String value, Color color, IconData icon, {Widget? trailing}) {
    return Card(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border(top: BorderSide(color: color, width: 4)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(label,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12))),
              ?trailing,
            ]),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildCalChart() {
    final allDates = <String>{
      ..._consumoPorDia.keys,
      ..._gastoPorDia.keys,
    }.toList()..sort();

    if (allDates.isEmpty) {
      return Center(
          child: Text('Sem dados ainda', style: TextStyle(color: AppColors.textMuted)));
    }

    final bmr = _user.calcularBMR();
    final groups = List.generate(allDates.length, (i) {
      final d = allDates[i];
      return BarChartGroupData(x: i, barRods: [
        BarChartRodData(
            toY: (_consumoPorDia[d] ?? 0).toDouble(),
            color: AppColors.danger.withValues(alpha: 0.8),
            width: 8,
            borderRadius: BorderRadius.circular(4)),
        BarChartRodData(
            toY: (_gastoPorDia[d] ?? 0).toDouble(),
            color: AppColors.success.withValues(alpha: 0.8),
            width: 8,
            borderRadius: BorderRadius.circular(4)),
      ]);
    });

    return SizedBox(
      height: 200,
      child: BarChart(BarChartData(
        barGroups: groups,
        gridData: FlGridData(
          horizontalInterval: bmr / 2,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: AppColors.bgInput, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 44,
            getTitlesWidget: (v, _) =>
                Text('${v.toInt()}', style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
          )),
          bottomTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (v, _) {
              final idx = v.toInt();
              if (idx < 0 || idx >= allDates.length) return const SizedBox();
              final dateStr = allDates[idx];
              if (dateStr.contains('-')) {
                final parts = dateStr.split('-');
                if (parts.length >= 3) {
                  return Text('${parts[2]}/${parts[1]}',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 9));
                }
              } else if (dateStr.contains('/')) {
                final parts = dateStr.split('/');
                if (parts.length >= 2) {
                  return Text('${parts[0]}/${parts[1]}',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 9));
                }
              }
              return Text(dateStr, style: TextStyle(color: AppColors.textMuted, fontSize: 9));
            },
          )),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        extraLinesData: ExtraLinesData(horizontalLines: [
          HorizontalLine(
              y: bmr,
              color: AppColors.secondary,
              strokeWidth: 2,
              dashArray: [6, 4],
              label: HorizontalLineLabel(
                  show: true,
                  labelResolver: (_) => 'TMB',
                  style: TextStyle(color: AppColors.secondary, fontSize: 10)))
        ]),
      )),
    );
  }

  Widget _buildWeightChart() {
    if (_pesos.isEmpty) {
      return Center(
          child: Text('Sem registros de peso', style: TextStyle(color: AppColors.textMuted)));
    }
    final spots = List.generate(_pesos.length,
        (i) => FlSpot(i.toDouble(), _pesos[i].valor));

    return SizedBox(
      height: 180,
      child: LineChart(LineChartData(
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.warning,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
                show: true,
                color: AppColors.warning.withValues(alpha: 0.1)),
          )
        ],
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            getTitlesWidget: (v, _) =>
                Text('${v.toStringAsFixed(0)}kg',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
          )),
          bottomTitles: AxisTitles(sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (v, _) {
              final idx = v.toInt();
              if (idx < 0 || idx >= _pesos.length) return const SizedBox();
              final dateStr = _pesos[idx].data;
              if (dateStr.contains('-')) {
                final parts = dateStr.split('-');
                if (parts.length >= 3) {
                  return Text('${parts[2]}/${parts[1]}',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 9));
                }
              } else if (dateStr.contains('/')) {
                final parts = dateStr.split('/');
                if (parts.length >= 2) {
                  return Text('${parts[0]}/${parts[1]}',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 9));
                }
              }
              return Text(dateStr, style: TextStyle(color: AppColors.textMuted, fontSize: 9));
            },
          )),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bmr = _user.calcularBMR();
    final metaAgua = _user.calcularMetaAgua();
    final saldo = bmr + _totalGasto - _totalConsumido;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CaloriFit'),
        actions: [
          // Toggle de tema claro/escuro
          const ThemeToggleWidget(),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                  builder: (ctx, child) => Theme(
                    data: Theme.of(ctx).copyWith(
                        colorScheme: ColorScheme.dark(
                            primary: AppColors.primary,
                            surface: AppColors.bgCard)),
                    child: child!,
                  ),
                );
                if (picked != null) {
                  setState(() => _selectedDate = picked);
                  _loadData();
                }
              },
              icon: Icon(Icons.calendar_today, size: 16, color: AppColors.textMuted),
              label: Text(_dateKey,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ),
          ),
          IconButton(
            icon: Icon(Icons.logout, color: AppColors.textMuted),
            onPressed: () async {
              await AuthService.logout();
              if (!context.mounted) return;
              Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Greeting
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text('Olá, ${_user.nome}! 👋',
                  style: TextStyle(
                      color: AppColors.textMain, fontSize: 18, fontWeight: FontWeight.w600)),
            ),

            // Objetivo
            if (_user.objetivo != null)
              Card(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border(left: BorderSide(color: AppColors.warning, width: 5)),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('🎯 Meu Propósito: ${_user.objetivo}',
                          style: TextStyle(
                              color: AppColors.warning, fontWeight: FontWeight.bold)),
                      if (_user.anotacoes != null && _user.anotacoes!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('"${_user.anotacoes}"',
                              style: TextStyle(
                                  color: AppColors.textMuted, fontStyle: FontStyle.italic)),
                        ),
                    ],
                  ),
                ),
              ),

            // Stats grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.6,
              mainAxisSpacing: 0,
              crossAxisSpacing: 8,
              children: [
                _statCard('TMB (Harris-Benedict)',
                    '${bmr.toStringAsFixed(0)} kcal', AppColors.secondary, Icons.monitor_heart, trailing: const InfoTooltipWidget(title: 'TMB (Taxa Metabólica Basal)', description: 'Calculada usando a equação de Harris-Benedict. Representa as calorias que seu corpo queima naturalmente em repouso absoluto durante o dia.')),
                _statCard('Ingerido (Hoje)',
                    '$_totalConsumido kcal', AppColors.danger, Icons.restaurant),
                _statCard('Gasto (Hoje)',
                    '$_totalGasto kcal', AppColors.success, Icons.directions_run),
                _statCard('Saldo Restante',
                    '${saldo.toStringAsFixed(0)} kcal',
                    saldo >= 0 ? AppColors.success : AppColors.danger, Icons.balance),
              ],
            ),
            const SizedBox(height: 8),

            // ── Composição Corporal card ─────────────────────────────────────
            _buildComposicaoCard(),

            // Água e Peso side by side
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Card(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border(top: BorderSide(color: AppColors.primary, width: 4)),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('💧 Água', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('$_aguaConsumida / $metaAgua ml',
                              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: (_aguaConsumida / metaAgua).clamp(0.0, 1.0),
                            backgroundColor: AppColors.bgInput,
                            color: AppColors.primary,
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Card(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border(top: BorderSide(color: AppColors.warning, width: 4)),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('⚖️ Peso e Altura', style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(
                              child: TextField(
                                controller: _pesoCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: TextStyle(color: AppColors.textMain, fontSize: 13),
                                decoration: const InputDecoration(
                                    hintText: 'kg', contentPadding: EdgeInsets.all(8)),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: TextField(
                                controller: _alturaCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: TextStyle(color: AppColors.textMain, fontSize: 13),
                                decoration: const InputDecoration(
                                    hintText: 'cm', contentPadding: EdgeInsets.all(8)),
                              ),
                            ),
                            const SizedBox(width: 6),
                            ElevatedButton(
                              onPressed: _savePerfil,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.warning,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10)),
                              child: const Text('OK', style: TextStyle(fontSize: 12)),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Água buttons
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Adicionar Água',
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _waterButton('+ 250ml', 250)),
                        const SizedBox(width: 8),
                        Expanded(child: _waterButton('+ 500ml', 500)),
                        const SizedBox(width: 8),
                        Expanded(child: _waterButton('+ 1L', 1000)),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Nav buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.push(context,
                            MaterialPageRoute(
                                builder: (_) => RefeicoesScreen(user: _user)))
                        .then((_) => _loadData()),
                    icon: const Icon(Icons.restaurant_menu, size: 18),
                    label: const Text('Refeições'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.push(context,
                            MaterialPageRoute(
                                builder: (_) => ExerciciosScreen(user: _user)))
                        .then((_) => _loadData()),
                    icon: const Icon(Icons.fitness_center, size: 18),
                    label: const Text('Exercícios'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => AnalyticsScreen(user: _user)))
                    .then((_) => _loadData()),
                icon: const Icon(Icons.analytics, size: 18),
                label: const Text('Analytics — Previsões, Score e Insights'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => AnalyticsNutricionalScreen(user: _user)))
                    .then((_) => _loadData()),
                icon: const Icon(Icons.pie_chart, size: 18),
                label: const Text('Analytics Nutricional (Backend Flask)'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => FoodVisionScreen(user: _user)))
                    .then((_) => _loadData()),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Food Vision AI — Fotografar Refeição'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              ),
            ),

            // CaloriFit Connect (Beta)
            const SizedBox(height: 16),
            Card(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border(left: BorderSide(color: AppColors.primary, width: 4)),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('CaloriFit Connect ',
                            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                        BetaBadgeWidget(),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Conecte dispositivos, apps, amigos e participe de desafios!',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 2.2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DispositivosFitnessScreen())),
                          icon: const Icon(Icons.watch, size: 16),
                          label: const Text('Dispositivos', style: TextStyle(fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.bgInput,
                            foregroundColor: AppColors.textMain,
                            elevation: 0,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppsParceirosScreen())),
                          icon: const Icon(Icons.sync, size: 16),
                          label: const Text('Apps Parceiros', style: TextStyle(fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.bgInput,
                            foregroundColor: AppColors.textMain,
                            elevation: 0,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SocialBetaScreen())),
                          icon: const Icon(Icons.group, size: 16),
                          label: const Text('Social & Eventos', style: TextStyle(fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.bgInput,
                            foregroundColor: AppColors.textMain,
                            elevation: 0,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GamificacaoScreen())),
                          icon: const Icon(Icons.emoji_events, size: 16),
                          label: const Text('Gamificação', style: TextStyle(fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.bgInput,
                            foregroundColor: AppColors.textMain,
                            elevation: 0,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),


            // Lembretes
            const SizedBox(height: 16),
            Card(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border(top: BorderSide(color: AppColors.warning, width: 4)),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('📋 Lembretes',
                        style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 10),
                    if (_lembretes.isEmpty)
                      Text('Nenhum lembrete ainda.',
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13))
                    else
                      ..._lembretes.map((l) => _lembreteItem(l)),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _lembreteCtrl,
                          style: TextStyle(color: AppColors.textMain),
                          decoration: const InputDecoration(hintText: 'Novo lembrete...'),
                          onSubmitted: (_) => _addLembrete(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _addLembrete,
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.warning,
                            padding: const EdgeInsets.all(14)),
                        child: const Icon(Icons.add),
                      ),
                    ]),
                  ],
                ),
              ),
            ),

            // Gráfico Calorias
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('📊 Evolução de Calorias',
                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Row(children: [
                      _chartLegend(AppColors.danger, 'Ingeridas'),
                      const SizedBox(width: 12),
                      _chartLegend(AppColors.success, 'Gastas'),
                      const SizedBox(width: 12),
                      _chartLegend(AppColors.secondary, 'TMB'),
                    ]),
                    const SizedBox(height: 16),
                    _buildCalChart(),
                  ],
                ),
              ),
            ),

            // Gráfico Peso
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('⚖️ Evolução do Peso',
                        style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    _buildWeightChart(),
                  ],
                ),
              ),
            ),
            const CopyrightWidget(),
          ],
        ),
      ),
    );
  }

  Widget _waterButton(String label, int ml) {
    return OutlinedButton(
      onPressed: () => _addAgua(ml),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
      child: Text(label, style: const TextStyle(fontSize: 13)),
    );
  }

  Widget _lembreteItem(Lembrete l) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        GestureDetector(
          onTap: () => _toggleLembrete(l),
          child: Icon(
            l.concluido ? Icons.check_box : Icons.check_box_outline_blank,
            color: l.concluido ? AppColors.success : AppColors.textMuted,
            size: 22,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(l.texto,
              style: TextStyle(
                  color: l.concluido ? AppColors.textMuted : AppColors.textMain,
                  decoration: l.concluido ? TextDecoration.lineThrough : null,
                  fontSize: 14)),
        ),
        IconButton(
          icon: Icon(Icons.delete_outline, color: AppColors.danger, size: 18),
          onPressed: () => _deleteLembrete(l.id!),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ]),
    );
  }

  Widget _chartLegend(Color color, String label) {
    return Row(children: [
      Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
    ]);
  }

  /// Premium entry card for the Body Composition module.
  Widget _buildComposicaoCard() {
    final ultima = _composicoes.isNotEmpty ? _composicoes.last : null;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ComposicaoCorporalScreen(user: _user),
        ),
      ).then((_) => _loadData()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              const Color(0xFF8B5CF6).withValues(alpha: 0.85),
              const Color(0xFF38BDF8).withValues(alpha: 0.85),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8B5CF6).withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(18),
        child: Row(children: [
          // Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.accessibility_new_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),

          // Text section
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Composição Corporal',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  ultima == null
                      ? 'Toque para fazer sua primeira medição'
                      : 'IMC ${ultima.imc.toStringAsFixed(1)}  •  ${ultima.percGordura.toStringAsFixed(1)}% gordura  •  ${ultima.classificacao}',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 11),
                ),
              ],
            ),
          ),

          // Arrow
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white, size: 14),
          ),
        ]),
      ),
    );
  }
}
