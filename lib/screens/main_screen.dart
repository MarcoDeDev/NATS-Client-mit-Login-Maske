// lib/screens/main_screen.dart

import 'package:flutter/material.dart';
import 'package:nats_client/natslite/constants.dart';
import '../services/nats_service.dart';

class MainScreen extends StatefulWidget {
  final NatsService natsService;
  final VoidCallback onLogout;

  const MainScreen({
    super.key,
    required this.natsService,
    required this.onLogout,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<String> _messages = [];
  bool _connected = false;

  @override
  void initState() {
    super.initState();
    // Registriere den Message-Handler und Status-Callback
    widget.natsService.setMessageHandler((msg) {
      setState(() {
        _messages.add(msg);
      });
    });

    widget.natsService.setStatusHandler((status) {
      setState(() {
        _connected = status == Status.CONNECT;
        print('Status geändert MainScreen: $_connected');
      });
    });

    // Setze initialen Status
    _connected = widget.natsService.isConnected;
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || !_connected) return;

    try {
      await widget.natsService.publish('flutter.message', text);
      _controller.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fehler beim Senden: $e')));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    // Entferne die Status- und Message-Handler, um Leaks zu vermeiden
    widget.natsService.removeHandlers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('LED Steuerung (Verbunden)')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: _connected,
                    decoration: InputDecoration(
                      hintText: _connected ? 'Nachricht eingeben' : 'Nicht verbunden',
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _connected ? _send : null,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _connected ? 'Status: Verbunden' : 'Status: Verbindung verloren',
              style: TextStyle(color: _connected ? Colors.green : Colors.red),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: _messages.length,
                itemBuilder: (context, index) =>
                    ListTile(title: Text(_messages[index])),
              ),
            ),

            // Abmelden Button
            const SizedBox(height: 10), // Abstand zur Liste
            SizedBox(
              width: 120,
              child: ElevatedButton(
                onPressed: widget.onLogout,
                child: const Text('Abmelden'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey,
                  foregroundColor: Colors.white,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}