import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/scanner/presentation/scanner_screen.dart';

void main() {
  runApp(const ProviderScope(child: PokemonOcrApp()));
}

class PokemonOcrApp extends StatelessWidget {
  const PokemonOcrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pokemon OCR Scanner',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
        useMaterial3: true,
      ),
      home: const ScannerScreen(),
    );
  }
}
