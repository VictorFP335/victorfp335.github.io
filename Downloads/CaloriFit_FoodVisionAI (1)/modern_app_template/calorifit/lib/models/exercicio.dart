class Exercicio {
  final String? id;
  final String nome;
  final int calorias;
  final String data;
  final String userId;

  Exercicio({
    this.id,
    required this.nome,
    required this.calorias,
    required this.data,
    required this.userId,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'nome': nome,
        'calorias': calorias,
        'data': data,
        'user_id': userId,
      };

  static Exercicio fromMap(Map<String, dynamic> m, {String? id}) => Exercicio(
        id: id ?? (m['id'] as String?),
        nome: m['nome'] as String,
        calorias: m['calorias'] as int,
        data: m['data'] as String,
        userId: m['user_id'] as String,
      );
}
