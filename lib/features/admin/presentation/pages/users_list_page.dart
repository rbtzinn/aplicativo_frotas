import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Para copiar o link
import 'package:cloud_firestore/cloud_firestore.dart';

class UsersListPage extends StatelessWidget {
  final String? roleFilter; // 'driver', 'passenger', 'admin' ou null (todos)
  final String title;

  const UsersListPage({super.key, required this.roleFilter, required this.title});

  @override
  Widget build(BuildContext context) {
    // ATENÇÃO: Essa combinação de orderBy + where exige um ÍNDICE no Firebase
    Query query = FirebaseFirestore.instance.collection('users').orderBy('created_at', descending: true);
    
    if (roleFilter != null) {
      query = query.where('role', isEqualTo: roleFilter);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          // --- TRATAMENTO DE ERRO DE ÍNDICE ---
          if (snapshot.hasError) {
            String errorMsg = snapshot.error.toString();
            // Verifica se é erro de índice para ajudar
            bool isIndexError = errorMsg.contains("failed-precondition") || errorMsg.contains("requires an index");

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.warning_amber, size: 60, color: Colors.red),
                    const SizedBox(height: 16),
                    const Text(
                      "Erro de Índice do Firebase",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Para usar filtros e ordenação juntos, você precisa criar um índice no Firebase Console.",
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    if (isIndexError)
                      ElevatedButton.icon(
                        icon: const Icon(Icons.copy),
                        label: const Text("COPIAR LINK DO ERRO"),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                        onPressed: () {
                          // Copia o erro inteiro para achar o link
                          Clipboard.setData(ClipboardData(text: errorMsg));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Erro copiado! Cole no navegador.")),
                          );
                        },
                      ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(10),
                      color: Colors.grey.shade200,
                      height: 100,
                      child: SingleChildScrollView(
                        child: Text(errorMsg, style: const TextStyle(fontSize: 10, fontFamily: 'monospace')),
                      ),
                    )
                  ],
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.person_off, size: 60, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text("Nenhum usuário encontrado.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              return _buildUserTile(context, doc.id, data);
            },
          );
        },
      ),
    );
  }

  // --- WIDGET DO CARD DE USUÁRIO (COM BLOQUEIO VISUAL) ---
  Widget _buildUserTile(BuildContext context, String docId, Map<String, dynamic> data) {
    final role = data['role'] ?? 'user';
    final name = data['name'] ?? 'Sem Nome';
    final email = data['email'] ?? 'Sem Email';
    final isActive = data['isActive'] ?? true;
    final matricula = data['matricula'] ?? data['vehicleModel'] ?? '-';

    return Opacity(
      opacity: isActive ? 1.0 : 0.6,
      child: Container(
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
          border: Border.all(color: isActive ? Colors.grey.shade100 : Colors.red.shade100),
        ),
        child: ListTile(
          onTap: () => _showUserOptions(context, docId, data), // AÇÃO DE CLIQUE
          contentPadding: const EdgeInsets.all(12),
          leading: CircleAvatar(
            backgroundColor: isActive ? _getColorForRole(role).withOpacity(0.1) : Colors.grey.shade300,
            child: Icon(
              isActive ? _getIconForRole(role) : Icons.block, 
              color: isActive ? _getColorForRole(role) : Colors.grey[600]
            ),
          ),
          title: Text(
            name, 
            style: TextStyle(
              fontWeight: FontWeight.bold,
              decoration: isActive ? null : TextDecoration.lineThrough,
              color: isActive ? Colors.black87 : Colors.grey
            )
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isActive ? email : "Acesso Bloqueado", style: TextStyle(color: isActive ? Colors.grey[600] : Colors.red[300])),
              if (isActive && role == 'driver') Text("Veículo: $matricula", style: TextStyle(color: Colors.blue.shade700, fontSize: 12, fontWeight: FontWeight.bold)),
              if (isActive && role == 'passenger') Text("Matrícula: $matricula", style: TextStyle(color: Colors.orange.shade700, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          trailing: roleFilter == null 
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: _getColorForRole(role), borderRadius: BorderRadius.circular(8)),
                  child: Text(role.toUpperCase(), style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                )
              : null,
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
      isScrollControlled: true, // Para acomodar melhor o conteúdo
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

              // 2. BOTÃO BLOQUEAR/ATIVAR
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
                    Navigator.pop(ctx); 
                    _showBlockConfirmation(context, docId, name, val);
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
    
    final nameController = TextEditingController(text: data['name']);
    final matriculaController = TextEditingController(text: data['matricula']);
    final vehicleController = TextEditingController(text: data['vehicleModel']);
    
    String selectedRole = data['role'] ?? 'passenger';

    showDialog(
      context: context,
      barrierDismissible: true, // PERMITE SAIR CLICANDO FORA (OVERLAY)
      builder: (ctx) {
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
      barrierDismissible: true, // PERMITE SAIR CLICANDO FORA
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(newStatus ? "Reativar Usuário?" : "Bloquear Usuário?"),
        content: Text(
          newStatus 
          ? "Tem certeza que deseja permitir o acesso de $name novamente?" 
          : "Tem certeza que deseja bloquear o acesso de $name?"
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
                // erro silencioso ou log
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