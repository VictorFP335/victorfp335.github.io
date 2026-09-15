import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/user.dart';
import '../screens/social_beta_screen.dart';
import '../screens/gamificacao_screen.dart';
import '../screens/dispositivos_fitness_screen.dart';
import '../screens/apps_parceiros_screen.dart';
import '../screens/composicao_corporal_screen.dart';
import '../screens/food_vision_screen.dart';
import '../screens/home_screen.dart';

// Dummy user para testes iniciais de integração
final dummyUser = User(id: '1', nome: 'Test User', email: 'test@example.com', passwordHash: '123', idade: 25, peso: 70.0, altura: 175.0, sexo: 'M');

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => HomeScreen(user: dummyUser),
      ),
      GoRoute(
        path: '/social',
        builder: (context, state) => const SocialBetaScreen(),
      ),
      GoRoute(
        path: '/gamificacao',
        builder: (context, state) => const GamificacaoScreen(),
      ),
      GoRoute(
        path: '/dispositivos',
        builder: (context, state) => const DispositivosFitnessScreen(),
      ),
      GoRoute(
        path: '/parceiros',
        builder: (context, state) => const AppsParceirosScreen(),
      ),
      GoRoute(
        path: '/composicao',
        builder: (context, state) => ComposicaoCorporalScreen(user: dummyUser),
      ),
      GoRoute(
        path: '/foodvision',
        builder: (context, state) => FoodVisionScreen(user: dummyUser),
      ),
    ],
  );
});
