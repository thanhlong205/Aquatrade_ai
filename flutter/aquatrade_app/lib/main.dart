import 'package:flutter/material.dart';
import 'screens/aqua_front_web_view.dart';

void main() {
  runApp(const AquaTradeApp());
}

class AquaTradeApp extends StatelessWidget {
  const AquaTradeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AquaTrade AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3B82F6),
          primary: const Color(0xFF3B82F6),
        ),
        useMaterial3: true,
        cardTheme: const CardThemeData(
          surfaceTintColor: Colors.white,
          elevation: 2,
        ),
      ),
      home: const AquaFrontWebView(),
    );
  }
}

