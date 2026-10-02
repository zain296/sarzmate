import 'package:flutter/material.dart';
import 'features/board_ui/local_board_screen.dart';

void main() {
  runApp(const SarzMateApp());
}

class SarzMateApp extends StatelessWidget {
  const SarzMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SarzMate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF2E7D32),
        useMaterial3: true,
      ),
      home: const LocalBoardScreen(),
    );
  }
}