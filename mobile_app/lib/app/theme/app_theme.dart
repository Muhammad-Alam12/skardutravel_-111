import 'package:flutter/material.dart';

/// Brand colours used across both apps. Widgets read these instead of hard-coding hex values.
class AppColors {
  AppColors._();

  /// Glacier blue of the Karakoram lakes.
  static const primary = Color(0xFF0E6BA8);
  static const primaryDark = Color(0xFF0A4F7E);
  static const primaryLight = Color(0xFF5AA9D6);

  /// Warm apricot accent (Hunza's apricot blossom).
  static const accent = Color(0xFFF4A261);
  static const onAccent = Color(0xFF3A2410);

  /// Light grey page background.
  static const background = Color(0xFFF3F6FA);
  static const surface = Colors.white;
  static const tint = Color(0xFFE6EEF5); // tool tiles, soft chips

  static const success = Color(0xFF2E9E5B);
  static const warning = Color(0xFFE9A23B);
  static const danger = Color(0xFFD93B35);
  static const dangerSoft = Color(0xFFFCE3E1);

  /// Admin dashboard: dark navy.
  static const navy = Color(0xFF0F1B2D);
  static const navyCard = Color(0xFF1A2A40);
  static const navyLine = Color(0xFF2A3D57);

  /// Header gradient (home, flights, ticket).
  static const headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, primary, primaryLight],
  );

  /// Green / amber / red for a status word (road, risk, booking...).
  static Color status(String s) => switch (s) {
        'open' || 'low' || 'ok' || 'confirmed' || 'completed' || 'paid' || 'approved' => success,
        'partial' || 'medium' || 'snow' || 'pending' || 'proof_uploaded' => warning,
        _ => danger,
      };
}

/// Corner radii (16-24 for cards, pill for chips and buttons).
class AppRadius {
  AppRadius._();
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 40;

  static BorderRadius get card => BorderRadius.circular(lg);
  static BorderRadius get sheet => const BorderRadius.vertical(top: Radius.circular(xl + 4));
}

/// Spacing scale.
class AppSpace {
  AppSpace._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

/// Shared decorations so every card looks the same.
class AppDecor {
  AppDecor._();

  static List<BoxShadow> softShadow(BuildContext context) => Theme.of(context).brightness == Brightness.dark
      ? const []
      : const [BoxShadow(color: Color(0x14102A43), blurRadius: 18, offset: Offset(0, 6))];

  static BoxDecoration card(BuildContext context, {double radius = AppRadius.lg, Color? color}) => BoxDecoration(
        color: color ?? Theme.of(context).cardTheme.color ?? Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: softShadow(context),
      );

  /// Light tile behind a tool icon (or a red tint for SOS).
  static Color tileTint(BuildContext context, {bool danger = false}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (danger) return dark ? const Color(0xFF4A2220) : AppColors.dangerSoft;
    return dark ? Theme.of(context).colorScheme.surfaceContainerHigh : AppColors.tint;
  }
}

/// Material 3 theme seeded from glacier blue, with light and dark variants.
class AppTheme {
  AppTheme._();

  static const seed = AppColors.primary;
  static const accent = AppColors.accent;

  /// The admin app uses a deep crimson so staff never mix it up with the traveler app.
  static const adminSeed = Color(0xFF9C1D3F);

  static ThemeData light({Color seedColor = seed}) => _build(Brightness.light, seedColor);
  static ThemeData dark({Color seedColor = seed}) => _build(Brightness.dark, seedColor);

  /// Dark navy theme of the admin dashboard.
  static ThemeData adminDashboard() {
    final base = _build(Brightness.dark, AppColors.primary);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.navy,
      colorScheme: base.colorScheme.copyWith(
        surface: AppColors.navy,
        primary: AppColors.primaryLight,
        surfaceContainerLow: AppColors.navyCard,
      ),
      cardTheme: base.cardTheme.copyWith(
        color: AppColors.navyCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: const BorderSide(color: AppColors.navyLine),
        ),
      ),
      appBarTheme: base.appBarTheme.copyWith(backgroundColor: AppColors.navy, foregroundColor: Colors.white),
      navigationBarTheme: base.navigationBarTheme.copyWith(
        backgroundColor: AppColors.navyCard,
        indicatorColor: AppColors.primary.withValues(alpha: 0.45),
      ),
    );
  }

  static ThemeData _build(Brightness brightness, Color seed) {
    final light = brightness == Brightness.light;
    final brand = seed == AppTheme.seed;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      primary: brand && light ? AppColors.primary : null,
      tertiary: brand ? (light ? AppColors.accent : const Color(0xFFFFB77C)) : null,
      onTertiary: brand ? AppColors.onAccent : null,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: brightness);
    final text = base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3),
      titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    );
    final cardColor = light ? AppColors.surface : scheme.surfaceContainerLow;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      textTheme: text,
      scaffoldBackgroundColor: light ? AppColors.background : scheme.surface,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      }),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: light ? AppColors.background : scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface, fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        shadowColor: Colors.black12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.35)),
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: 0.5), space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: light ? Colors.white : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.pill)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 44),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.pill)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: const TextStyle(fontWeight: FontWeight.w600)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: light ? Colors.white : scheme.surfaceContainer,
        indicatorColor: scheme.primaryContainer,
        height: 66,
        elevation: 2,
        shadowColor: Colors.black26,
        labelTextStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        showDragHandle: true,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)))),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.pill)),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? scheme.primary : null),
      ),
    );
  }
}
