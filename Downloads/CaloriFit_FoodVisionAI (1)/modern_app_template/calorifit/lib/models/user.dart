class User {
  final String? id;
  final String email;
  final String passwordHash;
  final String nome;
  final int idade;
  double peso;
  double altura;
  final String sexo;
  final String? objetivo;
  final String? anotacoes;

  User({
    this.id,
    required this.email,
    required this.passwordHash,
    required this.nome,
    required this.idade,
    required this.peso,
    required this.altura,
    required this.sexo,
    this.objetivo,
    this.anotacoes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'email': email,
        'password_hash': passwordHash,
        'nome': nome,
        'idade': idade,
        'peso': peso,
        'altura': altura,
        'sexo': sexo,
        'objetivo': objetivo,
        'anotacoes': anotacoes,
      };

  factory User.fromMap(Map<String, dynamic> m, {String? id}) => User(
        id: id ?? (m['id'] as String?),
        email: m['email'] as String,
        passwordHash: m['password_hash'] as String,
        nome: m['nome'] as String,
        idade: m['idade'] as int,
        peso: (m['peso'] as num).toDouble(),
        altura: (m['altura'] as num).toDouble(),
        sexo: m['sexo'] as String,
        objetivo: m['objetivo'] as String?,
        anotacoes: m['anotacoes'] as String?,
      );

  // Harris-Benedict BMR
  double calcularBMR() {
    if (sexo.toUpperCase() == 'M') {
      return 88.362 + (13.397 * peso) + (4.799 * altura) - (5.677 * idade);
    } else {
      return 447.593 + (9.247 * peso) + (3.098 * altura) - (4.330 * idade);
    }
  }

  int calcularMetaAgua() {
    if (idade < 18) return (peso * 40).toInt();
    if (idade <= 55) return (peso * 35).toInt();
    if (idade <= 65) return (peso * 30).toInt();
    return (peso * 25).toInt();
  }

  User copyWith({double? peso}) => User(
        id: id,
        email: email,
        passwordHash: passwordHash,
        nome: nome,
        idade: idade,
        peso: peso ?? this.peso,
        altura: altura,
        sexo: sexo,
        objetivo: objetivo,
        anotacoes: anotacoes,
      );
}
