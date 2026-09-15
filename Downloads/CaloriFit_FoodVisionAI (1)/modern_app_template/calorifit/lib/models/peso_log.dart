class PesoLog {
  final String? id;
  final double valor;
  final String data;
  final String dataCrua;
  final String userId;

  PesoLog({
    this.id,
    required this.valor,
    required this.data,
    required this.dataCrua,
    required this.userId,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'valor': valor,
        'data': data,
        'data_crua': dataCrua,
        'user_id': userId,
      };

  static PesoLog fromMap(Map<String, dynamic> m, {String? id}) => PesoLog(
        id: id ?? (m['id'] as String?),
        valor: (m['valor'] as num).toDouble(),
        data: m['data'] as String,
        dataCrua: m['data_crua'] as String,
        userId: m['user_id'] as String,
      );
}
