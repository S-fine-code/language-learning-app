import 'package:material_ui/material_ui.dart';

/// Colors taken from the Figma mockup.
abstract final class AppColors {
  static const primary = Color(0xFF3E45EB);
  static const primarySoft = Color(0x1A3E45EB); // primary at 10%
  static const primaryMedium = Color(0x803E45EB); // primary at 50%
  static const textPrimary = Color(0xFF172F28);
  static const textSecondary = Color(0xFF52675F);
  static const accent = Color(0xFF176B55);
  static const amber = Color(0xFFFFBF00);
  static const amberSoft = Color(0x33FFC107);
  static const statHighlight = Color(0xFFFFEA00);
  static const goalNumber = Color(0xFFEADEB8);
  static const onPrimaryMuted = Color(0xFFE4F1E8);
  static const onPrimaryLabel = Color(0xFFDAECD9);
  static const divider = Color(0xFFE4E9E2);
  static const warmSoft = Color(0xFFFFF3E7);
  static const warmText = Color(0xFF98541E);
  static const white = Color(0xFFFFFFFF);
}

/// The mockup paints the primary blue with a 20% dark-to-light overlay;
/// these are the resulting flat colors.
abstract final class AppGradients {
  /// Buttons and the level card: darker left, slightly lighter right.
  static const button = LinearGradient(
    colors: [Color(0xFF3237BC), Color(0xFF464BD0)],
  );

  /// Daily goal and stats cards: dark top-right, light bottom-left.
  static const card = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    stops: [0.3, 0.9],
    colors: [Color(0xFF3237BC), Color(0xFF656AEF)],
  );
}

const String kFontFamily = 'Inter';

TextStyle appText(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.textPrimary,
}) {
  return TextStyle(
    fontFamily: kFontFamily,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: 1.3,
  );
}

ThemeData buildAppTheme() {
  return ThemeData(
    fontFamily: kFontFamily,
    scaffoldBackgroundColor: AppColors.white,
    // Floating, rounded and above the glass tab bar instead of a flat strip.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xEB1B1F3A),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentTextStyle: appText(14, weight: FontWeight.w500, color: AppColors.white),
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      surface: AppColors.white,
    ),
  );
}
