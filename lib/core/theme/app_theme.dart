import 'package:material_ui/material_ui.dart';

class AppColors {
  // Luxury Dark Gold Palette
  static const Color obsidianBg = Color(0xFF0B0B0E);
  static const Color obsidianSurface = Color(0xFF14151B);
  static const Color obsidianCard = Color(0xFF1B1D26);
  static const Color obsidianBorder = Color(0xFF2B2E3C);

  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldBright = Color(0xFFF3D273);
  static const Color goldDeep = Color(0xFF9C7A1F);

  // Crisp Light Luxury Palette
  static const Color ivoryBg = Color(0xFFF7F5F0);
  static const Color ivorySurface = Color(0xFFFFFFFF);
  static const Color ivoryCard = Color(0xFFFCFBF7);
  static const Color ivoryBorder = Color(0xFFE5DEC9);

  // Semantic Colors
  static const Color emerald = Color(0xFF10B981);
  static const Color sky = Color(0xFF38BDF8);
  static const Color amber = Color(0xFFF59E0B);
  static const Color crimson = Color(0xFFEF4444);
}

class AppTheme {
  static ThemeData darkTheme() {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.goldPrimary,
      onPrimary: Color(0xFF141106),
      secondary: AppColors.goldBright,
      onSecondary: Color(0xFF141106),
      surface: AppColors.obsidianSurface,
      onSurface: Color(0xFFF5F3EC),
      error: AppColors.crimson,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'NotoSansArabic',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.obsidianBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.obsidianBg,
        foregroundColor: Color(0xFFF5F3EC),
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.obsidianCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.obsidianBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.obsidianSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.obsidianBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.obsidianBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.goldPrimary, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.obsidianSurface,
        indicatorColor: AppColors.goldPrimary.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.goldBright : const Color(0xFF9EA3B5),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.goldBright : const Color(0xFF9EA3B5),
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.goldPrimary,
          foregroundColor: const Color(0xFF141106),
          textStyle: const TextStyle(
            fontFamily: 'NotoSansArabic',
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.obsidianSurface,
        selectedColor: AppColors.goldPrimary.withValues(alpha: 0.22),
        side: const BorderSide(color: AppColors.obsidianBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData lightTheme() {
    const colorScheme = ColorScheme.light(
      primary: AppColors.goldDeep,
      onPrimary: Colors.white,
      secondary: AppColors.goldPrimary,
      onSecondary: Color(0xFF1A1405),
      surface: AppColors.ivorySurface,
      onSurface: Color(0xFF1B1914),
      error: AppColors.crimson,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'NotoSansArabic',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.ivoryBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.ivoryBg,
        foregroundColor: Color(0xFF1B1914),
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.ivoryCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.ivoryBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.ivorySurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.ivoryBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.ivoryBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.goldDeep, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.ivorySurface,
        indicatorColor: AppColors.goldPrimary.withValues(alpha: 0.22),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'NotoSansArabic',
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.goldDeep : const Color(0xFF6B6558),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.goldDeep : const Color(0xFF6B6558),
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.goldDeep,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
            fontFamily: 'NotoSansArabic',
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.ivorySurface,
        selectedColor: AppColors.goldPrimary.withValues(alpha: 0.22),
        side: const BorderSide(color: AppColors.ivoryBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
