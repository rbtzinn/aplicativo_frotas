import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:frota_app/features/admin/presentation/pages/admin_fleet_code_page.dart';
import 'package:frota_app/features/admin/presentation/pages/rides_history_page.dart';
import 'package:frota_app/features/admin/presentation/pages/users_list_page.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Painel Admin", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(user?.email ?? "Administrador", style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.normal)),
          ],
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.red.shade50, shape: BoxShape.circle),
              child: const Icon(Icons.logout, color: Colors.redAccent, size: 20),
            ),
            onPressed: () => FirebaseAuth.instance.signOut(),
            tooltip: "Sair",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Erro ao carregar dados"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final docs = snapshot.data!.docs;
          final totalUsers = docs.length;
          final drivers = docs.where((d) => d['role'] == 'driver').length;
          final passengers = docs.where((d) => d['role'] == 'passenger').length;
          final admins = docs.where((d) => d['role'] == 'admin').length;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text("Visão Geral", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
              const SizedBox(height: 15),
              
              // GRID MODERNO
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                shrinkWrap: true,
                // CORREÇÃO AQUI: Mudamos de 1.5 para 1.25 para dar mais altura ao card
                childAspectRatio: 1.25, 
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStatCard(context, "Motoristas", drivers.toString(), Icons.drive_eta, Colors.blue, 'driver'),
                  _buildStatCard(context, "Passageiros", passengers.toString(), Icons.people, Colors.orange, 'passenger'),
                  _buildStatCard(context, "Admins", admins.toString(), Icons.security, Colors.redAccent, 'admin'),
                  _buildStatCard(context, "Total", totalUsers.toString(), Icons.bar_chart, Colors.teal, null),
                ],
              ),

              const SizedBox(height: 30),
              
              const Text("Gerenciamento", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
              const SizedBox(height: 15),
              
              Row(
                children: [
                  Expanded(child: _buildActionCard(context, "Código Frota", Icons.vpn_key, Colors.purple, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminFleetCodePage())))),
                  const SizedBox(width: 16),
                  Expanded(child: _buildActionCard(context, "Histórico", Icons.history, Colors.indigo, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RidesHistoryPage())))),
                ],
              ),

              const SizedBox(height: 30),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Novos Usuários", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                  TextButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UsersListPage(roleFilter: null, title: 'Todos os Usuários'))), 
                    child: const Text("Ver Todos")
                  )
                ],
              ),
              const SizedBox(height: 8),
              
              ...docs.take(5).map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return _buildUserTile(data);
              }).toList(),
              
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value, IconData icon, Color color, String? roleFilter) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UsersListPage(roleFilter: roleFilter, title: title == "Total" ? "Todos os Usuários" : title))),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))],
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 24), // Aumentei um pouco o icone
            ),
            // CORREÇÃO: Coloquei Column para garantir que o texto não empurre demais
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FittedBox garante que o número diminua se for muito grande
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
                ),
                Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 30),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildUserTile(Map<String, dynamic> data) {
    final role = data['role'] ?? 'user';
    final name = data['name'] ?? 'Sem Nome';
    final email = data['email'] ?? '';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getColorForRole(role).withOpacity(0.1),
          child: Icon(_getIconForRole(role), color: _getColorForRole(role), size: 20),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(email, style: const TextStyle(fontSize: 12)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: _getColorForRole(role).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Text(role.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _getColorForRole(role))),
        ),
      ),
    );
  }

  Color _getColorForRole(String role) {
    switch (role) {
      case 'admin': return Colors.redAccent;
      case 'driver': return Colors.blue;
      case 'passenger': return Colors.orange;
      default: return Colors.grey;
    }
  }

  IconData _getIconForRole(String role) {
    switch (role) {
      case 'admin': return Icons.security;
      case 'driver': return Icons.drive_eta;
      case 'passenger': return Icons.person;
      default: return Icons.help_outline;
    }
  }
}