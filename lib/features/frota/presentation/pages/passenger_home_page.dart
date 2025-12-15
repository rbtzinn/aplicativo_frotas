import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/tipo_viagem.dart';
import '../widgets/type_button.dart';
import '../widgets/custom_app_header.dart'; 

class PassengerHomePage extends StatefulWidget {
  const PassengerHomePage({super.key});

  @override
  State<PassengerHomePage> createState() => _PassengerHomePageState();
}

class _PassengerHomePageState extends State<PassengerHomePage> {
  String _matricula = "000000";
  String _passengerName = "";

  final _origemController = TextEditingController();
  final _destinoController = TextEditingController();
  TipoViagem _tipoViagem = TipoViagem.ida;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists && mounted) {
          final data = doc.data() as Map<String, dynamic>;
          setState(() {
            _matricula = data['matricula'] ?? "000000";
            _passengerName = data['name'] ?? user.email ?? "Passageiro";
          });
        }
      } catch (e) {
        debugPrint("Erro ao carregar dados: $e");
      }
    }
  }

  void _abrirSelecaoDeMotorista() {
    if (_origemController.text.trim().isEmpty || _destinoController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Preencha origem e destino."), backgroundColor: Colors.orange));
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(blurRadius: 20, color: Colors.black12)]
            ),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 20),
                const Text("Selecione um Motorista", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Expanded(child: _DriverList(scrollController: controller, onDriverSelected: _criarSolicitacao)),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _criarSolicitacao(String driverId, String driverName) async {
    Navigator.pop(context);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('rides').add({
        'passengerId': user.uid,
        'passengerName': _passengerName,
        'passengerMatricula': _matricula,
        'origin': _origemController.text.trim(),
        'destination': _destinoController.text.trim(),
        'type': _tipoViagem.toString(),
        'status': 'pending', 
        'targetDriverId': driverId,
        'targetDriverName': driverName,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _limparFormulario();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Solicitação enviada!"), backgroundColor: Colors.green));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e")));
    }
  }

  void _limparFormulario() {
    setState(() {
      _origemController.clear();
      _destinoController.clear();
      _tipoViagem = TipoViagem.ida;
    });
  }

  Future<void> _cancelarViagem(String rideId) async {
    try { await FirebaseFirestore.instance.collection('rides').doc(rideId).delete(); } catch (e) { debugPrint("$e"); }
  }

  Future<void> _confirmarEmbarque(String rideId) async {
    try {
      await FirebaseFirestore.instance.collection('rides').doc(rideId).update({
        'status': 'in_progress',
        'startTime': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Erro ao iniciar."), backgroundColor: Colors.red));
    }
  }

  // --- DIALOG DE SAÍDA ESTILIZADO ---
  void _confirmLogout() {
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Column(
        children: [
          // --- CABEÇALHO PADRÃO ---
          CustomAppHeader(
            title: "Passageiro",
            subtitle: "Solicite sua viagem",
            showBackButton: false,
            action: IconButton(
              icon: const Icon(Icons.logout_rounded, color: Colors.white),
              onPressed: _confirmLogout,
              tooltip: "Sair",
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),

          // --- CONTEÚDO ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('rides')
                  .where('passengerId', isEqualTo: user.uid)
                  .where('status', whereIn: ['pending', 'accepted', 'in_progress'])
                  .limit(1)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text("Erro ao carregar status"));
                bool temViagemAtiva = snapshot.hasData && snapshot.data!.docs.isNotEmpty;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildProfileCard(),
                      const SizedBox(height: 24),
                      if (temViagemAtiva)
                        _buildActiveRideCard(snapshot.data!.docs.first)
                      else
                        _buildRequestForm(),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(16), 
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))]
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 24, backgroundColor: Colors.blue.shade50, child: const Icon(Icons.person, color: Color(0xFF1565C0))),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_passengerName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text("Matrícula: $_matricula", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildRequestForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 12),
          child: Text("Nova Solicitação", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1E293B))),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white, 
            borderRadius: BorderRadius.circular(20), 
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 15, offset: const Offset(0, 5))]
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: TripTypeButton(label: "Só Ida", type: TipoViagem.ida, icon: Icons.arrow_forward, selected: _tipoViagem, onSelect: (t) => setState(() => _tipoViagem = t))),
                  const SizedBox(width: 10),
                  Expanded(child: TripTypeButton(label: "Ida e Volta", type: TipoViagem.idaEVolta, icon: Icons.sync_alt, selected: _tipoViagem, onSelect: (t) => setState(() => _tipoViagem = t))),
                ],
              ),
              const SizedBox(height: 24),
              Stack(
                children: [
                  Positioned(left: 24, top: 40, bottom: 40, child: Container(width: 2, color: Colors.grey.shade200)),
                  Column(
                    children: [
                      TextFormField(
                        controller: _origemController,
                        decoration: InputDecoration(
                          labelText: "Onde você está?", 
                          prefixIcon: const Icon(Icons.my_location, size: 20), 
                          fillColor: Colors.grey.shade50, 
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _destinoController,
                        decoration: InputDecoration(
                          labelText: "Para onde vai?", 
                          prefixIcon: const Icon(Icons.location_on, color: Colors.redAccent, size: 20), 
                          fillColor: Colors.grey.shade50, 
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _abrirSelecaoDeMotorista,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  child: const Text("ENCONTRAR MOTORISTA", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveRideCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final status = data['status'];
    final driverName = data['targetDriverName'] ?? 'Motorista';
    final driverRealName = data['driverName'] ?? driverName;

    Color statusColor = status == 'pending' ? Colors.orange : (status == 'accepted' ? Colors.blue : Colors.green);
    String statusText = status == 'pending' ? "Aguardando Aceite" : (status == 'accepted' ? "Motorista a Caminho" : "Em Viagem");
    IconData statusIcon = status == 'pending' ? Icons.access_time_filled : (status == 'accepted' ? Icons.directions_car : Icons.verified);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: statusColor.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 8))]
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(statusIcon, color: statusColor, size: 18),
                const SizedBox(width: 8),
                Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          if (status == 'pending') ...[
            Text("Solicitando a:", style: TextStyle(color: Colors.grey[500], fontSize: 12)),
            const SizedBox(height: 4),
            Text(driverName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            LinearProgressIndicator(color: statusColor, backgroundColor: Colors.grey[100]),
            const SizedBox(height: 20),
            TextButton.icon(
              onPressed: () => _cancelarViagem(doc.id),
              icon: const Icon(Icons.close, size: 18),
              label: const Text("Cancelar Solicitação"),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
            )
          ],

          if (status == 'accepted') ...[
            Text(driverRealName, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            Text("Veículo a caminho", style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => _confirmarEmbarque(doc.id),
                icon: const Icon(Icons.check_circle),
                label: const Text("CONFIRMAR EMBARQUE"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              ),
            ),
          ],

          if (status == 'in_progress') ...[
             const Icon(Icons.emoji_transportation, size: 60, color: Colors.green),
             const SizedBox(height: 16),
             const Text("Viagem em andamento...", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
             const SizedBox(height: 10),
             LinearProgressIndicator(color: Colors.green, backgroundColor: Colors.green.shade50),
          ]
        ],
      ),
    );
  }
}

class _DriverList extends StatelessWidget {
  final ScrollController scrollController;
  final Function(String id, String name) onDriverSelected;

  const _DriverList({required this.scrollController, required this.onDriverSelected});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('rides').where('status', isEqualTo: 'accepted').snapshots(),
      builder: (context, rideSnapshot) {
        final Set<String> busyDriverIds = {};
        if (rideSnapshot.hasData) {
          for (var doc in rideSnapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            if (data['driverId'] != null) busyDriverIds.add(data['driverId']);
          }
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'driver').snapshots(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (!userSnapshot.hasData || userSnapshot.data!.docs.isEmpty) return const Center(child: Text("Nenhum motorista disponível."));

            final drivers = userSnapshot.data!.docs;
            return ListView.separated(
              controller: scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: drivers.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final doc = drivers[index];
                final data = doc.data() as Map<String, dynamic>;
                final driverId = doc.id;
                final name = data['name'] ?? 'Motorista';
                final isBusy = busyDriverIds.contains(driverId);

                return Opacity(
                  opacity: isBusy ? 0.6 : 1.0,
                  child: Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: CircleAvatar(backgroundColor: isBusy ? Colors.grey.shade100 : const Color(0xFF1565C0), child: Icon(Icons.person, color: isBusy ? Colors.grey : Colors.white)),
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(isBusy ? "Ocupado no momento" : "Disponível", style: TextStyle(color: isBusy ? Colors.red : Colors.green, fontSize: 12)),
                      trailing: isBusy ? null : const Icon(Icons.chevron_right, color: Colors.grey),
                      onTap: isBusy ? null : () => onDriverSelected(driverId, name),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}