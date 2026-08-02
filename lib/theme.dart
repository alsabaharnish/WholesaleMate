import 'package:flutter/material.dart';

/// Layout breakpoints shared by every adaptive screen.
class Breakpoints {
  const Breakpoints._();

  /// Below this width the app uses a bottom navigation bar.
  static const double compact = 720;

  /// Between [compact] and [expanded] the app uses a navigation rail.
  static const double expanded = 1180;
}

/// Semantic colours that are not part of the Material [ColorScheme] but are
/// used consistently across the ledger UI: sales, payments, dues and the
/// dark navigation surface.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brand,
    required this.brandSolid,
    required this.sell,
    required this.sellContainer,
    required this.payment,
    required this.paymentContainer,
    required this.warning,
    required this.warningContainer,
    required this.navSurface,
    required this.navSelected,
    required this.navText,
    required this.navMutedText,
    required this.subtle,
    required this.hairline,
    required this.canvas,
  });

  /// Primary brand violet. In dark mode this is a light tint so it stays
  /// readable as text and icons on dark surfaces.
  final Color brand;

  /// Saturated violet for the filled logo tile. [brand] is too light in dark
  /// mode to carry a white glyph, so the logo uses this in both themes.
  final Color brandSolid;

  /// Sales / receivable increases.
  final Color sell;
  final Color sellContainer;

  /// Collections / receivable decreases.
  final Color payment;
  final Color paymentContainer;

  /// Pending states.
  final Color warning;
  final Color warningContainer;

  /// Dark navigation column.
  final Color navSurface;
  final Color navSelected;
  final Color navText;
  final Color navMutedText;

  /// Secondary text colour that adapts to the active brightness.
  final Color subtle;

  /// Hairline borders and dividers.
  final Color hairline;

  /// Page background behind cards.
  final Color canvas;

  static const AppPalette light = AppPalette(
    brand: Color(0xFF6559E8),
    brandSolid: Color(0xFF6559E8),
    sell: Color(0xFFD03B4C),
    sellContainer: Color(0xFFFFE9EC),
    payment: Color(0xFF13835F),
    paymentContainer: Color(0xFFE1F6EE),
    warning: Color(0xFF8A5B00),
    warningContainer: Color(0xFFFFF3D6),
    navSurface: Color(0xFF171B2D),
    navSelected: Color(0xFF6559E8),
    navText: Color(0xFFF3F4F9),
    navMutedText: Color(0xFF9BA1BC),
    subtle: Color(0xFF5C6178),
    hairline: Color(0xFFE3E5EF),
    canvas: Color(0xFFF5F6FA),
  );

  static const AppPalette dark = AppPalette(
    brand: Color(0xFF9E93FF),
    brandSolid: Color(0xFF6C5FF0),
    sell: Color(0xFFFF8D9B),
    sellContainer: Color(0xFF4A2129),
    payment: Color(0xFF5FD3A9),
    paymentContainer: Color(0xFF13382E),
    warning: Color(0xFFF2C069),
    warningContainer: Color(0xFF3D2F12),
    navSurface: Color(0xFF11141F),
    navSelected: Color(0xFF4A3FC4),
    navText: Color(0xFFECEDF5),
    navMutedText: Color(0xFF8A90AB),
    subtle: Color(0xFFA6ABC2),
    hairline: Color(0xFF2A2E3F),
    canvas: Color(0xFF0E1119),
  );

  @override
  AppPalette copyWith({
    Color? brand,
    Color? brandSolid,
    Color? sell,
    Color? sellContainer,
    Color? payment,
    Color? paymentContainer,
    Color? warning,
    Color? warningContainer,
    Color? navSurface,
    Color? navSelected,
    Color? navText,
    Color? navMutedText,
    Color? subtle,
    Color? hairline,
    Color? canvas,
  }) {
    return AppPalette(
      brand: brand ?? this.brand,
      brandSolid: brandSolid ?? this.brandSolid,
      sell: sell ?? this.sell,
      sellContainer: sellContainer ?? this.sellContainer,
      payment: payment ?? this.payment,
      paymentContainer: paymentContainer ?? this.paymentContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      navSurface: navSurface ?? this.navSurface,
      navSelected: navSelected ?? this.navSelected,
      navText: navText ?? this.navText,
      navMutedText: navMutedText ?? this.navMutedText,
      subtle: subtle ?? this.subtle,
      hairline: hairline ?? this.hairline,
      canvas: canvas ?? this.canvas,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      brand: Color.lerp(brand, other.brand, t)!,
      brandSolid: Color.lerp(brandSolid, other.brandSolid, t)!,
      sell: Color.lerp(sell, other.sell, t)!,
      sellContainer: Color.lerp(sellContainer, other.sellContainer, t)!,
      payment: Color.lerp(payment, other.payment, t)!,
      paymentContainer:
          Color.lerp(paymentContainer, other.paymentContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      navSurface: Color.lerp(navSurface, other.navSurface, t)!,
      navSelected: Color.lerp(navSelected, other.navSelected, t)!,
      navText: Color.lerp(navText, other.navText, t)!,
      navMutedText: Color.lerp(navMutedText, other.navMutedText, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      canvas: Color.lerp(canvas, other.canvas, t)!,
    );
  }
}

/// Readable text/icon colour to place on a filled accent surface.
///
/// The dark palette uses light tints for sales and payments, so hard-coding
/// white here would leave unreadable labels on those buttons.
Color onAccent(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : const Color(0xFF12161F);

/// Convenience accessors so widgets can read design tokens without repeating
/// `Theme.of(context)` everywhere.
extension AppThemeContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get texts => Theme.of(this).textTheme;
  bool get isCompact => MediaQuery.sizeOf(this).width < Breakpoints.compact;
}

class AppTheme {
  const AppTheme._();

  static const double radius = 14;

  static ThemeData light() => _build(Brightness.light, AppPalette.light);
  static ThemeData dark() => _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness brightness, AppPalette palette) {
    // `fromSeed` desaturates the brand violet into a muted M3 tone, which
    // makes primary buttons look grey. Pin the brand colour instead and let
    // the seed drive the remaining roles.
    final seeded = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6559E8),
      brightness: brightness,
    );
    final scheme = brightness == Brightness.light
        ? seeded.copyWith(
            primary: palette.brand,
            onPrimary: Colors.white,
            primaryContainer: const Color(0xFFE7E4FF),
            onPrimaryContainer: const Color(0xFF221B6B),
            error: palette.sell,
            surface: Colors.white,
          )
        : seeded.copyWith(
            primary: palette.brand,
            onPrimary: const Color(0xFF14103A),
            primaryContainer: const Color(0xFF352C86),
            onPrimaryContainer: const Color(0xFFE4E0FF),
            error: palette.sell,
            surface: const Color(0xFF171B26),
          );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
    );
    final borderRadius = BorderRadius.circular(radius);

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[palette],
      scaffoldBackgroundColor: palette.canvas,
      dividerTheme: DividerThemeData(
        color: palette.hairline,
        space: 1,
        thickness: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleMedium?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(color: palette.hairline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: border(palette.hairline, 1),
        enabledBorder: border(palette.hairline, 1),
        focusedBorder: border(scheme.primary, 1.6),
        errorBorder: border(scheme.error, 1),
        focusedErrorBorder: border(scheme.error, 1.6),
        disabledBorder: border(palette.hairline, 1),
        hintStyle: TextStyle(color: palette.subtle),
        labelStyle: TextStyle(color: palette.subtle),
        prefixIconColor: palette.subtle,
        suffixIconColor: palette.subtle,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          side: BorderSide(color: palette.hairline),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        side: BorderSide(color: palette.hairline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        labelStyle: base.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 3,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        selectedLabelTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        unselectedLabelTextStyle: TextStyle(color: palette.subtle),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        subtitleTextStyle: base.textTheme.bodySmall?.copyWith(
          color: palette.subtle,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: palette.navSurface,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      textTheme: base.textTheme.copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
