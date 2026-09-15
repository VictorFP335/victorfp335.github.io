class ReceitaSaudavel {
  final int id;
  final String titulo;
  final String descricao;
  final int calorias;
  final int tempoPreparoMinutos;
  final List<String> ingredientes;
  final List<String> modoPreparo;
  final String icone;
  final String nivelDificuldade;
  final bool paraAprender;

  ReceitaSaudavel({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.calorias,
    required this.tempoPreparoMinutos,
    required this.ingredientes,
    required this.modoPreparo,
    required this.icone,
    this.nivelDificuldade = 'Fácil',
    this.paraAprender = false,
  });
}
