import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:signature/signature.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../app/config/constants.dart';
import '../../data/connectivity_service.dart';
import '../../data/frota_api.dart';
import '../../data/offline_queue_storage.dart';
import '../../domain/tipo_viagem.dart';
import '../widgets/signature_pad.dart';
import '../widgets/time_button.dart';
import '../widgets/custom_app_header.dart';

class FrotaFormPage extends StatefulWidget {
  final Map<String, dynamic>? rideData;
  final String? rideId;

  const FrotaFormPage({super.key, this.rideData, this.rideId});

  @override
  State<FrotaFormPage> createState() => _FrotaFormPageState();
}

class _FrotaFormPageState extends State<FrotaFormPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  final _storage = OfflineQueueStorage();
  final _connectivity = ConnectivityService();
  late final _api = FrotaApi(AppConstants.scriptUrl);

  List<Map<String, dynamic>> _offlineQueue = [];
  
  // DADOS PREENCHIDOS AUTOMATICAMENTE
  String _motoristaNome = "";
  String _passageiroNome = ""; 
  String _passageiroMatricula = ""; 

  TipoViagem _tipoViagem = TipoViagem.ida;

  final _placaController = TextEditingController();
  final _kmInicialController = TextEditingController();
  final _kmFinalController = TextEditingController();
  final _origemController = TextEditingController();
  final _destinoController = TextEditingController();

  DateTime _dataViagem = DateTime.now();
  
  // 4 HORÁRIOS PARA IDA E VOLTA
  TimeOfDay _horaSaida = TimeOfDay.now();         
  TimeOfDay _horaChegada = TimeOfDay.now();       
  TimeOfDay _horaSaidaVolta = TimeOfDay.now();    
  TimeOfDay _horaChegadaVolta = TimeOfDay.now();  

  final SignatureController _driverSigController = SignatureController(penStrokeWidth: 3, penColor: Colors.black);
  final SignatureController _passengerSigController = SignatureController(penStrokeWidth: 3, penColor: Colors.black);

  @override
  void initState() {
    super.initState();
    _loadOfflineQueue();
    _loadDriverData();
    _preencherDadosDaCorrida();
  }

  void _preencherDadosDaCorrida() {
    if (widget.rideData != null) {
      _passageiroNome = widget.rideData!['passengerName'] ?? '';
      _passageiroMatricula = widget.rideData!['passengerMatricula'] ?? ''; 
      _origemController.text = widget.rideData!['origin'] ?? '';
      _destinoController.text = widget.rideData!['destination'] ?? '';
      
      String tipoStr = widget.rideData!['type'] ?? 'TipoViagem.ida';
      if (tipoStr.contains('idaEVolta')) {
        _tipoViagem = TipoViagem.idaEVolta;
      } else if (tipoStr.contains('volta')) {
        _tipoViagem = TipoViagem.volta;
      } else {
        _tipoViagem = TipoViagem.ida;
      }
    }
  }

  Future<void> _loadDriverData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        setState(() {
          _motoristaNome = doc.data()?['name'] ?? user.email;
        });
      }
    }
  }
  
  Future<void> _loadOfflineQueue() async {
    final queue = await _storage.load();
    if (!mounted) return;
    setState(() => _offlineQueue = queue);
  }

  Future<void> _processarEnvio() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preencha os campos obrigatórios.')));
      return;
    }

    if (_driverSigController.isEmpty || _passengerSigController.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ambos precisam assinar.')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      Uint8List? driverPng = await _driverSigController.toPngBytes();
      Uint8List? passengerPng = await _passengerSigController.toPngBytes();

      final dados = <String, dynamic>{
        "tripId": widget.rideId ?? DateTime.now().millisecondsSinceEpoch.toString(), 
        "tipoViagem": _tipoViagem == TipoViagem.idaEVolta ? "Ida e Volta" : "Só Ida",
        "motorista": _motoristaNome,
        "veiculoPlaca": _placaController.text.toUpperCase(),
        "passageiroNome": _passageiroNome,
        "passageiroMatricula": _passageiroMatricula, 
        "data": DateFormat('yyyy-MM-dd').format(_dataViagem),
        "origem": _origemController.text,
        "destino": _destinoController.text,
        "kmInicial": _kmInicialController.text,
        "kmFinal": _kmFinalController.text,
        "assinaturaMotorista": driverPng != null ? base64Encode(driverPng) : "",
        "assinaturaPassageiro": passengerPng != null ? base64Encode(passengerPng) : "",
        "horaSaida": _horaSaida.format(context),
        "horaChegada": _horaChegada.format(context),
        "horaSaidaVolta": _tipoViagem == TipoViagem.idaEVolta ? _horaSaidaVolta.format(context) : "",
        "horaChegadaVolta": _tipoViagem == TipoViagem.idaEVolta ? _horaChegadaVolta.format(context) : "",
      };

      final online = await _connectivity.isOnline();

      if (!online) {
        await _storage.save([..._offlineQueue, dados]);
        _exibirDialogo(true, "Sem internet. Corrida salva no celular.");
      } else {
        final ok = await _api.enviarCorrida(dados);
        if (!ok) throw Exception("Erro na resposta da API Google Sheets");
        
        if (widget.rideId != null) {
          await FirebaseFirestore.instance.collection('rides').doc(widget.rideId).update({'status': 'finished'});
        }
        
        _exibirDialogo(true, "Corrida registrada com sucesso!");
      }
    } catch (e) {
      _exibirDialogo(false, "Erro ao enviar: $e");
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  void _exibirDialogo(bool success, String msg) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Icon(success ? Icons.check_circle : Icons.error, color: success ? Colors.green : Colors.red, size: 50),
        title: Text(success ? "Concluído" : "Atenção"),
        content: Text(msg, textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx); 
              if (success) Navigator.pop(context); 
            },
            child: const Text("OK", style: TextStyle(fontWeight: FontWeight.bold))
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isRoundTrip = _tipoViagem == TipoViagem.idaEVolta;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA), // Fundo limpo
      body: Column(
        children: [
          // --- CABEÇALHO MODERNO ---
          const CustomAppHeader(
            title: "Finalizar Viagem",
            subtitle: "Preencha os dados do trajeto",
            showBackButton: true,
          ),
          
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              physics: const BouncingScrollPhysics(),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. HEADER: MOTORISTA E PASSAGEIRO
                    Row(
                      children: [
                        Expanded(child: _buildInfoTile("Motorista", _motoristaNome, Icons.drive_eta, const Color(0xFF1565C0))),
                        const SizedBox(width: 12),
                        Expanded(child: _buildInfoTile("Passageiro", _passageiroNome, Icons.person, Colors.orange)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    
                    // 2. TIPO E DATA (CARD DESTAQUE)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white, 
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                        border: Border.all(color: Colors.grey.shade200)
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isRoundTrip ? Colors.purple.shade50 : Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(20)
                            ),
                            child: Row(children: [
                              Icon(isRoundTrip ? Icons.sync_alt : Icons.arrow_forward, color: isRoundTrip ? Colors.purple : const Color(0xFF1565C0), size: 18),
                              const SizedBox(width: 8),
                              Text(isRoundTrip ? "IDA E VOLTA" : "SÓ IDA", style: TextStyle(fontWeight: FontWeight.bold, color: isRoundTrip ? Colors.purple : const Color(0xFF1565C0))),
                            ]),
                          ),
                          Row(
                            children: [
                              Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                              const SizedBox(width: 6),
                              Text(DateFormat('dd/MM/yyyy').format(_dataViagem), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey[800])),
                            ],
                          )
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 3. VEÍCULO E ROTA
                    _buildSectionTitle("Detalhes da Rota"),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: _cardDecoration(),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _placaController,
                            decoration: _inputDeco("Placa do Veículo", Icons.confirmation_number_outlined),
                            textCapitalization: TextCapitalization.characters,
                            validator: (v) => v!.isEmpty ? 'Placa obrigatória' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _origemController,
                            decoration: _inputDeco("Origem", Icons.my_location),
                            validator: (v) => v!.isEmpty ? 'Origem obrigatória' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _destinoController,
                            decoration: _inputDeco("Destino", Icons.flag_outlined),
                            validator: (v) => v!.isEmpty ? 'Destino obrigatório' : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 4. HORÁRIOS
                    _buildSectionTitle("Horários"),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: _cardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTimeRow("IDA", "Saída", _horaSaida, "Chegada", _horaChegada, (t) => setState(() => _horaSaida = t), (t) => setState(() => _horaChegada = t), Colors.blue),
                          if (isRoundTrip) ...[
                            Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Divider(color: Colors.grey.shade200)),
                            _buildTimeRow("VOLTA", "Retorno", _horaSaidaVolta, "Chegada Final", _horaChegadaVolta, (t) => setState(() => _horaSaidaVolta = t), (t) => setState(() => _horaChegadaVolta = t), Colors.purple),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 5. KM
                    _buildSectionTitle("Hodômetro"),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: _cardDecoration(),
                      child: Row(children: [
                        Expanded(child: TextFormField(
                          controller: _kmInicialController, 
                          decoration: _inputDeco("KM Inicial", Icons.speed),
                          keyboardType: TextInputType.number,
                          validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
                        )),
                        const SizedBox(width: 16),
                        Expanded(child: TextFormField(
                          controller: _kmFinalController, 
                          decoration: _inputDeco("KM Final", Icons.speed),
                          keyboardType: TextInputType.number,
                          validator: (v) => v!.isEmpty ? 'Obrigatório' : null,
                        )),
                      ]),
                    ),
                    
                    const SizedBox(height: 24),
                    _buildSectionTitle("Validação"),
                    SignaturePad(label: "Assinatura Motorista", controller: _driverSigController),
                    const SizedBox(height: 16),
                    SignaturePad(label: "Assinatura Passageiro", controller: _passengerSigController),
                    
                    const SizedBox(height: 40),
                    SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _processarEnvio,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1565C0), 
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 4,
                        ),
                        child: _isLoading 
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("FINALIZAR E ENVIAR RELATÓRIO", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGETS AUXILIARES DE ESTILO ---

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      border: Border.all(color: Colors.grey.shade100),
    );
  }

  InputDecoration _inputDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.grey[600]),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1565C0), width: 2)),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B))),
    );
  }

  Widget _buildInfoTile(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.1))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, size: 16, color: color), const SizedBox(width: 6), Text(title, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.bold))]),
          const SizedBox(height: 4),
          Text(value.isEmpty ? "N/A" : value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _buildTimeRow(String badge, String t1Label, TimeOfDay t1, String t2Label, TimeOfDay t2, Function(TimeOfDay) onT1, Function(TimeOfDay) onT2, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
          child: Text(badge, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 10)),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TimeButton(label: t1Label, time: t1, onSelect: onT1)), // Presumindo que TimeButton se adapta
          const SizedBox(width: 12),
          Expanded(child: TimeButton(label: t2Label, time: t2, onSelect: onT2)),
        ]),
      ],
    );
  }
}