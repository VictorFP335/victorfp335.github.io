import '../database/database_helper.dart';

class RecommendedMeal {
  final String descricao;
  final int caloriasMedias;

  RecommendedMeal({required this.descricao, required this.caloriasMedias});
}

class RecommendedExercise {
  final String nome;
  final double met;
  final String nivel;
  final String descricao;

  RecommendedExercise({
    required this.nome,
    required this.met,
    required this.nivel,
    required this.descricao,
  });
}

class RecommendationService {
  /// Obtém as 5 refeições mais frequentes do usuário.
  /// Se o histórico for vazio ou muito pequeno, retorna opções genéricas.
  static Future<List<RecommendedMeal>> getTopRecommendations(String userId) async {
    final db = DatabaseHelper.instance;
    final refeicoes = await db.getRefeicoesByUser(userId);

    if (refeicoes.isEmpty) {
      return _getGenericRecommendations();
    }

    // Contar frequência e acumular calorias para tirar média
    final Map<String, int> freq = {};
    final Map<String, int> sumCals = {};
    final Map<String, String> displayNames = {};

    for (final r in refeicoes) {
      final key = r.descricao.trim().toLowerCase();
      
      freq[key] = (freq[key] ?? 0) + 1;
      sumCals[key] = (sumCals[key] ?? 0) + r.calorias;
      if (!displayNames.containsKey(key)) {
        displayNames[key] = _capitalize(r.descricao.trim());
      }
    }

    // Transformar em lista e ordenar por frequência decrescente
    final sortedKeys = freq.keys.toList()
      ..sort((a, b) => freq[b]!.compareTo(freq[a]!));

    final List<RecommendedMeal> recommendations = [];
    for (int i = 0; i < sortedKeys.length && i < 5; i++) {
      final key = sortedKeys[i];
      final frequency = freq[key]!;
      final averageCalories = (sumCals[key]! / frequency).round();
      
      recommendations.add(RecommendedMeal(
        descricao: displayNames[key]!,
        caloriasMedias: averageCalories,
      ));
    }

    // Se achou poucas, complementa com genéricas
    if (recommendations.length < 3) {
      final generic = _getGenericRecommendations();
      for (final g in generic) {
        if (!recommendations.any((r) => r.descricao.toLowerCase() == g.descricao.toLowerCase())) {
          recommendations.add(g);
        }
        if (recommendations.length >= 5) break;
      }
    }

    return recommendations;
  }

  static List<RecommendedMeal> _getGenericRecommendations() {
    return [
      RecommendedMeal(descricao: 'Arroz, Feijão e Frango', caloriasMedias: 450),
      RecommendedMeal(descricao: 'Ovo Cozido com Aveia', caloriasMedias: 250),
      RecommendedMeal(descricao: 'Vitamina de Banana', caloriasMedias: 200),
      RecommendedMeal(descricao: 'Salada Completa', caloriasMedias: 150),
      RecommendedMeal(descricao: 'Sanduíche Natural', caloriasMedias: 300),
    ];
  }

  static String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  static List<RecommendedExercise> getExerciseRecommendations(int idade) {
    if (idade >= 60) {
      return [
        RecommendedExercise(
          nome: 'Caminhada Leve',
          met: 3.0,
          nivel: 'Leve',
          descricao: 'Ideal para articulações e saúde cardiovascular. (MET: 3.0)',
        ),
        RecommendedExercise(
          nome: 'Alongamento',
          met: 2.5,
          nivel: 'Muito Leve',
          descricao: 'Melhora a flexibilidade e reduz o risco de lesões. (MET: 2.5)',
        ),
        RecommendedExercise(
          nome: 'Hidroginástica',
          met: 4.0,
          nivel: 'Leve a Moderado',
          descricao: 'Baixo impacto, excelente para fortalecimento. (MET: 4.0)',
        ),
        RecommendedExercise(
          nome: 'Yoga',
          met: 2.5,
          nivel: 'Leve',
          descricao: 'Ajuda no equilíbrio, postura e relaxamento mental. (MET: 2.5)',
        ),
        RecommendedExercise(
          nome: 'Pilates',
          met: 3.0,
          nivel: 'Leve a Moderado',
          descricao: 'Foco no fortalecimento do centro do corpo e postura. (MET: 3.0)',
        ),
      ];
    } else {
      return [
        RecommendedExercise(
          nome: 'Corrida',
          met: 9.8,
          nivel: 'Intenso',
          descricao: 'Ótimo para queima calórica e resistência. (MET: 9.8)',
        ),
        RecommendedExercise(
          nome: 'Musculação',
          met: 4.5,
          nivel: 'Moderado a Intenso',
          descricao: 'Aumento de massa magra e fortalecimento geral. (MET: 4.5)',
        ),
        RecommendedExercise(
          nome: 'Bicicleta',
          met: 7.5,
          nivel: 'Moderado',
          descricao: 'Excelente exercício cardiovascular e para as pernas. (MET: 7.5)',
        ),
        RecommendedExercise(
          nome: 'Natação',
          met: 7.0,
          nivel: 'Moderado a Intenso',
          descricao: 'Trabalha o corpo todo com baixo impacto articular. (MET: 7.0)',
        ),
        RecommendedExercise(
          nome: 'Pular Corda',
          met: 11.0,
          nivel: 'Muito Intenso',
          descricao: 'Alta queima calórica e melhora da coordenação motora. (MET: 11.0)',
        ),
      ];
    }
  }
}
