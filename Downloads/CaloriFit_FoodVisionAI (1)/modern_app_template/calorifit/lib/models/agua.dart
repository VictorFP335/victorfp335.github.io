class Agua {
  final String? id;
  final int quantidadeMl;
  final String data;
  final String userId;

  Agua({this.id, required this.quantidadeMl, required this.data, required this.userId});

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'quantidade_ml': quantidadeMl,
        'data': data,
        'user_id': userId,
      };

  static Agua fromMap(Map<String, dynamic> m, {String? id}) => Agua(
        id: id ?? (m['id'] as String?),
        quantidadeMl: m['quantidade_ml'] as int,
        data: m['data'] as String,
        userId: m['user_id'] as String,
      );
}
