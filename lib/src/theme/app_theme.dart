import 'package:material_ui/material_ui.dart';

import 'brand_tokens.dart';

const monoFont = 'IBMPlexMono';

/// Height of the full-width buttons.
const buttonHeight = 48.0;

/// Strictly the brand palette, light or dark by the system setting; no Material You.
ThemeData buildTheme(Brightness brightness) {
  final t = brightness == Brightness.dark ? BrandTokens.dark : BrandTokens.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: t.brand,
    onPrimary: t.onBrand,
    primaryContainer: t.brandSoft,
    onPrimaryContainer: t.accent,
    secondary: t.chartDown,
    onSecondary: t.onBrand,
    error: t.err,
    onError: t.onBrand,
    errorContainer: t.errBg,
    onErrorContainer: t.err,
    surface: t.surface,
    onSurface: t.text,
    onSurfaceVariant: t.text2,
    surfaceContainerLowest: t.sunken,
    surfaceContainerLow: t.surface,
    surfaceContainer: t.surface,
    surfaceContainerHigh: t.raised,
    surfaceContainerHighest: t.raised,
    outline: t.borderStrong,
    outlineVariant: t.border,
  );

  return ThemeData(
    useMaterial3: true,
    // No ripples: the desktop's controls tint on press and hover.
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    splashColor: Colors.transparent,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()}),
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: t.canvas,
    dividerColor: t.divider,
    extensions: [t],
    appBarTheme: AppBarTheme(
      backgroundColor: t.canvas,
      surfaceTintColor: Colors.transparent,
      foregroundColor: t.text,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Manrope',
        fontSize: BrandTokens.textSection,
        fontWeight: FontWeight.w600,
        color: t.text,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: t.brandSoft,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(color: states.contains(WidgetState.selected) ? t.brand : t.text3),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Manrope',
          fontSize: BrandTokens.textLabel,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected) ? t.text : t.text3,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: t.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BrandTokens.radiusCard),
        side: BorderSide(color: t.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.brand,
        foregroundColor: t.onBrand,
        textStyle: const TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w600, fontSize: BrandTokens.textBody),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(BrandTokens.radiusControl)),
        minimumSize: const Size.fromHeight(buttonHeight),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.raised,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(BrandTokens.radiusOverlay)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.raised,
      contentTextStyle: TextStyle(fontFamily: 'Manrope', color: t.text),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BrandTokens.radiusControl),
        side: BorderSide(color: t.border),
      ),
    ),
    listTileTheme: ListTileThemeData(iconColor: t.text2, textColor: t.text),
    dividerTheme: DividerThemeData(color: t.divider, space: 1),
  );
}
