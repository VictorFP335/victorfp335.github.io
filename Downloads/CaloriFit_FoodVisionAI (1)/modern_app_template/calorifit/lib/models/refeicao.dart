class Refeicao {
  final String? id;
  final String descricao;
  final int calorias;
  final String data;
  final String userId;
  final double proteinas;
  final double carboidratos;
  final double lipidios;
  final double fibras;
  final double acucares;
  final double sodio;
  final String categoria;

  Refeicao({
    this.id,
    required this.descricao,
    required this.calorias,
    required this.data,
    required this.userId,
    this.proteinas = 0.0,
    this.carboidratos = 0.0,
    this.lipidios = 0.0,
    this.fibras = 0.0,
    this.acucares = 0.0,
    this.sodio = 0.0,
    this.categoria = 'Outros',
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'descricao': descricao,
        'calorias': calorias,
        'data': data,
        'user_id': userId,
        'proteinas': proteinas,
        'carboidratos': carboidratos,
        'lipidios': lipidios,
        'fibras': fibras,
        'acucares': acucares,
        'sodio': sodio,
        'categoria': categoria,
      };

  static Refeicao fromMap(Map<String, dynamic> m, {String? id}) => Refeicao(
        id: id ?? (m['id'] as String?),
        descricao: m['descricao'] as String,
        calorias: m['calorias'] as int,
        data: m['data'] as String,
        userId: m['user_id'] as String,
        proteinas: (m['proteinas'] as num?)?.toDouble() ?? 0.0,
        carboidratos: (m['carboidratos'] as num?)?.toDouble() ?? 0.0,
        lipidios: (m['lipidios'] as num?)?.toDouble() ?? 0.0,
        fibras: (m['fibras'] as num?)?.toDouble() ?? 0.0,
        acucares: (m['acucares'] as num?)?.toDouble() ?? 0.0,
        sodio: (m['sodio'] as num?)?.toDouble() ?? 0.0,
        categoria: m['categoria'] as String? ?? 'Outros',
      );
}
