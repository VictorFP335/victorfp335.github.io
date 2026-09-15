import 'package:flutter/material.dart';
import '../utils/auth_service.dart';
import '../utils/theme.dart';
import 'home_screen.dart';
import '../utils/copyright_widget.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nomeCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  final _idadeCtrl = TextEditingController();
  final _pesoCtrl = TextEditingController();
  final _alturaCtrl = TextEditingController();
  final _anotacoesCtrl = TextEditingController();
  String _sexo = 'M';
  String _objetivo = 'Emagrecer';
  bool _loading = false;
  String? _error;
  bool _obscure = true;

  final List<String> _objetivos = [
    'Emagrecer',
    'Ganhar Massa Muscular',
    'Manter o Peso',
    'Bem-estar e Saúde',
  ];

  Future<void> _register() async {
    setState(() { _loading = true; _error = null; });
    final user = await AuthService.register(
      email: _emailCtrl.text.trim(),
      senha: _senhaCtrl.text,
      nome: _nomeCtrl.text.trim(),
      idade: int.tryParse(_idadeCtrl.text) ?? 0,
      peso: double.tryParse(_pesoCtrl.text.replaceAll(',', '.')) ?? 0,
      altura: double.tryParse(_alturaCtrl.text.replaceAll(',', '.')) ?? 0,
      sexo: _sexo,
      objetivo: _objetivo,
      anotacoes: _anotacoesCtrl.text.trim(),
    );
    setState(() => _loading = false);
    if (!mounted) return;
    if (user == null) {
      setState(() => _error = 'E-mail já cadastrado.');
    } else {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => HomeScreen(user: user)));
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 14),
        child: Text(text,
            style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Criar Conta'),
        leading: BackButton(color: AppColors.textMuted),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null)
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
                        ),
                        child: Text(_error!,
                            style: TextStyle(color: AppColors.danger)),
                      ),
                    _label('Nome completo'),
                    TextField(
                      controller: _nomeCtrl,
                      style: TextStyle(color: AppColors.textMain),
                      decoration: const InputDecoration(hintText: 'Seu nome'),
                    ),
                    _label('E-mail'),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: TextStyle(color: AppColors.textMain),
                      decoration: const InputDecoration(hintText: 'seu@email.com'),
                    ),
                    _label('Senha'),
                    TextField(
                      controller: _senhaCtrl,
                      obscureText: _obscure,
                      style: TextStyle(color: AppColors.textMain),
                      decoration: InputDecoration(
                        hintText: 'Mínimo 6 caracteres',
                        suffixIcon: IconButton(
                          icon: Icon(
                              _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: AppColors.textMuted),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Idade'),
                              TextField(
                                controller: _idadeCtrl,
                                keyboardType: TextInputType.number,
                                style: TextStyle(color: AppColors.textMain),
                                decoration: const InputDecoration(hintText: 'Anos'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Sexo'),
                              DropdownButtonFormField<String>(
                                initialValue: _sexo,
                                dropdownColor: AppColors.bgInput,
                                style: TextStyle(color: AppColors.textMain),
                                decoration: const InputDecoration(),
                                items: const [
                                  DropdownMenuItem(value: 'M', child: Text('Masculino')),
                                  DropdownMenuItem(value: 'F', child: Text('Feminino')),
                                ],
                                onChanged: (v) => setState(() => _sexo = v!),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Peso (kg)'),
                              TextField(
                                controller: _pesoCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: TextStyle(color: AppColors.textMain),
                                decoration: const InputDecoration(hintText: 'Ex: 75.0'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Altura (cm)'),
                              TextField(
                                controller: _alturaCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                style: TextStyle(color: AppColors.textMain),
                                decoration: const InputDecoration(hintText: 'Ex: 175'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    _label('Objetivo'),
                    DropdownButtonFormField<String>(
                      initialValue: _objetivo,
                      dropdownColor: AppColors.bgInput,
                      style: TextStyle(color: AppColors.textMain),
                      decoration: const InputDecoration(),
                      items: _objetivos
                          .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                          .toList(),
                      onChanged: (v) => setState(() => _objetivo = v!),
                    ),
                    _label('Propósito / Anotações (opcional)'),
                    TextField(
                      controller: _anotacoesCtrl,
                      maxLines: 3,
                      style: TextStyle(color: AppColors.textMain),
                      decoration: const InputDecoration(
                          hintText: 'Conte-nos sua motivação...'),
                    ),
                    const SizedBox(height: 24),
                    _loading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            onPressed: _register,
                            child: const Text('Cadastrar'),
                          ),
                  ],
                ),
              ),
            ),
            const CopyrightWidget(),
          ],
        ),
      ),
    ),
      ),
    );
  }
}
