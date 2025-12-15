import 'package:flutter/material.dart';

class CustomAppHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBackButton;
  final Widget? action; // Botão extra na direita (ex: Logout ou Filtro)

  const CustomAppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBackButton = true,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20, // Respeita a notch/status bar
        left: 24,
        right: 24,
        bottom: 30,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF1565C0), // Azul padrão da identidade
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)), // Curva suave
        boxShadow: [
          BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          // 1. BOTÃO DE VOLTAR (Condicional)
          if (showBackButton) ...[
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
              ),
            ),
            const SizedBox(width: 16),
          ],

          // 2. TÍTULO E SUBTÍTULO
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20, 
                    fontWeight: FontWeight.bold, 
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(fontSize: 13, color: Colors.blue.shade100),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),

          // 3. AÇÃO EXTRA (Opcional)
          if (action != null) ...[
            const SizedBox(width: 8),
            action!,
          ]
        ],
      ),
    );
  }
}