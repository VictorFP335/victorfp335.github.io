class MockData {
  static final List<Map<String, dynamic>> pessoas = [
    {
      'id': '1',
      'nome': 'Ana Silva',
      'nivel': 'Avançado',
      'esportes': ['Corrida', 'Ciclismo'],
      'objetivos': 'Completar maratona',
      'status': 'Enviar', // 'Enviar', 'Enviado', 'Conectado'
    },
    {
      'id': '2',
      'nome': 'Carlos Eduardo',
      'nivel': 'Intermediário',
      'esportes': ['Caminhada', 'Academia'],
      'objetivos': 'Perda de peso',
      'status': 'Enviar',
    },
    {
      'id': '3',
      'nome': 'Mariana Costa',
      'nivel': 'Iniciante',
      'esportes': ['Caminhada', 'Trilhas'],
      'objetivos': 'Melhorar saúde',
      'status': 'Conectado',
    },
    {
      'id': '4',
      'nome': 'Roberto Lima',
      'nivel': 'Avançado',
      'esportes': ['Ciclismo', 'Esportes em grupo'],
      'objetivos': 'Ganhar resistência',
      'status': 'Enviar',
    },
  ];

  static final List<Map<String, dynamic>> desafios = [
    {
      'titulo': 'Caminhar 100 km em equipe',
      'participantes': 12,
      'progresso': 45.0, // km
      'meta': 100.0,
      'restante': 55.0,
    },
    {
      'titulo': 'Queimar 20.000 calorias',
      'participantes': 8,
      'progresso': 12500.0,
      'meta': 20000.0,
      'restante': 7500.0,
    },
    {
      'titulo': 'Pedalar 500 km',
      'participantes': 5,
      'progresso': 210.0,
      'meta': 500.0,
      'restante': 290.0,
    },
  ];

  static final List<Map<String, dynamic>> eventos = [
    {
      'titulo': 'Caminhada do fim de semana',
      'data': 'Sábado, 08:00',
      'local': 'Parque Ibirapuera',
      'inscritos': 24,
    },
    {
      'titulo': 'Pedal em grupo',
      'data': 'Domingo, 07:00',
      'local': 'Ciclofaixa Principal',
      'inscritos': 15,
    },
    {
      'titulo': 'Corrida Comunitária 5k',
      'data': 'Próximo Sábado, 16:00',
      'local': 'Praça Central',
      'inscritos': 42,
    },
  ];

  static final List<Map<String, dynamic>> conquistas = [
    {
      'titulo': 'Primeira caminhada',
      'icone': '🏅',
      'desbloqueado': true,
    },
    {
      'titulo': '10 km concluídos',
      'icone': '🏃',
      'desbloqueado': true,
    },
    {
      'titulo': '100 km pedalados',
      'icone': '🚴',
      'desbloqueado': false,
    },
    {
      'titulo': '7 dias consecutivos ativos',
      'icone': '🔥',
      'desbloqueado': true,
    },
    {
      'titulo': 'Mestre da consistência',
      'icone': '👑',
      'desbloqueado': false,
    },
  ];
}
