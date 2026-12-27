import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ColorOption {
  final String nameAr;
  final String nameFr;
  final Color color;

  const ColorOption({
    required this.nameAr,
    required this.nameFr,
    required this.color,
  });
}

class AppTheme {
  static const Color defaultPrimaryColor = Color(0xFF0D3B85); // DOKANI Official Blue
  static const Color secondaryColor = Color(0xFFEA580C); // DOKANI Accent Orange
  static const Color backgroundColor = Color(0xFFF8FAFC);
  static const Color surfaceColor = Colors.white;
  static const Color errorColor = Color(0xFFDC2626);

  static const List<ColorOption> availableColors = [
    ColorOption(
      nameAr: 'أزرق دوكاني الرسمي',
      nameFr: 'Bleu Dokani',
      color: Color(0xFF0D3B85),
    ),
    ColorOption(
      nameAr: 'برتقالي دوكاني الحيوي',
      nameFr: 'Orange Dokani',
      color: Color(0xFFEA580C),
    ),
    ColorOption(
      nameAr: 'أزرق كلاسيكي',
      nameFr: 'Bleu Océan',
      color: Color(0xFF2563EB),
    ),
    ColorOption(
      nameAr: 'أخضر زمردي',
      nameFr: 'Vert Émeraude',
      color: Color(0xFF059669),
    ),
    ColorOption(
      nameAr: 'نيلي داكن',
      nameFr: 'Indigo Profond',
      color: Color(0xFF4F46E5),
    ),
    ColorOption(
      nameAr: 'بنفسجي ملكي',
      nameFr: 'Violet Royal',
      color: Color(0xFF7C3AED),
    ),
    ColorOption(
      nameAr: 'فيروزي أنيق',
      nameFr: 'Teal Turquoise',
      color: Color(0xFF0D9488),
    ),
    ColorOption(
      nameAr: 'أحمر قرمزي',
      nameFr: 'Rouge Rubis',
      color: Color(0xFFDC2626),
    ),
    ColorOption(
      nameAr: 'رمادي ليلي',
      nameFr: 'Gris Ardoise',
      color: Color(0xFF334155),
    ),
  ];

  static TextTheme getTextTheme(BuildContext? context) {
    return GoogleFonts.cairoTextTheme();
  }

  static ThemeData getTheme(Color primaryColor) {
    final textTheme = GoogleFonts.cairoTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        secondary: secondaryColor,
        surface: surfaceColor,
        error: errorColor,
      ),
      textTheme: textTheme.apply(
        bodyColor: const Color(0xFF1E293B),
        displayColor: const Color(0xFF0F172A),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: const Color(0xFF0F172A),
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
        iconTheme: IconThemeData(color: primaryColor),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: surfaceColor,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: TextStyle(
          color: Colors.grey[400],
          fontWeight: FontWeight.normal,
          fontSize: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorColor, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 3,
          shadowColor: primaryColor.withValues(alpha: 0.3),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  // Compatibility getter
  static ThemeData get lightTheme => getTheme(defaultPrimaryColor);
  static Color get primaryColor => defaultPrimaryColor;
}
