import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Código "Secreto" para permitir cadastro de motoristas
  // Em um app real, isso poderia vir de uma Configuração Remota (Firebase Remote Config)
  static const String CODIGO_FROTA = "FROTA2025"; 

  // --- LOGIN ---
  Future<String?> login(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(), 
        password: password.trim()
      );
      User? user = result.user;

      if (user != null) {
        // Busca o perfil para saber se é admin, motorista ou passageiro
        DocumentSnapshot doc = await _db.collection('users').doc(user.uid).get();
        if (doc.exists) {
          return doc.get('role'); // Retorna: 'admin', 'motorista', 'passageiro'
        }
      }
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return 'Usuário não encontrado.';
      if (e.code == 'wrong-password') return 'Senha incorreta.';
      return 'Erro: ${e.message}';
    } catch (e) {
      return 'Erro desconhecido: $e';
    }
  }

  // --- CADASTRO ---
  Future<String?> cadastrarUsuario({
    required String email, 
    required String password, 
    required String nome, 
    required String role, // 'motorista' ou 'passageiro'
    String? codigoFrota, // Obrigatório se for motorista
  }) async {
    
    // 1. Validação de Segurança para Motoristas
    if (role == 'motorista') {
      if (codigoFrota != CODIGO_FROTA) {
        return "Código da Frota inválido. Solicite ao gestor.";
      }
    }

    try {
      // 2. Cria o usuário no Firebase Auth
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), 
        password: password.trim()
      );
      
      // 3. Salva os dados extras no Firestore
      await _db.collection('users').doc(result.user!.uid).set({
        'nome': nome,
        'email': email.trim(),
        'role': role, 
        'criadoEm': FieldValue.serverTimestamp(),
        // Se for passageiro, pode ter departamento. Se motorista, pode ter CNH.
        // Adicionaremos campos genéricos depois.
      });

      return null; // Null significa Sucesso
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') return 'Este e-mail já está cadastrado.';
      if (e.code == 'weak-password') return 'A senha é muito fraca.';
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  // --- DESLOGAR ---
  Future<void> logout() async {
    await _auth.signOut();
  }
  
  // --- CHECAR SE JÁ ESTÁ LOGADO ---
  User? getCurrentUser() {
    return _auth.currentUser;
  }
}