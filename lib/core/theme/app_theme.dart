import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum AppThemePreset {
  classicGreen('classic_green', 'Tractor Green (Default)', 'Classic green & white theme'),
  liquidGlass(
    'liquid_glass',
    'Liquid Glass',
    'Translucent frosted glass layers with cool refraction',
  ),
  skeuomorphic(
    'skeuomorphic',
    'Skeuomorphic',
    'Polished aluminum, smoked glass & soft-touch silicone',
  );

  final String id;
  final String title;
  final String subtitle;

  const AppThemePreset(this.id, this.title, this.subtitle);

  static AppThemePreset fromId(String? id) {
    for (final preset in values) {
      if (preset.id == id) return preset;
    }
    return AppThemePreset.classicGreen;
  }
}

class AppVisualStyle extends ThemeExtension<AppVisualStyle> {
  final AppThemePreset preset;
  final LinearGradient? backgroundGradient;
  final LinearGradient? appBarGradient;
  final Color navBackground;
  final Color navSelectedColor;
  final Color navUnselectedColor;
  final bool enableGlassBlur;
  final bool enableSkeuoBevel;

  const AppVisualStyle({
    required this.preset,
    this.backgroundGradient,
    this.appBarGradient,
    required this.navBackground,
    required this.navSelectedColor,
    required this.navUnselectedColor,
    this.enableGlassBlur = false,
    this.enableSkeuoBevel = false,
  });

  static const classicGreen = AppVisualStyle(
    preset: AppThemePreset.classicGreen,
    navBackground: AppColors.lightGreen,
    navSelectedColor: AppColors.darkGreen,
    navUnselectedColor: AppColors.secondaryText,
  );

  static const liquidGlass = AppVisualStyle(
    preset: AppThemePreset.liquidGlass,
    backgroundGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFE7F3FA),
        Color(0xFFEAF7F0),
        Color(0xFFF2F6FC),
      ],
    ),
    appBarGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xCC1E6F5C),
        Color(0xCC267333),
      ],
    ),
    navBackground: Color(0xCCFFFFFF),
    navSelectedColor: Color(0xFF1B5E20),
    navUnselectedColor: Color(0xFF4F6472),
    enableGlassBlur: true,
  );

  static const skeuomorphic = AppVisualStyle(
    preset: AppThemePreset.skeuomorphic,
    backgroundGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFE6EBEF),
        Color(0xFFD5DCE2),
      ],
    ),
    appBarGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFF343B44),
        Color(0xFF1E2329),
      ],
    ),
    navBackground: Color(0xFFE0E5EA),
    navSelectedColor: Color(0xFF1F242B),
    navUnselectedColor: Color(0xFF5D6672),
    enableSkeuoBevel: true,
  );

  @override
  AppVisualStyle copyWith({
    AppThemePreset? preset,
    LinearGradient? backgroundGradient,
    LinearGradient? appBarGradient,
    Color? navBackground,
    Color? navSelectedColor,
    Color? navUnselectedColor,
    bool? enableGlassBlur,
    bool? enableSkeuoBevel,
  }) {
    return AppVisualStyle(
      preset: preset ?? this.preset,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      appBarGradient: appBarGradient ?? this.appBarGradient,
      navBackground: navBackground ?? this.navBackground,
      navSelectedColor: navSelectedColor ?? this.navSelectedColor,
      navUnselectedColor: navUnselectedColor ?? this.navUnselectedColor,
      enableGlassBlur: enableGlassBlur ?? this.enableGlassBlur,
      enableSkeuoBevel: enableSkeuoBevel ?? this.enableSkeuoBevel,
    );
  }

  @override
  AppVisualStyle lerp(ThemeExtension<AppVisualStyle>? other, double t) {
    if (other is! AppVisualStyle) return this;
    return AppVisualStyle(
      preset: t < 0.5 ? preset : other.preset,
      backgroundGradient: t < 0.5 ? backgroundGradient : other.backgroundGradient,
      appBarGradient: t < 0.5 ? appBarGradient : other.appBarGradient,
      navBackground: Color.lerp(navBackground, other.navBackground, t) ?? navBackground,
      navSelectedColor:
          Color.lerp(navSelectedColor, other.navSelectedColor, t) ?? navSelectedColor,
      navUnselectedColor:
          Color.lerp(navUnselectedColor, other.navUnselectedColor, t) ?? navUnselectedColor,
      enableGlassBlur: t < 0.5 ? enableGlassBlur : other.enableGlassBlur,
      enableSkeuoBevel: t < 0.5 ? enableSkeuoBevel : other.enableSkeuoBevel,
    );
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => themeFor(AppThemePreset.classicGreen);

  static ThemeData themeFor(AppThemePreset preset) {
    switch (preset) {
      case AppThemePreset.classicGreen:
        return _buildTheme(
          primary: AppColors.primaryGreen,
          secondary: AppColors.darkGreen,
          scaffoldBg: AppColors.background,
          cardBg: AppColors.background,
          textPrimary: AppColors.primaryText,
          textSecondary: AppColors.secondaryText,
          border: AppColors.borderLight,
          visualStyle: AppVisualStyle.classicGreen,
        );
      case AppThemePreset.liquidGlass:
        return _buildTheme(
          primary: const Color(0xFF1E6F5C),
          secondary: const Color(0xFF267333),
          scaffoldBg: Colors.transparent,
          cardBg: const Color(0xC8FFFFFF),
          textPrimary: const Color(0xFF102027),
          textSecondary: const Color(0xFF546E7A),
          border: const Color(0xB3FFFFFF),
          visualStyle: AppVisualStyle.liquidGlass,
          cardElevation: 4,
          shadowColor: const Color(0x181E6F5C),
        );
      case AppThemePreset.skeuomorphic:
        return _buildTheme(
          primary: const Color(0xFF262C34),
          secondary: const Color(0xFF1B5E20),
          scaffoldBg: Colors.transparent,
          cardBg: const Color(0xFFF0F3F6),
          textPrimary: const Color(0xFF181C20),
          textSecondary: const Color(0xFF5A636E),
          border: const Color(0xFFC5CDD6),
          visualStyle: AppVisualStyle.skeuomorphic,
          cardElevation: 5,
          shadowColor: const Color(0x33000000),
        );
    }
  }

  static ThemeData _buildTheme({
    required Color primary,
    required Color secondary,
    required Color scaffoldBg,
    required Color cardBg,
    required Color textPrimary,
    required Color textSecondary,
    required Color border,
    required AppVisualStyle visualStyle,
    double cardElevation = 2,
    Color shadowColor = AppColors.shadowColor,
  }) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      primary: primary,
      onPrimary: Colors.white,
      secondary: secondary,
      onSecondary: Colors.white,
      surface: cardBg,
      onSurface: textPrimary,
      error: AppColors.pendingRed,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      extensions: [visualStyle],
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: cardElevation,
        shadowColor: shadowColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: visualStyle.enableGlassBlur ? 1.2 : 0.8),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: visualStyle.enableSkeuoBevel ? 3 : 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: BorderSide(color: border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: visualStyle.enableGlassBlur
            ? const Color(0xE6FFFFFF)
            : (visualStyle.enableSkeuoBevel ? const Color(0xFFF7F9FB) : Colors.white),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.pendingRed),
        ),
        hintStyle: TextStyle(
          color: textSecondary,
          fontSize: 14,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
