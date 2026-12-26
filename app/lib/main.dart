import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api.dart';
import 'core/widgets.dart';
import 'features/auth.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: brand, primary: brand), useMaterial3: true);
    return MaterialApp(
      title: 'محفظتي',
      debugShowCheckedModeBanner: false,
      navigatorKey: nav,
      theme: theme.copyWith(
        textTheme: GoogleFonts.cairoTextTheme(theme.textTheme),
        scaffoldBackgroundColor: const Color(0xFFF1F5F5),
        inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52))),
      ),
      builder: (_, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const AuthScreen(),
    );
  }
}
