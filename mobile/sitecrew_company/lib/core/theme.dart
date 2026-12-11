import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Palette {
  static const night = Color(0xFF12161F);
  static const nightSoft = Color(0xFF1C2330);
  static const paper = Color(0xFFF3EFE8);
  static const paperDeep = Color(0xFFE7E0D6);
  static const card = Color(0xFFFFFCF7);
  static const ink = Color(0xFF1A1C22);
  static const mute = Color(0xFF746C62);
  static const faint = Color(0xFF9A9186);
  static const line = Color(0xFFE4DBD0);
  static const copper = Color(0xFFC65A2E);
  static const copperDeep = Color(0xFF8C3A18);
  static const copperSoft = Color(0xFFF6E4D8);
  static const moss = Color(0xFF1B7A4C);
  static const mossSoft = Color(0xFFE4F3EA);
  static const rose = Color(0xFF9E2F2B);
  static const roseSoft = Color(0xFFF8E7E4);
  static const goldSoft = Color(0xFFF8EED9);
}

class AppType {
  static TextStyle display(double size, Color color) {
    return GoogleFonts.syne(
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color,
      height: 1.02,
      letterSpacing: -0.8,
    );
  }

  static TextStyle text(
    double size,
    Color color, {
    FontWeight weight = FontWeight.w500,
    double height = 1.35,
    double tracking = 0,
  }) {
    return GoogleFonts.outfit(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: tracking,
    );
  }
}

ThemeData buildDeskTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: Palette.paper,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    colorScheme: const ColorScheme.light(
      primary: Palette.night,
      onPrimary: Colors.white,
      surface: Palette.card,
      onSurface: Palette.ink,
    ),
    dividerColor: Palette.line,
  );

  return base.copyWith(
    textTheme: GoogleFonts.outfitTextTheme(base.textTheme).apply(
      bodyColor: Palette.ink,
      displayColor: Palette.ink,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Palette.paper,
      hintStyle: AppType.text(15, Palette.faint),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Palette.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Palette.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Palette.copper, width: 1.4),
      ),
    ),
  );
}
