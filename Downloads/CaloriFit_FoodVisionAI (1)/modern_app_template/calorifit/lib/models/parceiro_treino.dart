class ParceiroTreino {
  final String id;
  final String nome;
  final double distanciaKm;
  final List<String> esportesFavoritos;
  final String fotoUrl;

  ParceiroTreino({
    required this.id,
    required this.nome,
    required this.distanciaKm,
    required this.esportesFavoritos,
    required this.fotoUrl,
  });
}

// Mock service para simular parceiros
class ParceiroTreinoService {
  static Future<List<ParceiroTreino>> buscarParceirosProximos() async {
    // Simula atraso de rede
    await Future.delayed(const Duration(seconds: 2));

    return [
      ParceiroTreino(
        id: '1',
        nome: 'João Silva',
        distanciaKm: 1.2,
        esportesFavoritos: ['Corrida', 'Bicicleta'],
        fotoUrl: 'https://i.pravatar.cc/150?img=11',
      ),
      ParceiroTreino(
        id: '2',
        nome: 'Mariana Costa',
        distanciaKm: 2.5,
        esportesFavoritos: ['Musculação', 'Dança'],
        fotoUrl: 'https://i.pravatar.cc/150?img=5',
      ),
      ParceiroTreino(
        id: '3',
        nome: 'Pedro Santos',
        distanciaKm: 3.1,
        esportesFavoritos: ['Natação', 'Corrida'],
        fotoUrl: 'https://i.pravatar.cc/150?img=12',
      ),
      ParceiroTreino(
        id: '4',
        nome: 'Ana Lima',
        distanciaKm: 4.8,
        esportesFavoritos: ['Futebol', 'Musculação'],
        fotoUrl: 'https://i.pravatar.cc/150?img=9',
      ),
    ];
  }
}
