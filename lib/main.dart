import 'package:flutter/material.dart';

import 'screens/demo_screen.dart';
import 'screens/gallery_scan_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/manual_input_screen.dart';
import 'screens/scan_screen.dart';

void main() {
  runApp(const InvoiceScannerApp());
}

class InvoiceScannerApp extends StatelessWidget {
  const InvoiceScannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00796B),
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: '電子發票掃描器',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        cardTheme: const CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            side: BorderSide(color: Color(0x1F000000)),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
          isDense: true,
        ),
      ),
      routes: {
        HomeScreen.route: (_) => const HomeScreen(),
        ScanScreen.route: (_) => const ScanScreen(),
        HistoryScreen.route: (_) => const HistoryScreen(),
        GalleryScanScreen.route: (_) => const GalleryScanScreen(),
        ManualInputScreen.route: (_) => const ManualInputScreen(),
        DemoScreen.route: (_) => const DemoScreen(),
      },
      home: const HomeScreen(),
    );
  }
}
