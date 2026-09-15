import 'package:flutter/material.dart';
import '../utils/auth_service.dart';
import '../utils/theme.dart';
import 'register_screen.dart';
import 'home_screen.dart';
import '../utils/copyright_widget.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  bool _loading = false;
  String? _error;
  bool _obscure = true;

  Future<void> _login() async {
    setState(() { _loading = true; _error = null; });
    final user = await AuthService.login(_emailCtrl.text.trim(), _senhaCtrl.text);
    setState(() => _loading = false);
    if (!mounted) return;
    if (user == null) {
      setState(() => _error = 'E-mail ou senha inválidos.');
    } else {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => HomeScreen(user: user)));
    }
  }

  Future<void> _loginAsGuest() async {
    setState(() { _loading = true; _error = null; });
    final user = await AuthService.loginAsGuest();
    setState(() => _loading = false);
    if (!mounted) return;
    if (user == null) {
      setState(() => _error = 'Erro ao acessar como visitante.');
    } else {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => HomeScreen(user: user)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: const [ThemeToggleWidget()],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                const SizedBox(height: 32),
                // Logo / title
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: Icon(Icons.fitness_center, color: AppColors.primary, size: 48),
                ),
                const SizedBox(height: 20),
                Text('CaloriFit',
                    style: TextStyle(
                        color: AppColors.primary, fontSize: 32, fontWeight: FontWeight.bold)),
                Text('Controle sua saúde',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 14)),
                const SizedBox(height: 36),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Entrar',
                            style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 20,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 20),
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
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          style: TextStyle(color: AppColors.textMain),
                          decoration: InputDecoration(
                            hintText: 'Seu e-mail',
                            prefixIcon: Icon(Icons.email_outlined, color: AppColors.textMuted),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _senhaCtrl,
                          obscureText: _obscure,
                          style: TextStyle(color: AppColors.textMain),
                          decoration: InputDecoration(
                            hintText: 'Sua senha',
                            prefixIcon: Icon(Icons.lock_outline, color: AppColors.textMuted),
                            suffixIcon: IconButton(
                              icon: Icon(
                                  _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                  color: AppColors.textMuted),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          onSubmitted: (_) => _login(),
                        ),
                        const SizedBox(height: 20),
                        _loading
                            ? const Center(child: CircularProgressIndicator())
                            : ElevatedButton(
                                onPressed: _login,
                                child: const Text('Entrar'),
                              ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const RegisterScreen())),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textMuted,
                            side: BorderSide(color: AppColors.bgInput),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: const Text('Criar conta'),
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: _loginAsGuest,
                          icon: Icon(Icons.person_outline, color: AppColors.secondary),
                          label: Text(
                            'Entrar como Visitante',
                            style: TextStyle(
                              color: AppColors.secondary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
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
