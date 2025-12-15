import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// Certifique-se que estes imports apontam para os arquivos corretos no seu projeto
import 'pages/admin_fleet_code_page.dart';
import 'pages/users_list_page.dart';
import 'pages/rides_history_page.dart';

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  // --- AÇÃO DE LOGOUT COM CONFIRMAÇÃO ---
  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Sair do Sistema"),
        content: const Text("Tem certeza que deseja fazer logout?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("CANCELAR", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              FirebaseAuth.instance.signOut();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text("SAIR"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').orderBy('created_at', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Erro ao carregar dados"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final docs = snapshot.data!.docs;
          final totalUsers = docs.length;
          final drivers = docs.where((d) => d['role'] == 'driver').length;
          final passengers = docs.where((d) => d['role'] == 'passenger').length;
          final admins = docs.where((d) => d['role'] == 'admin').length;

          return Column(
            children: [
              // 1. CABEÇALHO PERSONALIZADO
              _buildHeader(context, user),

              // 2. CONTEÚDO ROLÁVEL
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  physics: const BouncingScrollPhysics(),
                  children: [
                    
                    // --- SEÇÃO: VISÃO GERAL ---
                    _buildSectionTitle("Visão Geral", Icons.analytics_outlined),
                    const SizedBox(height: 16),
                    
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      shrinkWrap: true,
                      childAspectRatio: 1.1,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildStatCard(context, "Motoristas", drivers.toString(), Icons.drive_eta, Colors.blue, 'driver'),
                        _buildStatCard(context, "Passageiros", passengers.toString(), Icons.people, Colors.orange, 'passenger'),
                        _buildStatCard(context, "Admins", admins.toString(), Icons.security, Colors.redAccent, 'admin'),
                        _buildStatCard(context, "Total", totalUsers.toString(), Icons.bar_chart, Colors.teal, null),
                      ],
                    ),

                    const SizedBox(height: 32),
                    
                    // --- SEÇÃO: GERENCIAMENTO ---
                    _buildSectionTitle("Gerenciamento", Icons.tune),
                    const SizedBox(height: 16),
                    
                    Row(
                      children: [
                        Expanded(child: _buildActionCard(context, "Código Frota", Icons.vpn_key, Colors.purple, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminFleetCodePage())))),
                        const SizedBox(width: 16),
                        Expanded(child: _buildActionCard(context, "Histórico", Icons.history, Colors.indigo, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RidesHistoryPage())))),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // --- SEÇÃO: NOVOS USUÁRIOS ---
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSectionTitle("Novos Usuários", Icons.person_add_alt),
                        TextButton.icon(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UsersListPage(roleFilter: null, title: 'Todos os Usuários'))), 
                          icon: const Icon(Icons.arrow_forward, size: 16),
                          label: const Text("Ver Todos"),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF1565C0),
                            textStyle: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 8),
                    
                    if (docs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20.0),
                        child: Center(child: Text("Nenhum usuário cadastrado.", style: TextStyle(color: Colors.grey))),
                      ),

                    ...docs.take(5).map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return _buildUserTile(context, doc.id, data);
                    }).toList(),
                    
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- WIDGET DO CABEÇALHO ---
  Widget _buildHeader(BuildContext context, User? user) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20,
        left: 24,
        right: 24,
        bottom: 30,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF1565C0),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [
          BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.admin_panel_settings, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Painel Admin",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                Text(
                  user?.email ?? "Administrador",
                  style: TextStyle(fontSize: 13, color: Colors.blue.shade100),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _confirmLogout(context), // CHAMA A CONFIRMAÇÃO
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            tooltip: "Sair",
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF1565C0)),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18, 
            fontWeight: FontWeight.bold, 
            color: Color(0xFF1E293B),
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value, IconData icon, Color color, String? roleFilter) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UsersListPage(roleFilter: roleFilter, title: title == "Total" ? "Todos os Usuários" : title))),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: color.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 5))],
          border: Border.all(color: Colors.grey.shade100),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 24),
            ),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: color)),
                  ),
                  Text(
                    title, 
                    style: TextStyle(fontSize: 13, color: Colors.grey[600], fontWeight: FontWeight.w600),
                    maxLines: 1, 
                    overflow: TextOverflow.ellipsis
                  ),
                ],
              ),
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
          boxShadow: [BoxShadow(color: color.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 32),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildUserTile(BuildContext context, String docId, Map<String, dynamic> data) {
    final role = data['role'] ?? 'user';
    final name = data['name'] ?? 'Sem Nome';
    final email = data['email'] ?? '';
    final isActive = data['isActive'] ?? true;
    
    return Opacity(
      opacity: isActive ? 1.0 : 0.6,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.grey.shade100, 
          borderRadius: BorderRadius.circular(16), 
          border: Border.all(color: isActive ? Colors.grey.shade100 : Colors.red.shade100),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))]
        ),
        child: ListTile(
          onTap: () => _showUserOptions(context, docId, data), // Passando todos os dados agora
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: CircleAvatar(
            backgroundColor: isActive ? _getColorForRole(role).withOpacity(0.1) : Colors.grey.shade300,
            child: Icon(
              isActive ? _getIconForRole(role) : Icons.block, 
              color: isActive ? _getColorForRole(role) : Colors.grey[600], 
              size: 22
            ),
          ),
          title: Text(
            name, 
            style: TextStyle(
              fontWeight: FontWeight.bold, 
              fontSize: 15,
              decoration: isActive ? null : TextDecoration.lineThrough,
              color: isActive ? Colors.black87 : Colors.grey
            )
          ),
          subtitle: Text(isActive ? email : "Acesso Bloqueado", style: TextStyle(fontSize: 13, color: isActive ? Colors.grey[600] : Colors.red[300]), overflow: TextOverflow.ellipsis),
          trailing: isActive 
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: _getColorForRole(role).withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(
                  role.toUpperCase(), 
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _getColorForRole(role), letterSpacing: 0.5)
                ),
              )
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(20)),
                child: const Text("BLOQUEADO", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.red)),
              ),
        ),
      ),
    );
  }

  // --- MODAL DE OPÇÕES DO USUÁRIO ---
  void _showUserOptions(BuildContext context, String docId, Map<String, dynamic> data) {
    final name = data['name'] ?? 'Usuário';
    final currentStatus = data['isActive'] ?? true;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),
              Text("Gerenciar $name", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              
              // 1. BOTÃO EDITAR
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.blue.shade50, shape: BoxShape.circle),
                  child: const Icon(Icons.edit, color: Colors.blue),
                ),
                title: const Text("Editar Dados", style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text("Nome, função, matrícula, etc."),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditUserDialog(context, docId, data);
                },
              ),
              
              const Divider(height: 24),

              // 2. BOTÃO BLOQUEAR/ATIVAR (Com Confirmação)
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: currentStatus ? Colors.red.shade50 : Colors.green.shade50, shape: BoxShape.circle),
                  child: Icon(currentStatus ? Icons.block : Icons.check_circle, color: currentStatus ? Colors.red : Colors.green),
                ),
                title: Text(currentStatus ? "Bloquear Acesso" : "Reativar Acesso", style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(currentStatus ? "Impedir login no app." : "Permitir login novamente."),
                trailing: Switch(
                  value: currentStatus,
                  activeColor: Colors.green,
                  inactiveThumbColor: Colors.red,
                  onChanged: (val) {
                    Navigator.pop(ctx); // Fecha o modal
                    _showBlockConfirmation(context, docId, name, val); // Pede confirmação
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      }
    );
  }

  // --- DIALOG DE EDIÇÃO ---
  void _showEditUserDialog(BuildContext context, String docId, Map<String, dynamic> data) {
    final _formKey = GlobalKey<FormState>();
    
    // Controllers com dados atuais
    final nameController = TextEditingController(text: data['name']);
    final matriculaController = TextEditingController(text: data['matricula']);
    final vehicleController = TextEditingController(text: data['vehicleModel']);
    
    String selectedRole = data['role'] ?? 'passenger';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        // StatefulBuilder para atualizar o dialog quando mudar o Role (Dropdown)
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text("Editar Usuário"),
              content: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(labelText: "Nome Completo", border: OutlineInputBorder()),
                        validator: (v) => v!.isEmpty ? 'Nome obrigatório' : null,
                      ),
                      const SizedBox(height: 16),
                      
                      DropdownButtonFormField<String>(
                        value: selectedRole,
                        decoration: const InputDecoration(labelText: "Função / Cargo", border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(value: 'passenger', child: Row(children: [Icon(Icons.person, color: Colors.orange, size: 18), SizedBox(width: 8), Text("Passageiro")])),
                          DropdownMenuItem(value: 'driver', child: Row(children: [Icon(Icons.drive_eta, color: Colors.blue, size: 18), SizedBox(width: 8), Text("Motorista")])),
                          DropdownMenuItem(value: 'admin', child: Row(children: [Icon(Icons.security, color: Colors.red, size: 18), SizedBox(width: 8), Text("Administrador")])),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => selectedRole = val);
                        },
                      ),
                      const SizedBox(height: 16),

                      // Campos dinâmicos baseados na role
                      if (selectedRole == 'passenger')
                        TextFormField(
                          controller: matriculaController,
                          decoration: const InputDecoration(labelText: "Matrícula", border: OutlineInputBorder()),
                        ),

                      if (selectedRole == 'driver')
                        TextFormField(
                          controller: vehicleController,
                          decoration: const InputDecoration(labelText: "Modelo do Veículo", border: OutlineInputBorder()),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text("CANCELAR", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      try {
                        await FirebaseFirestore.instance.collection('users').doc(docId).update({
                          'name': nameController.text.trim(),
                          'role': selectedRole,
                          // Só atualiza os campos relevantes, mantendo o banco limpo
                          if (selectedRole == 'passenger') 'matricula': matriculaController.text.trim(),
                          if (selectedRole == 'driver') 'vehicleModel': vehicleController.text.trim(),
                        });
                        if (context.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Dados atualizados!"), backgroundColor: Colors.green));
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro ao salvar: $e")));
                      }
                    }
                  },
                  child: const Text("SALVAR"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- CONFIRMAÇÃO DE BLOQUEIO ---
  void _showBlockConfirmation(BuildContext context, String docId, String name, bool newStatus) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(newStatus ? "Reativar Usuário?" : "Bloquear Usuário?"),
        content: Text(
          newStatus 
          ? "Tem certeza que deseja permitir que $name acesse o sistema novamente?" 
          : "Tem certeza que deseja bloquear o acesso de $name? Ele será desconectado se estiver online."
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("CANCELAR"),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await FirebaseFirestore.instance.collection('users').doc(docId).update({
                  'isActive': newStatus
                });
                if(context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(newStatus ? "Usuário reativado!" : "Usuário bloqueado."),
                      backgroundColor: newStatus ? Colors.green : Colors.red,
                    )
                  );
                }
              } catch (e) {
                // erro
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: newStatus ? Colors.green : Colors.red,
              foregroundColor: Colors.white
            ),
            child: Text(newStatus ? "ATIVAR" : "BLOQUEAR"),
          ),
        ],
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