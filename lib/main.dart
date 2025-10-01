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
  }

  void _handleLoginSuccess() {
    setState(() {
      _loggedIn = true;
    });
  }

  void _handleLogout() {
    _natsService.close();
    setState(() {
      _loggedIn = false;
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
      ? MainScreen(
            natsService: _natsService,
            onLogout: _handleLogout,
        )
      : LoginScreen(
            natsService: _natsService,
            onLoginSuccess: _handleLoginSuccess,
        );
  }
}