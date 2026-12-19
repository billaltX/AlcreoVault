import 'package:flutter/material.dart';

/// Al Creoteco design system (AlcreoVault style): tokens + 6 palettes.
class Pal {
  final String id, name;
  final Color p, pd, ac;
  final List<Color> h;
  const Pal(this.id, this.name, this.p, this.pd, this.ac, this.h);
}

const List<Pal> kPalettes = [
  Pal('indigo', 'Indigo', Color(0xFF6366F1), Color(0xFF4F46E5), Color(0xFF8B5CF6), [Color(0xFF4F46E5), Color(0xFF7C3AED), Color(0xFF9333EA)]),
  Pal('emerald', 'Emerald', Color(0xFF10B981), Color(0xFF059669), Color(0xFF14B8A6), [Color(0xFF047857), Color(0xFF0D9488), Color(0xFF0891B2)]),
  Pal('ocean', 'Ocean', Color(0xFF0EA5E9), Color(0xFF0369A1), Color(0xFF3B82F6), [Color(0xFF0369A1), Color(0xFF2563EB), Color(0xFF4F46E5)]),
  Pal('rose', 'Rose', Color(0xFFF43F5E), Color(0xFFE11D48), Color(0xFFEC4899), [Color(0xFFBE123C), Color(0xFFDB2777), Color(0xFFC026D3)]),
  Pal('sunset', 'Sunset', Color(0xFFF59E0B), Color(0xFFD97706), Color(0xFFF97316), [Color(0xFFB45309), Color(0xFFEA580C), Color(0xFFDC2626)]),
  Pal('creoteco', 'Creoteco', Color(0xFF22D3EE), Color(0xFF0891B2), Color(0xFFE8232A), [Color(0xFF0F172A), Color(0xFF155E75), Color(0xFFE8232A)]),
];

Pal palById(String id) => kPalettes.firstWhere((p) => p.id == id, orElse: () => kPalettes.first);

/// Runtime colors — mutable on purpose (palette / dark mode switch live).
class C {
  static bool dark = true;
  static Color bg = const Color(0xFF0F172A);
  static Color card = const Color(0xFF1E293B);
  static Color tx = const Color(0xFFF1F5F9);
  static Color sub = const Color(0xFF94A3B8);
  static Color bd = const Color(0x12FFFFFF);
  static Color sf = const Color(0x09FFFFFF);
  static Color exp = const Color(0xFFFB7185);
  static Color pos = const Color(0xFF34D399);
  static Color inc = const Color(0xFF818CF8);
  static const Color warn = Color(0xFFF59E0B);
  static Color dead = const Color(0x21FB7185);
  static Color deadBd = const Color(0x61FB7185);
  static Color deadTx = const Color(0xFFFDA4AF);
  static Color p = const Color(0xFF6366F1);
  static Color pd = const Color(0xFF4F46E5);
  static Color ac = const Color(0xFF8B5CF6);
  static List<Color> h = const [Color(0xFF4F46E5), Color(0xFF7C3AED), Color(0xFF9333EA)];

  static void apply(bool isDark, Pal pal) {
    dark = isDark;
    if (isDark) {
      bg = const Color(0xFF0F172A);
      card = const Color(0xFF1E293B);
      tx = const Color(0xFFF1F5F9);
      sub = const Color(0xFF94A3B8);
      bd = const Color(0x12FFFFFF);
      sf = const Color(0x09FFFFFF);
      exp = const Color(0xFFFB7185);
      pos = const Color(0xFF34D399);
      inc = const Color(0xFF818CF8);
      dead = const Color(0x21FB7185);
      deadBd = const Color(0x61FB7185);
      deadTx = const Color(0xFFFDA4AF);
    } else {
      bg = const Color(0xFFF3F4F6);
      card = Colors.white;
      tx = const Color(0xFF1F2937);
      sub = const Color(0xFF6B7280);
      bd = const Color(0x0F000000);
      sf = const Color(0x08000000);
      exp = const Color(0xFFF43F5E);
      pos = const Color(0xFF10B981);
      inc = const Color(0xFF6366F1);
      dead = const Color(0xFFFFE4E8);
      deadBd = const Color(0xFFFDA4AF);
      deadTx = const Color(0xFFBE123C);
    }
    p = pal.p;
    pd = pal.pd;
    ac = pal.ac;
    h = pal.h;
  }

  /// "tint" = color at ~15% opacity behind the same color.
  static Color tint(Color c, [double a = .15]) => c.withValues(alpha: a);
}

ThemeData buildTheme(String lang) {
  final family = lang == 'ar' ? 'Cairo' : 'DMSans';
  final base = ThemeData(
    useMaterial3: true,
    brightness: C.dark ? Brightness.dark : Brightness.light,
    fontFamily: family,
    fontFamilyFallback: const ['Cairo', 'DMSans'],
    scaffoldBackgroundColor: C.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.p,
      brightness: C.dark ? Brightness.dark : Brightness.light,
      primary: C.p,
      surface: C.card,
      error: C.exp,
    ),
    splashFactory: InkSparkle.splashFactory,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.tx, displayColor: C.tx, fontFamily: family),
    textSelectionTheme: TextSelectionThemeData(cursorColor: C.p, selectionHandleColor: C.p),
  );
}
