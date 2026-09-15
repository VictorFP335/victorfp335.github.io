import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppColors {
  static Color bgMain = const Color(0xFF0F172A);
  static Color bgCard = const Color(0xFF1E293B);
  static Color bgInput = const Color(0xFF334155);
  static Color textMain = const Color(0xFFF8FAFC);
  static Color textMuted = const Color(0xFF94A3B8);
  static Color primary = const Color(0xFF38BDF8);
  static Color secondary = const Color(0xFF8B5CF6);
  static Color success = const Color(0xFF10B981);
  static Color danger = const Color(0xFFEF4444);
  static Color warning = const Color(0xFFF59E0B);

  static void updateTheme(Brightness brightness) {
    if (brightness == Brightness.light) {
      bgMain = const Color(0xFFF1F5F9);
      bgCard = const Color(0xFFFFFFFF);
      bgInput = const Color(0xFFDDE3ED);
      textMain = const Color(0xFF0F172A);
      textMuted = const Color(0xFF475569);
      primary = const Color(0xFF0369A1);
      secondary = const Color(0xFF6D28D9);
      success = const Color(0xFF047857);
      danger = const Color(0xFFB91C1C);
      warning = const Color(0xFFB45309);
    } else {
      bgMain = const Color(0xFF0F172A);
      bgCard = const Color(0xFF1E293B);
      bgInput = const Color(0xFF334155);
      textMain = const Color(0xFFF8FAFC);
      textMuted = const Color(0xFF94A3B8);
      primary = const Color(0xFF38BDF8);
      secondary = const Color(0xFF8B5CF6);
      success = const Color(0xFF10B981);
      danger = const Color(0xFFEF4444);
      warning = const Color(0xFFF59E0B);
    }
  }
}

ThemeData buildLightTheme() {
  return ThemeData(
    scaffoldBackgroundColor: const Color(0xFFF1F5F9),
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      surface: Color(0xFFFFFFFF),
      primary: Color(0xFF0369A1),
      secondary: Color(0xFF6D28D9),
      error: Color(0xFFB91C1C),
    ),
    fontFamily: 'sans-serif',
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFFFFFFF),
      foregroundColor: Color(0xFF0F172A),
      elevation: 2,
      iconTheme: IconThemeData(color: Color(0xFF475569)),
      titleTextStyle: TextStyle(
        color: Color(0xFF0369A1),
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
    ),
    cardTheme: const CardThemeData(
      color: Color(0xFFFFFFFF),
      elevation: 2,
      margin: EdgeInsets.only(bottom: 16),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFDDE3ED),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      hintStyle: const TextStyle(color: Color(0xFF475569)),
      labelStyle: const TextStyle(color: Color(0xFF475569)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0369A1),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: Color(0xFF0F172A)),
      bodyMedium: TextStyle(color: Color(0xFF0F172A)),
      titleLarge: TextStyle(color: Color(0xFF0369A1), fontWeight: FontWeight.bold),
      titleMedium: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
      labelSmall: TextStyle(color: Color(0xFF475569)),
    ),
  );
}

ThemeData buildDarkTheme() {
  return ThemeData(
    scaffoldBackgroundColor: const Color(0xFF0F172A),
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      surface: Color(0xFF1E293B),
      primary: Color(0xFF38BDF8),
      secondary: Color(0xFF8B5CF6),
      error: Color(0xFFEF4444),
    ),
    fontFamily: 'sans-serif',
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1E293B),
      foregroundColor: Color(0xFFF8FAFC),
      elevation: 2,
      iconTheme: IconThemeData(color: Color(0xFF94A3B8)),
      titleTextStyle: TextStyle(
        color: Color(0xFF38BDF8),
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
    ),
    cardTheme: const CardThemeData(
      color: Color(0xFF1E293B),
      elevation: 4,
      margin: EdgeInsets.only(bottom: 16),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF334155),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
      labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF38BDF8),
        foregroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: Color(0xFFF8FAFC)),
      bodyMedium: TextStyle(color: Color(0xFFF8FAFC)),
      titleLarge: TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold),
      titleMedium: TextStyle(color: Color(0xFFF8FAFC), fontWeight: FontWeight.w600),
      labelSmall: TextStyle(color: Color(0xFF94A3B8)),
    ),
  );
}

class ThemeManager {
  static final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier(ThemeMode.system);

  /// Carrega o tema salvo nas preferências locais
  static Future<void> loadSavedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('themeMode') ?? 'system';
    switch (saved) {
      case 'light':
        themeModeNotifier.value = ThemeMode.light;
        break;
      case 'dark':
        themeModeNotifier.value = ThemeMode.dark;
        break;
      default:
        themeModeNotifier.value = ThemeMode.system;
    }
  }

  /// Alterna entre claro e escuro e persiste a escolha
  static Future<void> toggleTheme(BuildContext context) async {
    final current = themeModeNotifier.value;
    ThemeMode next;
    if (current == ThemeMode.system) {
      final brightness = Theme.of(context).brightness;
      next = brightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    } else {
      next = current == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    }
    themeModeNotifier.value = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'themeMode', next == ThemeMode.light ? 'light' : 'dark');
  }

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
}

/// Widget reutilizável: toggle de tema acessível para idosos
class ThemeToggleWidget extends StatelessWidget {
  const ThemeToggleWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, mode, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return GestureDetector(
          onTap: () => ThemeManager.toggleTheme(context),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF334155)
                  : const Color(0xFFE2ECF8),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF38BDF8).withValues(alpha: 0.4)
                    : const Color(0xFF0369A1).withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.wb_sunny_rounded,
                  size: 18,
                  color: isDark
                      ? const Color(0xFF64748B)
                      : const Color(0xFFD97706),
                ),
                const SizedBox(width: 4),
                // Switch customizado
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  width: 42,
                  height: 24,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: isDark
                        ? const Color(0xFF38BDF8)
                        : const Color(0xFF0369A1),
                  ),
                  child: Stack(
                    children: [
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        left: isDark ? 20 : 2,
                        top: 2,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.nightlight_round,
                  size: 18,
                  color: isDark
                      ? const Color(0xFF38BDF8)
                      : const Color(0xFF64748B),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
