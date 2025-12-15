import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_page.dart';
import '../../admin/presentation/admin_home_page.dart';
import '../../frota/presentation/pages/driver_home_page.dart'; // MUDOU AQUI
import '../../frota/presentation/pages/passenger_home_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (!snapshot.hasData) {
          return const LoginPage();
        }

        User user = snapshot.data!;
        
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
              // Tela de fallback (se deletar o user do firestore na mão, por exemplo)
              return const LoginPage(); 
            }

            final data = userSnapshot.data!.data() as Map<String, dynamic>;
            final role = data['role'] ?? 'passenger'; 

            if (role == 'admin') {
              return const AdminHomePage();
            } else if (role == 'driver') {
              // MUDOU AQUI: Motorista vai para a LISTA de chamados
              return const DriverHomePage();
            } else {
              return const PassengerHomePage();
            }
          },
        );
      },
    );
  }
}