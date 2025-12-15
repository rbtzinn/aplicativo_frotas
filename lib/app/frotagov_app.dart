import 'package:flutter/material.dart';
// Importamos o AuthGate para ele ser a tela inicial
import '../features/auth/presentation/auth_gate.dart';

class FrotaGovApp extends StatelessWidget {
  const FrotaGovApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FrotaGov',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          primary: const Color(0xFF1565C0),
        ),
        useMaterial3: true,
        // Configuração bonita para os inputs em todo o app
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2)),
        ),
      ),
      home: const AuthGate(),
    );
  }
}