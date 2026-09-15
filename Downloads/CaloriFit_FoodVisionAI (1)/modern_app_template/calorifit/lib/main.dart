import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:calorifit/firebase_options.dart';
import 'package:calorifit/routes/app_router.dart';
import 'package:calorifit/utils/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializa o Firebase com as opções geradas pelo FlutterFire CLI
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  await ThemeManager.loadSavedTheme();
  
  runApp(const ProviderScope(child: CaloriFitApp()));
}

class CaloriFitApp extends ConsumerWidget {
  const CaloriFitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, currentMode, _) {
        return MaterialApp.router(
          title: 'CaloriFit',
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: currentMode,
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          builder: (context, child) {
            AppColors.updateTheme(Theme.of(context).brightness);
            return child!;
          },
        );
      },
    );
  }
}
