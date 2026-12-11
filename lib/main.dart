import 'package:flutter/material.dart';
import 'screens/main_shell.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const BaantLoApp());
}

class BaantLoApp extends StatelessWidget {
  const BaantLoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BaantLo',
      theme: AppTheme.lightTheme,
      home: const MainShell(),
    );
  }
}
