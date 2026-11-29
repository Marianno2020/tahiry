import 'package:flutter/material.dart';

const kBleu = Color(0xFF0D47A1);
const kBleuClair = Color(0xFFE3F0FF);
const kVert = Color(0xFF2E7D32);
const kOrange = Color(0xFFEF6C00);
const kRouge = Color(0xFFD32F2F);
const kRoseRupture = Color(0xFFFDE7E9);

ThemeData tahiryTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: kBleu, primary: kBleu),
    scaffoldBackgroundColor: Colors.white,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFB0C4DE)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      indicatorColor: kBleuClair,
    ),
  );
}
