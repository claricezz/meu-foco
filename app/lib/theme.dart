import 'package:material_ui/material_ui.dart';

/// Cores do design "Meu Foco" (canvas).
class MF {
  static const sand = Color(0xFFF4F1EA);
  static const moss = Color(0xFF1F3D2B);
  static const mossLight = Color(0xFF2E5540);
  static const leaf = Color(0xFF9BC9A8);
  static const leafPale = Color(0xFFBFD3C3);
  static const amber = Color(0xFFE9B44C);
  static const ink = Color(0xFF1E2A22);
  static const muted = Color(0xFF5B6B60);
  static const beige = Color(0xFFE8E1D2);
  static const line = Color(0xFFDDD5C4);
  static const danger = Color(0xFFA33A1F);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: MF.moss,
      primary: MF.moss,
      secondary: MF.amber,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: MF.sand,
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: MF.sand,
      foregroundColor: MF.ink,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MF.moss,
        foregroundColor: MF.sand,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MF.moss,
        minimumSize: const Size(44, 48),
        side: const BorderSide(color: MF.moss, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFC9C2B2))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFC9C2B2), width: 1.5)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: MF.moss,
      iconTheme: WidgetStateProperty.resolveWith((s) =>
          IconThemeData(color: s.contains(WidgetState.selected) ? MF.sand : MF.muted)),
    ),
  );
}
