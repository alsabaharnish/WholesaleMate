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
    required this.outline,
    required this.canvas,
    required this.hero,
  });

  /// Brand violet for text, icons, links and focus. In light mode it is a
  /// step deeper than the logo's Ledger Violet so it keeps 4.5:1 on white,
  /// the canvas and its own soft tints; in dark mode it is a light tint.
  /// Fills use [brandSolid].
  final Color brand;

  /// Ledger Violet for fills: the logo tile, primary buttons in light mode and
  /// the floating action button. [brand] is too light in dark mode to carry a
  /// white glyph, so the logo uses this in both themes.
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

  /// Resting border of inputs. At least 3:1 against the surface and the
  /// canvas, so a field's edge is visible without relying on its fill.
  final Color outline;

  /// Page background behind cards.
  final Color canvas;

  /// The flat Ledger Violet ground of headline cards (the dashboard's due and
  /// the dues total). White text keeps at least 4.5:1 on it in both themes;
  /// the dark value is a step deeper so the slab does not glare at night.
  final Color hero;

  static const AppPalette light = AppPalette(
    brand: Color(0xFF5648D8),
    brandSolid: Color(0xFF6559E8),
    sell: Color(0xFFB5263A),
    sellContainer: Color(0xFFFFE9EC),
    payment: Color(0xFF006D4E),
    paymentContainer: Color(0xFFE1F6EE),
    warning: Color(0xFF845700),
    warningContainer: Color(0xFFFFF3D6),
    navSurface: Color(0xFF171B2D),
    navSelected: Color(0xFF6559E8),
    navText: Color(0xFFF3F4F9),
    navMutedText: Color(0xFF9BA1BC),
    subtle: Color(0xFF5C6178),
    hairline: Color(0xFFE3E5EF),
    outline: Color(0xFF868BA3),
    canvas: Color(0xFFF5F6FA),
    hero: Color(0xFF6559E8),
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
    outline: Color(0xFF6B7190),
    canvas: Color(0xFF0E1119),
    hero: Color(0xFF4A3FC4),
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
    Color? outline,
    Color? canvas,
    Color? hero,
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
      outline: outline ?? this.outline,
      canvas: canvas ?? this.canvas,
      hero: hero ?? this.hero,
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
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      navSurface: Color.lerp(navSurface, other.navSurface, t)!,
      navSelected: Color.lerp(navSelected, other.navSelected, t)!,
      navText: Color.lerp(navText, other.navText, t)!,
      navMutedText: Color.lerp(navMutedText, other.navMutedText, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      hero: Color.lerp(hero, other.hero, t)!,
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

  /// True when the device asks for reduced motion. The brand stops motion
  /// then, so animated widgets take [motion] and [motionFast] from here.
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;

  /// `motion` (220ms), or no animation when the device asks for less motion.
  Duration get motion => reduceMotion ? Duration.zero : AppTheme.motion;

  /// `motion-fast` (120ms), or no animation when the device asks for less
  /// motion.
  Duration get motionFast => reduceMotion ? Duration.zero : AppTheme.motionFast;

  /// The `eyebrow` style: a small sentence-case label above a title, in
  /// brand violet.
  TextStyle get eyebrowStyle => TextStyle(
        fontSize: 12,
        height: 1.33,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: palette.brand,
      );

  /// The `caps-label` style for table headers and small data labels only.
  /// Type the text in sentence case and pass it through [capsLabel].
  TextStyle get capsLabelStyle => TextStyle(
        fontSize: 11,
        height: 1.45,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: palette.subtle,
      );
}

/// Sets a small data label in capitals for display. The strings stay in
/// sentence case, so screen readers and translations are unaffected; Bangla
/// has no case and passes through unchanged.
String capsLabel(String text) => text.toUpperCase();

/// The brand's 4px spacing scale (`space-1` to `space-10`).
class AppSpace {
  const AppSpace._();

  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
}

class AppTheme {
  const AppTheme._();

  /// Shared geometry and motion tokens. Keeping these here prevents the app
  /// from slowly drifting into a mix of unrelated radii and animation speeds.
  static const double radiusSmall = 10;
  static const double radiusControl = 14;
  static const double radius = 18;
  static const double radiusLarge = 24;

  /// Chips, pill filters and status tags (`radius-chip`).
  static const double radiusChip = 20;

  /// The logo tile's corner, as a share of its side (`radius-tile`).
  static const double radiusTileRatio = 0.29;

  /// The brand typeface, bundled from `assets/fonts`.
  static const String fontFamily = 'Inter';
  static const double maxContentWidth = 1360;
  static const Duration motionFast = Duration(milliseconds: 120);
  static const Duration motion = Duration(milliseconds: 220);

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
            error: const Color(0xFFB42318),
            errorContainer: const Color(0xFFFEE4E2),
            surface: Colors.white,
          )
        : seeded.copyWith(
            primary: palette.brand,
            onPrimary: const Color(0xFF14103A),
            primaryContainer: const Color(0xFF30287C),
            onPrimaryContainer: const Color(0xFFE4E0FF),
            error: const Color(0xFFFFB4AB),
            errorContainer: const Color(0xFF5B1A18),
            surface: const Color(0xFF171B26),
          );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
    );
    final borderRadius = BorderRadius.circular(radiusControl);

    // A visible keyboard focus ring on every button: 3px of brand violet,
    // drawn 2px outside the control (strokeAlign past 1 pushes the stroke
    // off the edge), so it reads clearly even around a violet fill.
    final focusRing = BorderSide(
      color: palette.brand,
      width: 3,
      strokeAlign: 7 / 3,
    );
    BorderSide? ringWhenFocused(Set<WidgetState> states) =>
        states.contains(WidgetState.focused) ? focusRing : null;
    const buttonLabel = TextStyle(
      fontFamily: fontFamily,
      fontWeight: FontWeight.w700,
      fontSize: 14,
      letterSpacing: 0.05,
    );

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[palette],
      scaffoldBackgroundColor: palette.canvas,
      // No splash override: Material 3 already picks the sparkle on Android
      // and the cheaper ripple on the web and desktop, where the sparkle's
      // shader is unsupported or costly.
      visualDensity: VisualDensity.standard,
      dividerTheme: DividerThemeData(
        color: palette.hairline,
        space: 1,
        thickness: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.canvas,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        centerTitle: false,
        titleTextStyle: base.textTheme.titleMedium?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.25,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: brightness == Brightness.light ? 0.6 : 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: const Color(0xFF111827).withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(
            color: palette.hairline.withValues(
              alpha: brightness == Brightness.light ? 0.9 : 1,
            ),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(palette.outline, 1),
        enabledBorder: border(palette.outline, 1),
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
          // Light mode fills with Ledger Violet itself, matching the logo;
          // dark mode keeps the scheme's light tint with a dark label.
          backgroundColor:
              brightness == Brightness.light ? palette.brandSolid : null,
          foregroundColor: brightness == Brightness.light ? Colors.white : null,
          // Disabled: a hairline fill with subtle text.
          disabledBackgroundColor: palette.hairline,
          disabledForegroundColor: palette.subtle,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: buttonLabel,
        ).copyWith(side: WidgetStateProperty.resolveWith(ringWhenFocused)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.brand,
          disabledForegroundColor: palette.subtle,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusControl),
          ),
          textStyle: buttonLabel,
        ).copyWith(
          // Secondary: a hairline border at rest, brand on hover, and the
          // focus ring for keyboard users. The label marks it as a button.
          side: WidgetStateProperty.resolveWith(
            (states) =>
                ringWhenFocused(states) ??
                BorderSide(
                  color: states.contains(WidgetState.hovered) &&
                          !states.contains(WidgetState.disabled)
                      ? palette.brand
                      : palette.hairline,
                ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.brand,
          disabledForegroundColor: palette.subtle,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
          textStyle: buttonLabel,
        ).copyWith(side: WidgetStateProperty.resolveWith(ringWhenFocused)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size.square(44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSmall),
          ),
        ).copyWith(side: WidgetStateProperty.resolveWith(ringWhenFocused)),
      ),
      chipTheme: base.chipTheme.copyWith(
        side: BorderSide(color: palette.hairline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusChip),
        ),
        labelStyle: base.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: fontFamily,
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
          fontFamily: fontFamily,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: palette.subtle,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.all(16),
        elevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusControl),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 18,
        shadowColor: Colors.black.withValues(alpha: 0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: scheme.surface,
        modalElevation: 18,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(radiusLarge)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shadowColor: Colors.black.withValues(alpha: 0.16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          side: BorderSide(color: palette.hairline),
        ),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusControl),
        ),
        subtitleTextStyle: base.textTheme.bodySmall?.copyWith(
          color: palette.subtle,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: palette.navSurface,
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        textStyle: TextStyle(
          fontFamily: fontFamily,
          color: palette.navText,
          fontSize: 12,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 5,
        focusElevation: 7,
        hoverElevation: 7,
        highlightElevation: 3,
        backgroundColor: palette.brandSolid,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.brand,
        linearTrackColor: palette.hairline,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      textTheme: base.textTheme.copyWith(
        displaySmall: base.textTheme.displaySmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -1.2,
          height: 1.08,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
          height: 1.16,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.55,
          height: 1.2,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.35,
          height: 1.25,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.15,
          height: 1.35,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.5),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.5),
        bodySmall: base.textTheme.bodySmall?.copyWith(height: 1.4),
        labelLarge: base.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.05,
        ),
      ),
    );
  }
}
