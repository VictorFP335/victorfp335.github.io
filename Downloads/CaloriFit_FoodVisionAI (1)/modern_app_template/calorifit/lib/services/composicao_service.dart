import 'dart:math';
import 'package:flutter/material.dart';
import '../models/composicao_corporal.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  CONSTANTES DE REFERÊNCIA (ACE / WHO / ACSM)
// ─────────────────────────────────────────────────────────────────────────────

/// % gordura: [baixo, essencial, atletico, fitness, aceitavel, obesidade]
const _bfMale = [2.0, 6.0, 14.0, 18.0, 25.0, 32.0];
const _bfFemale = [10.0, 14.0, 21.0, 25.0, 32.0, 39.0];

/// Fatores de atividade (TDEE = TMB × fator)
const _fatoresAtividade = {
  'sedentario': 1.2,
  'levemente_ativo': 1.375,
  'moderadamente_ativo': 1.55,
  'muito_ativo': 1.725,
  'extremamente_ativo': 1.9,
};

// ─────────────────────────────────────────────────────────────────────────────
//  SERVIÇO PRINCIPAL
// ─────────────────────────────────────────────────────────────────────────────

class ComposicaoService {
  static final ComposicaoService instance = ComposicaoService._();
  ComposicaoService._();

  // ── 1. CÁLCULO COMPLETO ──────────────────────────────────────────────────

  /// Recebe um [ComposicaoCorporal] com apenas os dados de entrada preenchidos
  /// e retorna um novo objeto com todos os 12 resultados calculados.
  ComposicaoCorporal calcular(ComposicaoCorporal input) {
    final alturaM = input.altura / 100.0;
    final peso = input.peso;
    final isMale = input.sexo.toUpperCase() == 'M';

    // 1. IMC
    final imc = peso / (alturaM * alturaM);

    // 2. % Gordura — fórmula Navy (quando há medidas) ou Deurenberg (fallback)
    final double percGordura = _calcPercGordura(input, isMale, imc);

    // 3. Massas
    final massaGorda = peso * percGordura / 100.0;
    final massaMagra = peso - massaGorda;

    // 4. Massa muscular estimada (≈ 83–86 % da massa magra, menos ossos/órgãos)
    final massaMuscular = massaMagra * (isMale ? 0.84 : 0.80);

    // 5. Água corporal % (Watson simplificado)
    final aguaCorporal = isMale
        ? 60.0 - (percGordura * 0.5)
        : 54.0 - (percGordura * 0.45);

    // 6. TMB — Mifflin-St Jeor
    final tmb = isMale
        ? (10 * peso) + (6.25 * input.altura) - (5 * input.idade) + 5
        : (10 * peso) + (6.25 * input.altura) - (5 * input.idade) - 161;

    // 7. TDEE
    final fator = _fatoresAtividade[input.nivelAtividade] ?? 1.2;
    final tdee = tmb * fator;

    // 8. Gordura Visceral (escala 1–20)
    final gorduraVisceral = _calcGorduraVisceral(
      isMale: isMale,
      cintura: input.cintura,
      idade: input.idade,
      imc: imc,
    );

    // 9. Peso Ideal — Devine (adultos ≥ 152 cm)
    final pesoIdeal = _calcPesoIdeal(isMale, input.altura);

    // 10. Idade Metabólica
    final idadeMetabolica = _calcIdadeMetabolica(tmb, isMale);

    // 11. Classificação
    final classificacao = _classificar(percGordura, isMale, input.idade, imc);

    return ComposicaoCorporal(
      id: input.id,
      userId: input.userId,
      dataCrua: input.dataCrua,
      peso: peso,
      altura: input.altura,
      sexo: input.sexo,
      idade: input.idade,
      nivelAtividade: input.nivelAtividade,
      objetivo: input.objetivo,
      cintura: input.cintura,
      pescoco: input.pescoco,
      quadril: input.quadril,
      imc: _round2(imc),
      percGordura: _round2(percGordura.clamp(3.0, 60.0)),
      massaGorda: _round2(massaGorda),
      massaMagra: _round2(massaMagra),
      massaMuscular: _round2(massaMuscular),
      aguaCorporal: _round2(aguaCorporal.clamp(20.0, 80.0)),
      tmb: _round2(tmb),
      tdee: _round2(tdee),
      gorduraVisceral: _round2(gorduraVisceral.clamp(1.0, 20.0)),
      pesoIdeal: _round2(pesoIdeal),
      idadeMetabolica: _round2(idadeMetabolica),
      classificacao: classificacao,
      fonteDados: input.fonteDados,
      dispositivoBluetooth: input.dispositivoBluetooth,
    );
  }

  // ── 2. % GORDURA ─────────────────────────────────────────────────────────

  double _calcPercGordura(
      ComposicaoCorporal input, bool isMale, double imc) {
    final c = input.cintura;
    final p = input.pescoco;
    final q = input.quadril;
    final h = input.altura;

    // Tenta fórmula Navy (US Navy Body Fat Formula)
    if (c != null && p != null) {
      try {
        if (isMale) {
          // Homem: 495 / (1.0324 - 0.19077·log10(cintura - pescoço) + 0.15456·log10(altura)) - 450
          final val = c - p;
          if (val > 0) {
            final bf = 495 /
                    (1.0324 -
                        0.19077 * log(val) / ln10 +
                        0.15456 * log(h) / ln10) -
                450;
            if (bf > 0 && bf < 65) return bf;
          }
        } else if (q != null) {
          // Mulher: 495 / (1.29579 - 0.35004·log10(cintura + quadril - pescoço) + 0.22100·log10(altura)) - 450
          final val = c + q - p;
          if (val > 0) {
            final bf = 495 /
                    (1.29579 -
                        0.35004 * log(val) / ln10 +
                        0.22100 * log(h) / ln10) -
                450;
            if (bf > 0 && bf < 65) return bf;
          }
        }
      } catch (_) {}
    }

    // Fallback: Deurenberg (estimativa por IMC)
    // % gordura = 1.2 × IMC + 0.23 × idade - 10.8 × sexo - 5.4
    // sexo: 1 = masculino, 0 = feminino
    final sexoFator = isMale ? 1.0 : 0.0;
    return (1.2 * imc + 0.23 * input.idade - 10.8 * sexoFator - 5.4)
        .clamp(3.0, 60.0);
  }

  // ── 3. GORDURA VISCERAL ───────────────────────────────────────────────────

  double _calcGorduraVisceral({
    required bool isMale,
    required double? cintura,
    required int idade,
    required double imc,
  }) {
    // Estimativa baseada em cintura (se disponível) ou IMC + idade
    double base;
    if (cintura != null) {
      // Homem limite: 94 cm / Mulher: 80 cm
      final limite = isMale ? 94.0 : 80.0;
      base = (cintura / limite) * 8.0;
    } else {
      base = (imc / 25.0) * 7.0;
    }

    // Ajuste por idade
    final ajusteIdade = (idade - 30) / 30.0;
    return (base + ajusteIdade).clamp(1.0, 20.0);
  }

  // ── 4. PESO IDEAL ─────────────────────────────────────────────────────────

  double _calcPesoIdeal(bool isMale, double alturaCm) {
    // Fórmula de Devine
    final alturaPolegadas = (alturaCm - 152.4) / 2.54;
    if (isMale) {
      return 50.0 + 2.3 * alturaPolegadas.clamp(0, double.infinity);
    } else {
      return 45.5 + 2.3 * alturaPolegadas.clamp(0, double.infinity);
    }
  }

  // ── 5. IDADE METABÓLICA ───────────────────────────────────────────────────

  double _calcIdadeMetabolica(double tmb, bool isMale) {
    // TMB média por faixa etária (Mifflin p/ 70 kg / 170 cm)
    final referenceTMB = isMale
        ? [1750.0, 1680.0, 1600.0, 1520.0, 1440.0] // 20,30,40,50,60+
        : [1500.0, 1440.0, 1370.0, 1300.0, 1230.0];

    final ages = [20.0, 30.0, 40.0, 50.0, 60.0];
    for (int i = 0; i < referenceTMB.length - 1; i++) {
      if (tmb >= referenceTMB[i + 1]) {
        // Interpolação linear entre faixas
        final frac = (referenceTMB[i] - tmb) /
            (referenceTMB[i] - referenceTMB[i + 1]);
        return ages[i] + frac * 10;
      }
    }
    return 65.0;
  }

  // ── 6. CLASSIFICAÇÃO ─────────────────────────────────────────────────────

  String _classificar(
      double percGordura, bool isMale, int idade, double imc) {
    final ranges = isMale ? _bfMale : _bfFemale;

    if (percGordura < ranges[0]) return 'Abaixo do mínimo';
    if (percGordura < ranges[1]) return 'Essencial';
    if (percGordura < ranges[2]) return 'Atlético';
    if (percGordura < ranges[3]) return 'Fitness';
    if (percGordura < ranges[4]) return 'Saudável';
    if (percGordura < ranges[5]) return 'Excesso de Gordura';
    return 'Obesidade';
  }

  // ── 7. STATUS DE COR ─────────────────────────────────────────────────────

  /// Retorna a cor semafórica para cada métrica.
  Color statusCor(String metrica, double valor, String sexo, int idade) {
    final isMale = sexo.toUpperCase() == 'M';
    switch (metrica) {
      case 'imc':
        if (valor < 18.5 || valor >= 30) return const Color(0xFFEF4444);
        if (valor >= 25) return const Color(0xFFF59E0B);
        return const Color(0xFF10B981);

      case 'percGordura':
        final ranges = isMale ? _bfMale : _bfFemale;
        if (valor < ranges[0] || valor >= ranges[5]) {
          return const Color(0xFFEF4444);
        }
        if (valor >= ranges[4]) return const Color(0xFFF59E0B);
        return const Color(0xFF10B981);

      case 'gorduraVisceral':
        if (valor <= 9) return const Color(0xFF10B981);
        if (valor <= 14) return const Color(0xFFF59E0B);
        return const Color(0xFFEF4444);

      case 'aguaCorporal':
        if (isMale) {
          if (valor >= 50 && valor <= 65) return const Color(0xFF10B981);
          if (valor >= 45) return const Color(0xFFF59E0B);
        } else {
          if (valor >= 45 && valor <= 60) return const Color(0xFF10B981);
          if (valor >= 40) return const Color(0xFFF59E0B);
        }
        return const Color(0xFFEF4444);

      default:
        return const Color(0xFF38BDF8);
    }
  }

  // ── 8. INSIGHTS AUTOMÁTICOS ───────────────────────────────────────────────

  /// Gera frases comparando a última medição com histórico anterior.
  List<String> gerarInsights(List<ComposicaoCorporal> historico) {
    if (historico.isEmpty) return [];
    final insights = <String>[];
    final ultima = historico.last;

    final sorted = List<ComposicaoCorporal>.from(historico)
      ..sort((a, b) => a.dataCrua.compareTo(b.dataCrua));

    final agora = DateTime.tryParse(ultima.dataCrua) ?? DateTime.now();

    for (final diasAtras in [30, 60, 90]) {
      final limite = agora.subtract(Duration(days: diasAtras));
      // Pega a medição mais próxima (mas anterior) ao limite
      ComposicaoCorporal? ref;
      for (final m in sorted.reversed) {
        final dt = DateTime.tryParse(m.dataCrua);
        if (dt != null && dt.isBefore(limite)) {
          ref = m;
          break;
        }
      }
      if (ref == null) continue;
      final label = diasAtras == 30
          ? 'no último mês'
          : 'nos últimos $diasAtras dias';

      // Gordura
      final deltaGordura = ultima.massaGorda - ref.massaGorda;
      if (deltaGordura < -0.2) {
        insights.add(
            'Você reduziu ${(-deltaGordura).toStringAsFixed(1)} kg de gordura corporal $label. 🎉');
      } else if (deltaGordura > 0.5) {
        insights.add(
            'Sua gordura corporal aumentou ${deltaGordura.toStringAsFixed(1)} kg $label.');
      }

      // Músculo
      final deltaMuscular = ultima.massaMuscular - ref.massaMuscular;
      if (deltaMuscular > 0.3) {
        insights.add(
            'Sua massa muscular aumentou ${deltaMuscular.toStringAsFixed(1)} kg $label. 💪');
      } else if (deltaMuscular < -0.5) {
        insights.add(
            'Sua massa muscular reduziu ${(-deltaMuscular).toStringAsFixed(1)} kg $label.');
      }

      // Peso
      final deltaPeso = ultima.peso - ref.peso;
      if (deltaPeso.abs() > 0.4) {
        final dir = deltaPeso < 0 ? 'perdeu' : 'ganhou';
        insights.add(
            'Você $dir ${deltaPeso.abs().toStringAsFixed(1)} kg $label.');
      }

      break; // usa apenas o período mais curto disponível
    }

    // Insights de status
    final isMale = ultima.sexo.toUpperCase() == 'M';
    final ranges = isMale ? _bfMale : _bfFemale;
    if (ultima.percGordura >= ranges[2] && ultima.percGordura < ranges[4]) {
      insights.add(
          'Seu percentual de gordura está dentro da faixa saudável. ✅');
    }

    if (ultima.gorduraVisceral <= 9) {
      insights.add('Sua gordura visceral está em nível seguro. ✅');
    } else if (ultima.gorduraVisceral >= 15) {
      insights.add(
          'Atenção: gordura visceral elevada. Consulte um profissional. ⚠️');
    }

    if (insights.isEmpty) {
      insights.add('Continue registrando suas medições para ver sua evolução!');
    }

    return insights;
  }

  // ── HELPERS ───────────────────────────────────────────────────────────────

  double _round2(double v) => (v * 100).roundToDouble() / 100;

  static const double ln10 = 2.302585092994046;

  /// Descrição legível do nível de atividade
  static String descricaoAtividade(String nivel) {
    const map = {
      'sedentario': 'Sedentário',
      'levemente_ativo': 'Levemente Ativo',
      'moderadamente_ativo': 'Moderadamente Ativo',
      'muito_ativo': 'Muito Ativo',
      'extremamente_ativo': 'Extremamente Ativo',
    };
    return map[nivel] ?? nivel;
  }

  /// Descrição legível do objetivo
  static String descricaoObjetivo(String objetivo) {
    const map = {
      'emagrecimento': 'Emagrecimento',
      'manutencao': 'Manutenção',
      'ganho_massa': 'Ganho de Massa',
    };
    return map[objetivo] ?? objetivo;
  }

  /// Faixas de referência de % gordura por sexo
  static Map<String, double> faixasGordura(String sexo) {
    final isMale = sexo.toUpperCase() == 'M';
    final ranges = isMale ? _bfMale : _bfFemale;
    return {
      'essencial': ranges[1],
      'atletico': ranges[2],
      'fitness': ranges[3],
      'saudavel': ranges[4],
      'obesidade': ranges[5],
    };
  }
}
