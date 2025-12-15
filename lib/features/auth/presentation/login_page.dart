import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _matriculaController = TextEditingController();
  final _vehicleModelController = TextEditingController();
  final _fleetCodeController = TextEditingController();

  bool _isLoading = false;
  bool _isLogin = true; 
  String _selectedRole = 'passenger'; 

  Future<void> _submit() async {
    setState(() => _isLoading = true);
    
    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      } else {
        if (_nameController.text.isEmpty) throw FirebaseAuthException(code: 'missing-field', message: 'Nome obrigatório.');
        
        if (_selectedRole == 'passenger') {
          if (_matriculaController.text.isEmpty) throw FirebaseAuthException(code: 'missing-field', message: 'Matrícula obrigatória.');
        } 
        else if (_selectedRole == 'driver') {
          if (_vehicleModelController.text.isEmpty) throw FirebaseAuthException(code: 'missing-field', message: 'Modelo do veículo obrigatório.');
          
          final settingsDoc = await FirebaseFirestore.instance.collection('settings').doc('config').get();
          final validCode = settingsDoc.exists ? (settingsDoc.data()?['fleetCode'] ?? 'GOV2025') : 'GOV2025';
          
          if (_fleetCodeController.text.trim() != validCode) {
             throw FirebaseAuthException(code: 'invalid-code', message: 'Código da Frota incorreto. Solicite ao Admin.');
          }
        }

        UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

        if (userCredential.user != null) {
          Map<String, dynamic> userData = {
            'name': _nameController.text.trim(),
            'email': _emailController.text.trim(),
            'role': _selectedRole,
            'created_at': FieldValue.serverTimestamp(),
          };

          if (_selectedRole == 'passenger') {
            userData['matricula'] = _matriculaController.text.trim();
          } else {
            userData['vehicleModel'] = _vehicleModelController.text.trim();
          }

          await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set(userData);
          await userCredential.user!.updateDisplayName(_nameController.text.trim());
        }
      }
    } on FirebaseAuthException catch (e) {
      String msg = e.message ?? "Erro desconhecido.";
      if (e.code == 'invalid-code') msg = e.message!;
      if (e.code == 'missing-field') msg = e.message!;
      
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo Area
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.local_shipping_rounded, size: 60, color: Color(0xFF1565C0)),
              ),
              const SizedBox(height: 24),
              const Text(
                "Bem-vindo ao FrotaGov", 
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))
              ),
              const SizedBox(height: 8),
              Text(
                _isLogin ? "Faça login para continuar" : "Crie sua conta para começar",
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              const SizedBox(height: 32),

              // Form Card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 5))
                  ]
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_isLogin) ...[
                      _buildTextField(controller: _nameController, label: "Nome Completo", icon: Icons.person),
                      const SizedBox(height: 20),
                      
                      Row(children: [
                        _buildRoleSelector("Passageiro", "passenger", Icons.person_outline),
                        const SizedBox(width: 12),
                        _buildRoleSelector("Motorista", "driver", Icons.drive_eta),
                      ]),
                      const SizedBox(height: 20),

                      if (_selectedRole == 'passenger')
                        _buildTextField(controller: _matriculaController, label: "Sua Matrícula/CPF", icon: Icons.badge, inputType: TextInputType.number),
                      
                      if (_selectedRole == 'driver') ...[
                        _buildTextField(controller: _vehicleModelController, label: "Modelo do Veículo", icon: Icons.directions_car),
                        const SizedBox(height: 16),
                        _buildTextField(controller: _fleetCodeController, label: "Código da Frota", icon: Icons.vpn_key),
                        const Padding(
                          padding: EdgeInsets.only(top: 8, left: 12),
                          child: Text("* Solicite o código ao seu gestor", style: TextStyle(fontSize: 12, color: Colors.grey)),
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],

                    _buildTextField(controller: _emailController, label: "E-mail", icon: Icons.email_outlined, inputType: TextInputType.emailAddress),
                    const SizedBox(height: 16),
                    _buildTextField(controller: _passwordController, label: "Senha", icon: Icons.lock_outline, isPassword: true),
                    
                    const SizedBox(height: 32),

                    SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        child: _isLoading 
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(_isLogin ? "ACESSAR" : "CRIAR CONTA"),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(_isLogin ? "Não tem uma conta? " : "Já possui conta? ", style: TextStyle(color: Colors.grey[700])),
                GestureDetector(
                  onTap: () => setState(() => _isLogin = !_isLogin),
                  child: Text(
                    _isLogin ? "Cadastre-se" : "Fazer Login", 
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1565C0)),
                  ),
                )
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({required TextEditingController controller, required String label, required IconData icon, bool isPassword = false, TextInputType inputType = TextInputType.text}) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword,
      keyboardType: inputType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
    );
  }

  Widget _buildRoleSelector(String label, String value, IconData icon) {
    final isSelected = _selectedRole == value;
    final primaryColor = const Color(0xFF1565C0);
    
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedRole = value),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? primaryColor.withOpacity(0.1) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? primaryColor : Colors.grey.shade200, 
              width: isSelected ? 2 : 1
            ),
          ),
          child: Column(children: [
            Icon(icon, color: isSelected ? primaryColor : Colors.grey.shade400),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(
              color: isSelected ? primaryColor : Colors.grey.shade600, 
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
            )),
          ]),
        ),
      ),
    );
  }
}