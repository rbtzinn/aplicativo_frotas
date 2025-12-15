import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:frota_app/features/frota/presentation/widgets/custom_app_header.dart';

class AdminFleetCodePage extends StatefulWidget {
  const AdminFleetCodePage({super.key});

  @override
  State<AdminFleetCodePage> createState() => _AdminFleetCodePageState();
}

class _AdminFleetCodePageState extends State<AdminFleetCodePage> {
  String _currentCode = "Carregando...";
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCode();
  }

  Future<void> _loadCode() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('settings').doc('config').get();
      if (doc.exists) {
        setState(() {
          _currentCode = doc.data()?['fleetCode'] ?? 'GOV2025';
          _isLoading = false;
        });
      } else {
        await FirebaseFirestore.instance.collection('settings').doc('config').set({'fleetCode': 'GOV2025'});
        setState(() {
          _currentCode = 'GOV2025';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro ao carregar: $e")));
    }
  }

  Future<void> _generateNewCode() async {
    setState(() => _isLoading = true);
    
    final random = Random();
    final number = random.nextInt(9000) + 1000;
    final chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    final letter = chars[random.nextInt(chars.length)];
    final newCode = "FROTA-$letter$number";

    try {
      await FirebaseFirestore.instance.collection('settings').doc('config').set(
        {'fleetCode': newCode}, 
        SetOptions(merge: true)
      );
      
      setState(() {
        _currentCode = newCode;
        _isLoading = false;
      });
      
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Novo código gerado!"), backgroundColor: Colors.green));
    } catch (e) {
      setState(() => _isLoading = false);
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro ao salvar: $e"), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA), // Fundo padrão moderno
      body: Column(
        children: [
          // --- NOVO CABEÇALHO ---
          const CustomAppHeader(
            title: "Segurança da Frota",
            subtitle: "Gerenciamento de acesso",
            showBackButton: true,
          ),

          // --- CONTEÚDO ---
          Expanded(
            child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 5))]
                    ),
                    child: const Icon(Icons.vpn_key, size: 60, color: Color(0xFF1565C0)),
                  ),
                  const SizedBox(height: 32),
                  
                  const Text(
                    "Código Atual para Motoristas",
                    style: TextStyle(fontSize: 16, color: Colors.grey, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 16),
                  
                  // CARD DO CÓDIGO
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: _currentCode));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Copiado!"), behavior: SnackBarBehavior.floating));
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.blue.shade100),
                        boxShadow: [
                          BoxShadow(color: Colors.blue.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))
                        ]
                      ),
                      child: Column(
                        children: [
                          Text(
                            _currentCode,
                            style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, letterSpacing: 3, color: Color(0xFF1565C0)),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(20)),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.copy, size: 14, color: Colors.blue),
                                SizedBox(width: 6),
                                Text("Toque para copiar", style: TextStyle(fontSize: 12, color: Colors.blue, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 48),
                  
                  // BOTÃO DE GERAR NOVO
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _generateNewCode,
                      icon: const Icon(Icons.refresh),
                      label: const Text("GERAR NOVO CÓDIGO"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent, 
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Atenção", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(
                                "O código anterior deixará de funcionar imediatamente.",
                                style: TextStyle(color: Colors.red.shade800, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}