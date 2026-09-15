import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/composicao_corporal.dart';
import '../models/user.dart';
import '../services/composicao_service.dart';
import '../utils/theme.dart';
import '../widgets/composicao/circular_progress_gauge.dart';
import '../widgets/composicao/metric_card.dart';
import '../widgets/composicao/body_insight_card.dart';
import '../widgets/composicao/evolution_chart.dart';

class ComposicaoCorporalScreen extends StatefulWidget {
  final User user;
  const ComposicaoCorporalScreen({super.key, required this.user});

  @override
  State<ComposicaoCorporalScreen> createState() =>
      _ComposicaoCorporalScreenState();
}

class _ComposicaoCorporalScreenState extends State<ComposicaoCorporalScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  List<ComposicaoCorporal> _historico = [];
  bool _loading = true;

  // ── Formulário ─────────────────────────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();
  final _pesoCtrl = TextEditingController();
  final _alturaCtrl = TextEditingController();
  final _idadeCtrl = TextEditingController();
  final _cinturaCtrl = TextEditingController();
  final _pescocoCtrl = TextEditingController();
  final _quadrilCtrl = TextEditingController();
  String _sexo = 'M';
  String _nivelAtividade = 'moderadamente_ativo';
  String _objetivo = 'manutencao';
  bool _calculando = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    // Pre-fill from user profile
    _pesoCtrl.text = widget.user.peso.toString();
    _alturaCtrl.text = widget.user.altura.toStringAsFixed(0);
    _idadeCtrl.text = widget.user.idade.toString();
    _sexo = widget.user.sexo.toUpperCase() == 'F' ? 'F' : 'M';
    _objetivo = widget.user.objetivo == 'ganho de massa'
        ? 'ganho_massa'
        : widget.user.objetivo == 'emagrecimento'
            ? 'emagrecimento'
            : 'manutencao';
    _loadHistorico();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _pesoCtrl.dispose();
    _alturaCtrl.dispose();
    _idadeCtrl.dispose();
    _cinturaCtrl.dispose();
    _pescocoCtrl.dispose();
    _quadrilCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistorico() async {
    setState(() => _loading = true);
    final data = await DatabaseHelper.instance
        .getComposicoesByUser(widget.user.id!);
    setState(() {
      _historico = data;
      _loading = false;
    });
  }

  Future<void> _calcularESalvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _calculando = true);

    try {
      final input = ComposicaoCorporal(
        userId: widget.user.id!,
        dataCrua: DateTime.now().toIso8601String(),
        peso: double.parse(_pesoCtrl.text.replaceAll(',', '.')),
        altura: double.parse(_alturaCtrl.text.replaceAll(',', '.')),
        sexo: _sexo,
        idade: int.parse(_idadeCtrl.text),
        nivelAtividade: _nivelAtividade,
        objetivo: _objetivo,
        cintura: _cinturaCtrl.text.isNotEmpty
            ? double.tryParse(_cinturaCtrl.text.replaceAll(',', '.'))
            : null,
        pescoco: _pescocoCtrl.text.isNotEmpty
            ? double.tryParse(_pescocoCtrl.text.replaceAll(',', '.'))
            : null,
        quadril: _quadrilCtrl.text.isNotEmpty
            ? double.tryParse(_quadrilCtrl.text.replaceAll(',', '.'))
            : null,
      );

      final resultado = ComposicaoService.instance.calcular(input);
      await DatabaseHelper.instance.insertComposicao(resultado);
      await _loadHistorico();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Composição calculada e salva!'),
          backgroundColor: AppColors.success,
        ));
        _tabs.animateTo(0); // volta para o dashboard
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erro ao calcular: $e'),
          backgroundColor: AppColors.danger,
        ));
      }
    } finally {
      setState(() => _calculando = false);
    }
  }

  Future<void> _deleteMedicao(String id) async {
    await DatabaseHelper.instance.deleteComposicao(id);
    await _loadHistorico();
  }

  // ── DASHBOARD ───────────────────────────────────────────────────────────────

  Widget _buildDashboard() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_historico.isEmpty) {
      return _buildEmptyDashboard();
    }

    final ultima = _historico.last;
    final insights =
        ComposicaoService.instance.gerarInsights(_historico);
    final svc = ComposicaoService.instance;
    final isMale = ultima.sexo.toUpperCase() == 'M';
    final faixas = ComposicaoService.faixasGordura(ultima.sexo);
    final maxBF = faixas['obesidade']! + 5;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Disclaimer banner
        _DisclaimerBanner(),
        const SizedBox(height: 16),

        // Gauge principal — % gordura
        Center(
          child: Column(children: [
            CircularProgressGauge(
              value: ultima.percGordura,
              min: 0,
              max: maxBF,
              label: 'Gordura\nCorporal',
              unit: '%',
              color: svc.statusCor(
                  'percGordura', ultima.percGordura, ultima.sexo, ultima.idade),
              size: 180,
            ),
            const SizedBox(height: 6),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${ultima.classificacao}  •  ${_dataFormatada(ultima.dataCrua)}',
                style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // Grid de métricas
        _buildMetricsGrid(ultima, svc, isMale),
        const SizedBox(height: 20),

        // Insights
        if (insights.isNotEmpty) ...[
          Text('🧠 Insights',
              style: TextStyle(
                  color: AppColors.textMain,
                  fontSize: 15,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...insights.asMap().entries.map(
              (e) => BodyInsightCard(insight: e.value, index: e.key)),
          const SizedBox(height: 20),
        ],

        // Gráfico
        EvolutionChart(historico: _historico),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildMetricsGrid(
      ComposicaoCorporal c, ComposicaoService svc, bool isMale) {
    final metrics = [
      _MetricDef(
        title: 'IMC',
        value: c.imc.toStringAsFixed(1),
        unit: 'kg/m²',
        icon: Icons.monitor_weight_outlined,
        reference: 'Ideal: 18.5 – 24.9',
        statusColor: svc.statusCor('imc', c.imc, c.sexo, c.idade),
      ),
      _MetricDef(
        title: 'Gordura Corporal',
        value: c.percGordura.toStringAsFixed(1),
        unit: '%',
        icon: Icons.bubble_chart_outlined,
        reference: isMale ? 'Saudável: 14–25%' : 'Saudável: 21–32%',
        statusColor:
            svc.statusCor('percGordura', c.percGordura, c.sexo, c.idade),
        progressValue: (c.percGordura / (isMale ? 32.0 : 40.0)).clamp(0, 1),
        progressColor: svc.statusCor('percGordura', c.percGordura, c.sexo, c.idade),
      ),
      _MetricDef(
        title: 'Massa Gorda',
        value: c.massaGorda.toStringAsFixed(1),
        unit: 'kg',
        icon: Icons.water_drop_outlined,
        reference: 'Baseada em ${c.percGordura.toStringAsFixed(1)}% gordura',
        statusColor:
            svc.statusCor('percGordura', c.percGordura, c.sexo, c.idade),
      ),
      _MetricDef(
        title: 'Massa Magra',
        value: c.massaMagra.toStringAsFixed(1),
        unit: 'kg',
        icon: Icons.accessibility_new_rounded,
        reference: 'Músculos + ossos + órgãos',
        statusColor: const Color(0xFF38BDF8),
        progressValue: (c.massaMagra / c.peso).clamp(0, 1),
        progressColor: const Color(0xFF38BDF8),
      ),
      _MetricDef(
        title: 'Massa Muscular',
        value: c.massaMuscular.toStringAsFixed(1),
        unit: 'kg',
        icon: Icons.fitness_center_rounded,
        reference: '~${(c.massaMuscular / c.peso * 100).toStringAsFixed(0)}% do peso',
        statusColor: const Color(0xFF8B5CF6),
        progressValue: (c.massaMuscular / c.peso).clamp(0, 1),
        progressColor: const Color(0xFF8B5CF6),
      ),
      _MetricDef(
        title: 'Água Corporal',
        value: c.aguaCorporal.toStringAsFixed(1),
        unit: '%',
        icon: Icons.water_outlined,
        reference: isMale ? 'Ideal: 50–65%' : 'Ideal: 45–60%',
        statusColor:
            svc.statusCor('aguaCorporal', c.aguaCorporal, c.sexo, c.idade),
        progressValue: (c.aguaCorporal / 70).clamp(0, 1),
        progressColor: const Color(0xFF06B6D4),
      ),
      _MetricDef(
        title: 'TMB (Mifflin)',
        value: c.tmb.toStringAsFixed(0),
        unit: 'kcal/dia',
        icon: Icons.local_fire_department_outlined,
        reference: 'Metabolismo basal',
        statusColor: const Color(0xFFEC4899),
      ),
      _MetricDef(
        title: 'TDEE',
        value: c.tdee.toStringAsFixed(0),
        unit: 'kcal/dia',
        icon: Icons.bolt_rounded,
        reference: 'Gasto energético total',
        statusColor: const Color(0xFFF97316),
      ),
      _MetricDef(
        title: 'Gordura Visceral',
        value: c.gorduraVisceral.toStringAsFixed(1),
        unit: '/20',
        icon: Icons.favorite_border_rounded,
        reference: 'Ideal: ≤ 9',
        statusColor: svc.statusCor(
            'gorduraVisceral', c.gorduraVisceral, c.sexo, c.idade),
        progressValue: (c.gorduraVisceral / 20).clamp(0, 1),
        progressColor:
            svc.statusCor('gorduraVisceral', c.gorduraVisceral, c.sexo, c.idade),
      ),
      _MetricDef(
        title: 'Peso Ideal',
        value: c.pesoIdeal.toStringAsFixed(1),
        unit: 'kg',
        icon: Icons.balance_rounded,
        reference:
            'Atual: ${c.peso.toStringAsFixed(1)} kg (${(c.peso - c.pesoIdeal) >= 0 ? '+' : ''}${(c.peso - c.pesoIdeal).toStringAsFixed(1)} kg)',
        statusColor: (c.peso - c.pesoIdeal).abs() < 5
            ? const Color(0xFF10B981)
            : const Color(0xFFF59E0B),
      ),
      _MetricDef(
        title: 'Idade Metabólica',
        value: c.idadeMetabolica.toStringAsFixed(0),
        unit: 'anos',
        icon: Icons.psychology_outlined,
        reference:
            'Sua idade: ${c.idade} anos',
        statusColor: c.idadeMetabolica <= c.idade
            ? const Color(0xFF10B981)
            : c.idadeMetabolica <= c.idade + 10
                ? const Color(0xFFF59E0B)
                : const Color(0xFFEF4444),
      ),
      _MetricDef(
        title: 'Classificação',
        value: c.classificacao,
        unit: '',
        icon: Icons.category_outlined,
        reference: 'Baseada em % gordura',
        statusColor:
            svc.statusCor('percGordura', c.percGordura, c.sexo, c.idade),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.05,
      ),
      itemCount: metrics.length,
      itemBuilder: (_, i) {
        final m = metrics[i];
        return MetricCard(
          title: m.title,
          value: m.value,
          unit: m.unit,
          reference: m.reference,
          statusColor: m.statusColor,
          icon: m.icon,
          progressValue: m.progressValue,
          progressColor: m.progressColor ?? AppColors.primary,
        );
      },
    );
  }

  Widget _buildEmptyDashboard() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.accessibility_new_rounded,
              size: 64, color: AppColors.textMuted),
          const SizedBox(height: 16),
          Text('Nenhuma medição ainda',
              style: TextStyle(
                  color: AppColors.textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Vá para "Nova Medição" para começar.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => _tabs.animateTo(1),
            icon: const Icon(Icons.add),
            label: const Text('Nova Medição'),
          ),
        ],
      ),
    );
  }

  // ── FORMULÁRIO ─────────────────────────────────────────────────────────────

  Widget _buildFormulario() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _DisclaimerBanner(),
        const SizedBox(height: 16),

        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Dados Pessoais'),
              const SizedBox(height: 10),

              // Sexo
              Row(children: [
                Expanded(
                  child: _GenderButton(
                    label: '♂ Masculino',
                    selected: _sexo == 'M',
                    onTap: () => setState(() => _sexo = 'M'),
                    color: const Color(0xFF38BDF8),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _GenderButton(
                    label: '♀ Feminino',
                    selected: _sexo == 'F',
                    onTap: () => setState(() => _sexo = 'F'),
                    color: const Color(0xFFEC4899),
                  ),
                ),
              ]),
              const SizedBox(height: 12),

              Row(children: [
                Expanded(
                  child: _field('Peso (kg)', _pesoCtrl,
                      validator: _numValidator),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field('Altura (cm)', _alturaCtrl,
                      validator: _numValidator),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field('Idade', _idadeCtrl,
                      isInt: true, validator: _numValidator),
                ),
              ]),
              const SizedBox(height: 20),

              _sectionTitle('Circunferências (opcional)'),
              _sectionSubtitle(
                  'Quando informadas, usa a fórmula Navy para maior precisão.'),
              const SizedBox(height: 10),

              Row(children: [
                Expanded(
                    child: _field('Cintura (cm)', _cinturaCtrl, required: false)),
                const SizedBox(width: 10),
                Expanded(
                    child: _field('Pescoço (cm)', _pescocoCtrl, required: false)),
                if (_sexo == 'F') ...[
                  const SizedBox(width: 10),
                  Expanded(
                      child: _field('Quadril (cm)', _quadrilCtrl,
                          required: false)),
                ],
              ]),
              const SizedBox(height: 20),

              _sectionTitle('Nível de Atividade'),
              const SizedBox(height: 8),
              _ActivitySelector(
                selected: _nivelAtividade,
                onSelect: (v) => setState(() => _nivelAtividade = v),
              ),
              const SizedBox(height: 20),

              _sectionTitle('Objetivo'),
              const SizedBox(height: 8),
              _ObjectiveSelector(
                selected: _objetivo,
                onSelect: (v) => setState(() => _objetivo = v),
              ),
              const SizedBox(height: 24),

              // CTA
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _calculando ? null : _calcularESalvar,
                  icon: _calculando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.calculate_rounded),
                  label: Text(
                      _calculando ? 'Calculando…' : 'Calcular e Salvar'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }

  // ── HISTÓRICO ───────────────────────────────────────────────────────────────

  Widget _buildHistorico() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_historico.isEmpty) {
      return Center(
        child: Text('Nenhuma medição registrada.',
            style: TextStyle(color: AppColors.textMuted)),
      );
    }

    final sorted = List<ComposicaoCorporal>.from(_historico)
      ..sort((a, b) => b.dataCrua.compareTo(a.dataCrua)); // mais recente primeiro

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        EvolutionChart(historico: _historico),
        const SizedBox(height: 16),
        Text('Todas as Medições',
            style: TextStyle(
                color: AppColors.textMain,
                fontSize: 15,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...sorted.map((c) => _buildHistoricoItem(c)),
      ],
    );
  }

  Widget _buildHistoricoItem(ComposicaoCorporal c) {
    return Dismissible(
      key: ValueKey(c.id ?? c.dataCrua),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.delete_outline, color: AppColors.danger),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Excluir medição?'),
                content: const Text('Esta ação não pode ser desfeita.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancelar')),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Excluir',
                          style: TextStyle(color: Colors.red))),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) {
        if (c.id != null) _deleteMedicao(c.id!);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.calendar_today_rounded,
                size: 13, color: AppColors.textMuted),
            const SizedBox(width: 4),
            Text(_dataFormatada(c.dataCrua),
                style: TextStyle(
                    color: AppColors.textMuted, fontSize: 12)),
            const Spacer(),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.bgInput,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(c.classificacao,
                  style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold)),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 16, runSpacing: 6, children: [
            _histStat('Peso', '${c.peso.toStringAsFixed(1)} kg'),
            _histStat('IMC', c.imc.toStringAsFixed(1)),
            _histStat('Gordura', '${c.percGordura.toStringAsFixed(1)}%'),
            _histStat('Músculos', '${c.massaMuscular.toStringAsFixed(1)} kg'),
            _histStat('TMB', '${c.tmb.toStringAsFixed(0)} kcal'),
            _histStat('TDEE', '${c.tdee.toStringAsFixed(0)} kcal'),
          ]),
        ]),
      ),
    );
  }

  Widget _histStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
        Text(value,
            style: TextStyle(
                color: AppColors.textMain,
                fontSize: 13,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  // ── BUILD ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Composição Corporal'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          tabs: const [
            Tab(text: 'Dashboard', icon: Icon(Icons.dashboard_rounded, size: 18)),
            Tab(text: 'Medição', icon: Icon(Icons.calculate_rounded, size: 18)),
            Tab(text: 'Histórico', icon: Icon(Icons.history_rounded, size: 18)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildDashboard(),
          _buildFormulario(),
          _buildHistorico(),
        ],
      ),
    );
  }

  // ── HELPERS ────────────────────────────────────────────────────────────────

  Widget _sectionTitle(String title) => Text(
        title,
        style: TextStyle(
            color: AppColors.primary,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5),
      );

  Widget _sectionSubtitle(String text) => Text(
        text,
        style: TextStyle(color: AppColors.textMuted, fontSize: 11),
      );

  Widget _field(String label, TextEditingController ctrl,
      {bool required = true,
      bool isInt = false,
      String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      keyboardType:
          isInt ? TextInputType.number : const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(color: AppColors.textMain, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      validator: required ? (validator ?? _numValidator) : null,
    );
  }

  String? _numValidator(String? v) {
    if (v == null || v.trim().isEmpty) return 'Obrigatório';
    final parsed = double.tryParse(v.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return 'Valor inválido';
    return null;
  }

  String _dataFormatada(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SUB-WIDGETS INTERNOS
// ─────────────────────────────────────────────────────────────────────────────

class _DisclaimerBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.35), width: 1),
      ),
      child: Row(children: [
        const Icon(Icons.info_outline_rounded,
            color: Color(0xFFF59E0B), size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Os valores são estimativas e não substituem equipamentos de bioimpedância profissionais.',
            style: TextStyle(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.9),
                fontSize: 11),
          ),
        ),
      ]),
    );
  }
}

class _GenderButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  const _GenderButton({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.15)
              : AppColors.bgInput.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? color : AppColors.textMuted,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _ActivitySelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;

  const _ActivitySelector({required this.selected, required this.onSelect});

  static const _options = <Map<String, String>>[
    {'key': 'sedentario', 'emoji': '🛋️', 'label': 'Sedentário', 'desc': 'Pouco ou nenhum'},
    {'key': 'levemente_ativo', 'emoji': '🚶', 'label': 'Leve', 'desc': '1–3x/semana'},
    {'key': 'moderadamente_ativo', 'emoji': '🏃', 'label': 'Moderado', 'desc': '3–5x/semana'},
    {'key': 'muito_ativo', 'emoji': '🏋️', 'label': 'Ativo', 'desc': '6–7x/semana'},
    {'key': 'extremamente_ativo', 'emoji': '⚡', 'label': 'Intenso', 'desc': '2x/dia'},
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _options.map((opt) {
          final key = opt['key']!;
          final emoji = opt['emoji']!;
          final label = opt['label']!;
          final desc = opt['desc']!;
          final sel = key == selected;
          return GestureDetector(
            onTap: () => onSelect(key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: sel
                    ? AppColors.primary.withValues(alpha: 0.15)
                    : AppColors.bgCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: sel ? AppColors.primary : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(height: 4),
                Text(label,
                    style: TextStyle(
                        color: sel ? AppColors.primary : AppColors.textMain,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
                Text(desc,
                    style: TextStyle(
                        color: AppColors.textMuted, fontSize: 9)),
              ]),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ObjectiveSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;

  const _ObjectiveSelector({required this.selected, required this.onSelect});

  static const _options = <Map<String, String>>[
    {'key': 'emagrecimento', 'emoji': '🔥', 'label': 'Emagrecimento'},
    {'key': 'manutencao', 'emoji': '⚖️', 'label': 'Manutenção'},
    {'key': 'ganho_massa', 'emoji': '💪', 'label': 'Ganho de Massa'},
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_options.length, (i) {
        final opt = _options[i];
        final key = opt['key']!;
        final emoji = opt['emoji']!;
        final label = opt['label']!;
        final sel = key == selected;
        return Expanded(
          child: GestureDetector(
            onTap: () => onSelect(key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(right: i < _options.length - 1 ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: sel
                    ? AppColors.secondary.withValues(alpha: 0.15)
                    : AppColors.bgCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: sel ? AppColors.secondary : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: sel ? AppColors.secondary : AppColors.textMuted,
                    fontSize: 10,
                    fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ]),
            ),
          ),
        );
      }),
    );
  }
}

// Helper data class for metric grid
class _MetricDef {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final String? reference;
  final Color statusColor;
  final double? progressValue;
  final Color? progressColor;

  const _MetricDef({
    required this.title,
    required this.value,
    required this.unit,
    required this.icon,
    required this.statusColor,
    this.reference,
    this.progressValue,
    this.progressColor,
  });
}
