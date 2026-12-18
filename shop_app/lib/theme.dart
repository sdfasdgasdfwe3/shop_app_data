import 'package:flutter/material.dart';

class AppTheme {
  // ── Brand / Ice Glass (Frosted Sky-Blue iOS) ────────────────────────────────
  static const Color primary          = Color(0xFF0C4A6E); // Deep Sky 900
  static const Color primaryBlue      = Color(0xFF0284C7); // Crisp Sky 600
  static const Color primaryNavy      = Color(0xFF0369A1); // Sky 700
  static const Color accentBlue       = Color(0xFF38BDF8); // Sky 400
  static const Color accentIndigo     = Color(0xFF0EA5E9); // Sky 500

  // ── Backgrounds ─────────────────────────────────────────────────────────────
  static const Color bgLight          = Color(0xFFEBF5FF); // Soft Ice Sky Canvas
  static const Color bgDark           = Color(0xFF081426); // Deep Ice Midnight

  // ── Cards & Surfaces (Translucent Frosted Glass) ────────────────────────────
  static const Color cardLight        = Color(0xCCF7FBFF); // ~80% translucent ice white
  static const Color cardDark         = Color(0xCC0F223A); // ~80% translucent midnight glass
  static const Color accentDark       = Color(0xFF132A45);
  static const Color surfaceMutedLight= Color(0xFFE0F2FE); // Soft Sky 100
  static const Color surfaceMutedDark = Color(0xFF163252);

  // ── Text ─────────────────────────────────────────────────────────────────────
  static const Color textPrimaryLight   = Color(0xFF0F172A); // Deep Slate 900
  static const Color textPrimaryDark    = Color(0xFFF0F9FF); // Ice White
  static const Color textSecondaryLight = Color(0xFF475569); // Slate 600
  static const Color textSecondaryDark  = Color(0xFF93C5FD); // Soft Sky 300
  static const Color textMutedLight     = Color(0xFF64748B);
  static const Color textMutedDark      = Color(0xFF60A5FA);

  // ── Status ───────────────────────────────────────────────────────────────────
  static const Color success = Color(0xFF10B981); // Emerald 500
  static const Color warning = Color(0xFFF59E0B); // Amber 500
  static const Color error   = Color(0xFFEF4444); // Rose 500

  // ── Borders (Specular Glass Edges) ──────────────────────────────────────────
  static const Color borderLight = Color(0xEBFFFFFF); // Crisp specular white
  static const Color borderDark  = Color(0x387DD3FC); // Translucent sky glass edge

  // ── Shape & Radii Design Tokens (Ice Glass) ─────────────────────────────────
  static const double radiusSm   = 10.0;  // Chips, badges, small buttons
  static const double radiusMd   = 14.0;  // Input fields, standard buttons, steppers
  static const double radiusLg   = 20.0;  // Product cards, containers, dialogs
  static const double radiusXl   = 28.0;  // Floating dock, bottom sheets, modals
  static const double radiusPill = 999.0; // Category pills, status pills

  static final BorderRadius roundedSm   = BorderRadius.circular(radiusSm);
  static final BorderRadius roundedMd   = BorderRadius.circular(radiusMd);
  static final BorderRadius roundedLg   = BorderRadius.circular(radiusLg);
  static final BorderRadius roundedXl   = BorderRadius.circular(radiusXl);
  static final BorderRadius roundedPill = BorderRadius.circular(radiusPill);

  // ── Surface & Border Helpers ────────────────────────────────────────────────
  static Color getBorderColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? borderDark : borderLight;

  static Color getCardColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? cardDark : cardLight;

  static Color getMutedSurfaceColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? surfaceMutedDark : surfaceMutedLight;

  static Color getTextPrimary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? textPrimaryDark : textPrimaryLight;

  static Color getTextSecondary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? textSecondaryDark : textSecondaryLight;

  static BoxDecoration iceBackgroundDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF071324), Color(0xFF0C2240), Color(0xFF091A30)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      );
    }
    return const BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFFE0F2FE), Color(0xFFF0F9FF), Color(0xFFD8EEFF)],
        stops: [0.0, 0.48, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
  }

  static BoxDecoration cardDecoration(BuildContext context, {double? radius}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark ? cardDark : cardLight,
      borderRadius: BorderRadius.circular(radius ?? radiusLg),
      border: Border.all(color: isDark ? borderDark : borderLight, width: 1.2),
      boxShadow: [
        BoxShadow(
          color: (isDark ? Colors.black : const Color(0xFF0284C7))
              .withValues(alpha: isDark ? 0.35 : 0.09),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  // ── Gradient helpers (Ice Glass Sky Shimmer) ────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0284C7), Color(0xFF0EA5E9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxDecoration gradientBox({double radius = 14}) => BoxDecoration(
    gradient: const LinearGradient(
      colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: Colors.white.withValues(alpha: 0.35),
      width: 1,
    ),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF0284C7).withValues(alpha: 0.28),
        blurRadius: 14,
        offset: const Offset(0, 5),
      ),
    ],
  );

  // ── Light Theme ──────────────────────────────────────────────────────────────
  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: Colors.white,
      secondary: primaryBlue,
      onSecondary: Colors.white,
      error: error,
      onError: Colors.white,
      surface: cardLight,
      onSurface: textPrimaryLight,
      surfaceContainerHighest: bgLight,
      outline: borderLight,
    ),
    scaffoldBackgroundColor: bgLight,
    cardColor: cardLight,
    dividerColor: borderLight,
    cardTheme: CardThemeData(
      color: cardLight,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: borderLight, width: 1),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: cardLight,
      foregroundColor: textPrimaryLight,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: textPrimaryLight,
        letterSpacing: 1.2,
        fontFamily: 'Inter',
      ),
      iconTheme: IconThemeData(color: textPrimaryLight, size: 20),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: const TextStyle(color: textSecondaryLight, fontSize: 14),
      labelStyle: const TextStyle(
        color: textSecondaryLight,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderLight, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderLight, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primaryBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: error, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: error, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        elevation: 0,
        side: const BorderSide(color: borderLight, width: 1),
        backgroundColor: cardLight,
        foregroundColor: textPrimaryLight,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primaryBlue,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: cardLight,
      selectedItemColor: primary,
      unselectedItemColor: textSecondaryLight,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cardLight,
      indicatorColor: primaryBlue.withValues(alpha: 0.1),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            color: primary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          );
        }
        return const TextStyle(
          color: textSecondaryLight,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: primary, size: 22);
        }
        return const IconThemeData(color: textSecondaryLight, size: 22);
      }),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surfaceMutedLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: const BorderSide(color: borderLight, width: 1),
      labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textPrimaryLight),
    ),
    tabBarTheme: const TabBarThemeData(
      indicatorColor: primary,
      labelColor: primary,
      unselectedLabelColor: textSecondaryLight,
      labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: Colors.transparent,
    ),
    dividerTheme: const DividerThemeData(
      color: borderLight,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: primary,
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cardLight,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: borderLight, width: 1),
      ),
      titleTextStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: textPrimaryLight,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: cardLight,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );

  // ── Dark Theme ───────────────────────────────────────────────────────────────
  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: Colors.white,
      onPrimary: primary,
      secondary: accentBlue,
      onSecondary: Colors.white,
      error: error,
      onError: Colors.white,
      surface: cardDark,
      onSurface: textPrimaryDark,
      surfaceContainerHighest: bgDark,
      outline: borderDark,
    ),
    scaffoldBackgroundColor: bgDark,
    cardColor: cardDark,
    dividerColor: borderDark,
    cardTheme: CardThemeData(
      color: cardDark,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: borderDark, width: 1),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: cardDark,
      foregroundColor: textPrimaryDark,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: textPrimaryDark,
        letterSpacing: 1.2,
        fontFamily: 'Inter',
      ),
      iconTheme: IconThemeData(color: textPrimaryDark, size: 20),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceMutedDark,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: const TextStyle(color: textSecondaryDark, fontSize: 14),
      labelStyle: const TextStyle(
        color: textSecondaryDark,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderDark, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderDark, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: accentBlue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: error, width: 1),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: primary,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        elevation: 0,
        side: const BorderSide(color: borderDark, width: 1),
        backgroundColor: cardDark,
        foregroundColor: textPrimaryDark,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: accentBlue,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: cardDark,
      selectedItemColor: Colors.white,
      unselectedItemColor: textSecondaryDark,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cardDark,
      indicatorColor: accentBlue.withValues(alpha: 0.15),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          );
        }
        return const TextStyle(
          color: textSecondaryDark,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: Colors.white, size: 22);
        }
        return const IconThemeData(color: textSecondaryDark, size: 22);
      }),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surfaceMutedDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: const BorderSide(color: borderDark, width: 1),
      labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textPrimaryDark),
    ),
    tabBarTheme: const TabBarThemeData(
      indicatorColor: Colors.white,
      labelColor: Colors.white,
      unselectedLabelColor: textSecondaryDark,
      labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: Colors.transparent,
    ),
    dividerTheme: const DividerThemeData(
      color: borderDark,
      thickness: 1,
      space: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1E293B),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cardDark,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: borderDark, width: 1),
      ),
      titleTextStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: textPrimaryDark,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: cardDark,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}
