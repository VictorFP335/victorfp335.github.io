// ignore_for_file: non_constant_identifier_names

/// Modelo de uma medição de composição corporal.
/// Preparado para integração futura com balanças Bluetooth.
class ComposicaoCorporal {
  final String? id;
  final String userId;

  // ── Dados de entrada ──────────────────────────────────────────────
  final String dataCrua; // ISO 8601
  final double peso; // kg
  final double altura; // cm
  final String sexo; // 'M' | 'F'
  final int idade;
  final String nivelAtividade; // sedentario | levemente_ativo | moderadamente_ativo | muito_ativo | extremamente_ativo
  final String objetivo; // emagrecimento | manutencao | ganho_massa

  /// Medidas de circunferência (opcionais — usadas pela fórmula Navy)
  final double? cintura; // cm
  final double? pescoco; // cm
  final double? quadril; // cm (necessário para mulheres na fórmula Navy)

  // ── Resultados calculados ─────────────────────────────────────────
  final double imc;
  final double percGordura; // %
  final double massaGorda; // kg
  final double massaMagra; // kg
  final double massaMuscular; // kg
  final double aguaCorporal; // %
  final double tmb; // kcal/dia
  final double tdee; // kcal/dia
  final double gorduraVisceral; // 1–20
  final double pesoIdeal; // kg
  final double idadeMetabolica;
  final String classificacao; // ex: "Saudável", "Sobrepeso"…

  /// Para integração futura com balanças Bluetooth
  final String fonteDados; // 'manual' | 'bluetooth'
  final String? dispositivoBluetooth;

  ComposicaoCorporal({
    this.id,
    required this.userId,
    required this.dataCrua,
    required this.peso,
    required this.altura,
    required this.sexo,
    required this.idade,
    required this.nivelAtividade,
    required this.objetivo,
    this.cintura,
    this.pescoco,
    this.quadril,
    this.imc = 0,
    this.percGordura = 0,
    this.massaGorda = 0,
    this.massaMagra = 0,
    this.massaMuscular = 0,
    this.aguaCorporal = 0,
    this.tmb = 0,
    this.tdee = 0,
    this.gorduraVisceral = 0,
    this.pesoIdeal = 0,
    this.idadeMetabolica = 0,
    this.classificacao = '',
    this.fonteDados = 'manual',
    this.dispositivoBluetooth,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'data_crua': dataCrua,
        'peso': peso,
        'altura': altura,
        'sexo': sexo,
        'idade': idade,
        'nivel_atividade': nivelAtividade,
        'objetivo': objetivo,
        if (cintura != null) 'cintura': cintura,
        if (pescoco != null) 'pescoco': pescoco,
        if (quadril != null) 'quadril': quadril,
        'imc': imc,
        'perc_gordura': percGordura,
        'massa_gorda': massaGorda,
        'massa_magra': massaMagra,
        'massa_muscular': massaMuscular,
        'agua_corporal': aguaCorporal,
        'tmb': tmb,
        'tdee': tdee,
        'gordura_visceral': gorduraVisceral,
        'peso_ideal': pesoIdeal,
        'idade_metabolica': idadeMetabolica,
        'classificacao': classificacao,
        'fonte_dados': fonteDados,
        if (dispositivoBluetooth != null) 'dispositivo_bluetooth': dispositivoBluetooth,
      };

  factory ComposicaoCorporal.fromMap(Map<String, dynamic> m, {String? id}) =>
      ComposicaoCorporal(
        id: id ?? m['id'] as String?,
        userId: m['user_id'] as String,
        dataCrua: m['data_crua'] as String,
        peso: (m['peso'] as num).toDouble(),
        altura: (m['altura'] as num).toDouble(),
        sexo: m['sexo'] as String,
        idade: (m['idade'] as num).toInt(),
        nivelAtividade: m['nivel_atividade'] as String? ?? 'sedentario',
        objetivo: m['objetivo'] as String? ?? 'manutencao',
        cintura: (m['cintura'] as num?)?.toDouble(),
        pescoco: (m['pescoco'] as num?)?.toDouble(),
        quadril: (m['quadril'] as num?)?.toDouble(),
        imc: (m['imc'] as num?)?.toDouble() ?? 0,
        percGordura: (m['perc_gordura'] as num?)?.toDouble() ?? 0,
        massaGorda: (m['massa_gorda'] as num?)?.toDouble() ?? 0,
        massaMagra: (m['massa_magra'] as num?)?.toDouble() ?? 0,
        massaMuscular: (m['massa_muscular'] as num?)?.toDouble() ?? 0,
        aguaCorporal: (m['agua_corporal'] as num?)?.toDouble() ?? 0,
        tmb: (m['tmb'] as num?)?.toDouble() ?? 0,
        tdee: (m['tdee'] as num?)?.toDouble() ?? 0,
        gorduraVisceral: (m['gordura_visceral'] as num?)?.toDouble() ?? 0,
        pesoIdeal: (m['peso_ideal'] as num?)?.toDouble() ?? 0,
        idadeMetabolica: (m['idade_metabolica'] as num?)?.toDouble() ?? 0,
        classificacao: m['classificacao'] as String? ?? '',
        fonteDados: m['fonte_dados'] as String? ?? 'manual',
        dispositivoBluetooth: m['dispositivo_bluetooth'] as String?,
      );
}
