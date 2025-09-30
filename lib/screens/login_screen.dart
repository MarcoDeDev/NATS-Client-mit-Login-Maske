// lib/screens/login_screen.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/nats_service.dart';
import 'dart:async';

class LoginScreen extends StatefulWidget {

  final NatsService natsService;
  final VoidCallback onLoginSuccess;

  const LoginScreen ({
   super.key,
   required this.natsService,
   required this.onLoginSuccess,
});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>{

  bool _isLoading = false;
  String _selectedFilePath = 'Bitte .creds Datei auswählen';

  Future<void> _pickAndConnect() async {
    setState(() {
      _isLoading = true;
      _selectedFilePath = 'Wähle Datei...';
    });

    try {
      // 1. Datei auswählen
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (result == null || result.files.single.path == null) {
        setState(() {
          _selectedFilePath = 'Auswahl abgebrochen';
          _isLoading = false;
        });
        return;
      }

      final credsFilePath = result.files.single.path!;

      // Überprüfen, ob die gewählte Datei die korrekte Endung hat
      if (!credsFilePath.toLowerCase().endsWith('.creds')) {
        throw Exception('Ungültige Datei ausgewählt. Bitte eine .creds Datei wählen.');
      }

      setState(() {
        _selectedFilePath = credsFilePath.split('/').last; // Zeigt nur Dateinamen
      });

      // 2. Verbindung mit der ausgewählten Datei herstellen
      final String serverUrl;

      // TLS-Verbindung für Windows, Linux und MacOS
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        serverUrl = 'tls://connect.ngs.global:4222';
      } else {
        // WSS-Verbindung dementsprechend für Mobile (Android Emulator)
        serverUrl = 'wss://connect.ngs.global:443';
      }

      // serverUrl ist hier nun korrekt definiert und zugreifbar
      await widget.natsService.connect(
        server: serverUrl,
        credsFilePath: credsFilePath, // Hier wird den Datei-Pfad genutzt
        onMessage: (_) {}, // Wird von MainScreen gehandelt
        onStatusChange: (_) {}, // Status wird implizit durch den Login-Erfolg gehandhabt
      );


      // 3. Erfolg: Weiterleiten zum MainScreen
      if (widget.natsService.isConnected) {
        widget.onLoginSuccess();
      
      }else {
        throw Exception('Verbindung fehlgeschlagen, obwohl Creds geladen wurden.');
      }
      
    }catch (e) {
      print('Login Fehler: $e');
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Login fehlgeschlagen. Ist die .creds Datei korrekt? Fehler: $e'),
          ),
      );

      setState(() {
        _selectedFilePath = 'Login Fehlgeschlagen';
      });

    }finally {
      setState(() {
        _isLoading = false;
      });
    }

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('NATS Creds Anmeldung')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(Icons.security, size: 80, color: Colors.blue),
              const SizedBox(height: 20),
              const Text(
                'Wählen Sie Ihre NATS Creds-Datei, um sich anzumelden.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                icon: _isLoading
                    ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.folder_open),
                label: Text(_isLoading ? 'Verbinde...' : 'Wähle Creds-Datei'),
                onPressed: _isLoading ? null : _pickAndConnect,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(200, 50),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _selectedFilePath,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}