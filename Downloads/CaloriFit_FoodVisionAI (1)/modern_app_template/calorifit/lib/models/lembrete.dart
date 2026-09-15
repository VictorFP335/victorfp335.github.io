class Lembrete {
  final String? id;
  final String texto;
  bool concluido;
  final String userId;

  Lembrete({this.id, required this.texto, this.concluido = false, required this.userId});

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'texto': texto,
        'concluido': concluido,
        'user_id': userId,
      };

  static Lembrete fromMap(Map<String, dynamic> m, {String? id}) => Lembrete(
        id: id ?? (m['id'] as String?),
        texto: m['texto'] as String,
        concluido: m['concluido'] is int ? (m['concluido'] as int) == 1 : (m['concluido'] as bool? ?? false),
        userId: m['user_id'] as String,
      );
}
