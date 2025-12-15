import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'frota_form_page.dart';
import '../widgets/custom_app_header.dart'; // Importe o widget

class DriverHomePage extends StatelessWidget {
  const DriverHomePage({super.key});

  Future<void> _aceitarCorrida(BuildContext context, String rideId, Map<String, dynamic> rideData) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('rides').doc(rideId).update({
        'status': 'accepted',
        'driverId': user.uid,
        'driverName': user.displayName ?? 'Motorista',
        'acceptedAt': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            icon: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.blue.shade50, shape: BoxShape.circle),
              child: const Icon(Icons.location_on, color: Color(0xFF1565C0), size: 32),
            ),
            title: const Text("Corrida Aceita!", style: TextStyle(fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Vá buscar ${rideData['passengerName'] ?? 'Passageiro'}.", textAlign: TextAlign.center),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                  child: const Text(
                    "O formulário será liberado quando o passageiro confirmar o embarque no app dele.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ),
            actions: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text("ENTENDIDO"),
                ),
              )
            ],
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e"), backgroundColor: Colors.red));
    }
  }

  Future<void> _recusarCorrida(String rideId) async {
    await FirebaseFirestore.instance.collection('rides').doc(rideId).delete();
  }

  void _irParaFormulario(BuildContext context, String rideId, Map<String, dynamic> rideData) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => FrotaFormPage(rideData: rideData, rideId: rideId)),
    );
  }

  // --- DIALOG DE SAÍDA ESTILIZADO ---
  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Colors.redAccent, size: 28),
            SizedBox(width: 12),
            Text("Sair do App", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          "Tem certeza que deseja desconectar sua conta?",
          style: TextStyle(fontSize: 16),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("CANCELAR", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              FirebaseAuth.instance.signOut();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text("SAIR AGORA", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  String _formatarTipoViagem(dynamic tipo) {
    final t = tipo.toString();
    if (t.contains('idaEVolta')) return 'Ida e Volta';
    if (t.contains('volta')) return 'Só Volta';
    return 'Só Ida';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text("Faça login novamente")));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Column(
        children: [
          // --- NOVO CABEÇALHO ---
          CustomAppHeader(
            title: "Painel do Motorista",
            subtitle: "Gerencie suas corridas",
            showBackButton: false,
            action: IconButton(
              icon: const Icon(Icons.logout_rounded, color: Colors.white),
              onPressed: () => _confirmLogout(context), // CHAMA O DIALOG
              tooltip: "Sair",
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),

          // --- CONTEÚDO ---
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // SEÇÃO DE STATUS ATUAL
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('rides')
                        .where('driverId', isEqualTo: user.uid)
                        .where('status', whereIn: ['accepted', 'in_progress'])
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();

                      final doc = snapshot.data!.docs.first;
                      final data = doc.data() as Map<String, dynamic>;
                      final status = data['status'];
                      final passengerName = data['passengerName'] ?? "Passageiro";

                      // CARD: AGUARDANDO PASSAGEIRO
                      if (status == 'accepted') {
                        return Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [Colors.orange.shade400, Colors.orange.shade700], begin: Alignment.topLeft, end: Alignment.bottomRight),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))]
                              ),
                              child: Column(
                                children: [
                                  const Icon(Icons.location_searching, size: 40, color: Colors.white),
                                  const SizedBox(height: 16),
                                  const Text("BUSCANDO PASSAGEIRO", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                                  const SizedBox(height: 8),
                                  Text("Vá até $passengerName", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                                  const SizedBox(height: 20),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                                    child: const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.info_outline, color: Colors.white, size: 20),
                                        SizedBox(width: 8),
                                        Flexible(child: Text("Aguarde o passageiro confirmar o embarque.", style: TextStyle(color: Colors.white, fontSize: 13))),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 30),
                          ],
                        );
                      }

                      // CARD: EM VIAGEM (AÇÃO NECESSÁRIA)
                      if (status == 'in_progress') {
                        return Column(
                          children: [
                            GestureDetector(
                              onTap: () => _irParaFormulario(context, doc.id, data),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(colors: [Color(0xFF43A047), Color(0xFF2E7D32)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))]
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                                          child: const Icon(Icons.directions_car, color: Colors.white, size: 24),
                                        ),
                                        const SizedBox(width: 12),
                                        const Text("VIAGEM EM ANDAMENTO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    Text("Passageiro: $passengerName", style: const TextStyle(color: Colors.white, fontSize: 16)),
                                    const SizedBox(height: 24),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text("ABRIR FORMULÁRIO", style: TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold)),
                                          SizedBox(width: 8),
                                          Icon(Icons.arrow_forward, color: Color(0xFF2E7D32), size: 18),
                                        ],
                                      ),
                                    )
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 30),
                          ],
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),

                  // SEÇÃO DE NOVAS SOLICITAÇÕES
                  const Text("Novas Solicitações", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1E293B))),
                  const SizedBox(height: 16),

                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('rides')
                        .where('status', isEqualTo: 'pending')
                        .where('targetDriverId', isEqualTo: user.uid)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(40),
                          width: double.infinity,
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                          child: Column(
                            children: [
                              Icon(Icons.notifications_off_outlined, size: 48, color: Colors.grey.shade300),
                              const SizedBox(height: 16),
                              const Text("Nenhum chamado pendente", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: snapshot.data!.docs.length,
                        itemBuilder: (context, index) {
                          final doc = snapshot.data!.docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          return _buildRequestCard(context, doc.id, data);
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestCard(BuildContext context, String rideId, Map<String, dynamic> data) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(radius: 20, backgroundColor: Colors.blue.shade50, child: const Icon(Icons.person, color: Color(0xFF1565C0), size: 20)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data['passengerName'] ?? 'Passageiro', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text("Matrícula: ${data['passengerMatricula'] ?? '-'}", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: const Text("NOVO", style: TextStyle(color: Colors.orange, fontSize: 10, fontWeight: FontWeight.bold)),
                    )
                  ],
                ),
                const Divider(height: 32),
                
                // ROTA
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        const Icon(Icons.circle, size: 10, color: Colors.blue),
                        Container(width: 2, height: 25, color: Colors.grey.shade200),
                        const Icon(Icons.location_on, size: 12, color: Colors.redAccent),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data['origin'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w500)),
                          const SizedBox(height: 16),
                          Text(data['destination'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                
                // TIPO
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.merge_type, size: 14, color: Colors.grey[700]),
                      const SizedBox(width: 6),
                      Text(_formatarTipoViagem(data['type']), style: TextStyle(color: Colors.grey[800], fontSize: 12, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // BOTÕES DE AÇÃO (Rodapé do Card)
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _recusarCorrida(rideId),
                    borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(16)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      alignment: Alignment.center,
                      child: const Text("RECUSAR", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
                Container(width: 1, height: 40, color: Colors.grey.shade300),
                Expanded(
                  child: InkWell(
                    onTap: () => _aceitarCorrida(context, rideId, data),
                    borderRadius: const BorderRadius.only(bottomRight: Radius.circular(16)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      alignment: Alignment.center,
                      child: const Text("ACEITAR CORRIDA", style: TextStyle(color: Color(0xFF1565C0), fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}