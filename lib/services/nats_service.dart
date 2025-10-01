// lib/nats_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io' show File;
import 'package:flutter/services.dart' show rootBundle;
import 'package:nats_client/natslite/constants.dart';
import 'package:nats_client/natslite/nats.dart';
import 'package:nats_client/nats/credauth.dart';

typedef MessageHandler = void Function(String message);

typedef StatusHandler = void Function(Status status);

class NatsService {
  Nats? _conn;
  bool _connected = false;

  MessageHandler? _onMessage;
  StatusHandler? _onStatusChange;

  /// isConnected getter
  bool get isConnected => _connected && _conn != null;

  // Setter für Message-Handler
  void setMessageHandler(MessageHandler handler) {
    _onMessage = handler;
  }

  // Setter für Status-Handler
  void setStatusHandler(StatusHandler handler) {
    _onStatusChange = handler;
  }

  // Entfernt alle Handler
  void removeHandlers() {
    _onMessage = null;
    _onStatusChange = null;
  }

  Future<void> connect({
    required String server,
    String? credsFilePath,

    MessageHandler? onMessage,
    StatusHandler? onStatusChange,

  }) async {

    // Schließe alte Verbindung vor dem Neuaufbau
    await close();

    final completer = Completer<void>();


    // Lokale Handler für den initialen Aufruf
    if (onMessage != null) _onMessage = onMessage;
    if (onStatusChange != null) _onStatusChange = onStatusChange;

    String? credsContent;

    try {
      if (credsFilePath != null && File(credsFilePath).existsSync()) {
        // Hier wird die vom Benutzer ausgewählte Datei gelesen
        credsContent = await File(credsFilePath).readAsString();
      }

    } catch (e) {
      print('Warnung: creds konnten nicht geladen/gelesen werden: $e');
      rethrow;
    }

    // Wenn keine Creds gefunden, Fehler werfen
    if (credsFilePath == null) {
      throw Exception('Creds-Datei konnte nicht geladen werden.');
    }

    try {
      final authenticator = CredsAuthenticator(credsContent!);

      _conn = await Nats.connect(
        opts: {
          'servers': [server],
        },
        authenticator: authenticator,

        debug: true,

        statusCallback: (status, error) {
          print(
            'NATS status: $status ${error != null ? "- error: $error" : ""}',
          );

          if (status == Status.CONNECT) {
            _connected = true;
            onStatusChange?.call(status);

            if (!completer.isCompleted) {
              completer.complete();
            }

          } else if (status == Status.SOCKET_CLOSED ||
              status == Status.RECONNECTING ||
              status == Status.STALE_CONNECTION ||
              status == Status.ERROR) {
            _connected = false;

            onStatusChange?.call(status);

            if (!completer.isCompleted) {
              completer.completeError(
                  Exception('NATS Verbindung fehlgeschlagen: $status'));
            }

          } else {
            // Ping/Pong/OK etc. ignorieren
            print('Ignoriere Status-Event: $status');
          }
        },
      );

      _conn!.subscribe('flutter.message', (msg) {
        try {
          final text = utf8.decode(msg.data);
          _onMessage?.call(text);

        } catch (e) {
          print('Fehler beim Decodieren der Nachricht: $e');
        }
      });

      // wartet, bis CONNECT oder ERROR vom Server zurückkommt
      await completer.future;

    } catch (e) {
      _connected = false;
      print('Fehler beim Verbinden mit NATS: $e');
      rethrow;
    }
  }

  Future<void> publish(String subject, String message) async {
    if (!isConnected) {
      throw StateError('Nicht verbunden mit NATS. Rufe connect() zuerst auf.');
    }
    final bytes = utf8.encode(message);
    _conn!.publish(subject, bytes);
  }

  Future<void> close() async {
    if (_conn != null) {
      _conn!.close();
      _conn = null;
      _connected = false;
    }
    _onMessage = null;
    _onStatusChange = null;
  }
}
