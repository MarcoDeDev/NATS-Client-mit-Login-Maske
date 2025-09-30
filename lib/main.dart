// lib/main.dart (Finale Version)

import 'package:flutter/material.dart';
import 'services/nats_service.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'LED Steuerung',
      home: AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  // Der NatsService wird einmal erstellt und an alle Screens übergeben
  final NatsService _natsService = NatsService();
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    // Prüfe beim Start, ob bereits eine Verbindung besteht (z.B. nach App-Resume,
    // obwohl wir hier keine Token-Speicherung implementiert haben)
    // Zur Vereinfachung gehen wir direkt zum Login-Screen
  }

  void _handleLoginSuccess() {
    setState(() {
      _loggedIn = true;
    });
  }

  @override
  void dispose() {
    _natsService.close(); // Schließe die Verbindung beim Beenden der App
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _loggedIn
        ? MainScreen(natsService: _natsService)
        : LoginScreen(
      natsService: _natsService,
      onLoginSuccess: _handleLoginSuccess,
    );
  }
}