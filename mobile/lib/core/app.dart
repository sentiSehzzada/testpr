import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:libsignal/libsignal.dart';

import '../network/message_socket.dart';
import '../network/prekey_api.dart';
import '../network/message_api.dart';
import '../security/e2ee/encrypted_message_service.dart';
import '../security/device_security_initializer.dart';
import '../security/secure_storage_service.dart';
import '../security/e2ee/signal_identity.dart';
import '../security/e2ee/e2ee_message.dart';
import '../security/e2ee/signal_session_service.dart';

class MessengerApp extends StatefulWidget {
  const MessengerApp({super.key});

  @override
  State<MessengerApp> createState() => _MessengerAppState();
}

class _MessengerAppState extends State<MessengerApp> {
  late final Future<DeviceSecurityState> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = DeviceSecurityInitializer().initialize();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Private Family Messenger',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
      ),
      home: FutureBuilder<DeviceSecurityState>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingScreen();
          }

          if (snapshot.hasError) {
            return _ErrorScreen(error: snapshot.error);
          }

          final state = snapshot.data;

          if (state == null) {
            return const _ErrorScreen(
              error: 'Device security initialization returned no state.',
            );
          }

          return _ReadyScreen(device: state);
        },
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 24),
            Text('Securing device...'),
          ],
        ),
      ),
    );
  }
}

class _ReadyScreen extends StatefulWidget {
  const _ReadyScreen({
    required this.device,
  });

  final DeviceSecurityState device;

  @override
  State<_ReadyScreen> createState() => _ReadyScreenState();
}

class _ReadyScreenState extends State<_ReadyScreen> {
  static const String serverUrl = 'http://10.242.69.116:8000';

  MessageSocket? _socket;
  StreamSubscription<Map<String, dynamic>>? _subscription;

  String _status = 'Secure device ready';
  String? _lastMessage;
  final TextEditingController _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _connectSocket();
  }

  void _connectSocket() {
    final socket = MessageSocket(
      baseUrl: serverUrl,
      deviceId: widget.device.device.deviceId,
    );

    socket.connect();

    _socket = socket;

    _subscription = socket.messages.listen(
      _handleMessage,
      onError: (error) {
        if (mounted) {
          setState(() {
            _status = 'Socket error: $error';
          });
        }
      },
    );

    if (mounted) {
      setState(() {
        _status = 'Connected to message socket';
      });
    }
  }

  Future<void> _handleMessage(
    Map<String, dynamic> data,
  ) async {
    if (data['type'] != 'message') {
      return;
    }

    try {
      final encrypted = E2eeMessage.fromJson(data);

      final senderAddress = ProtocolAddress(
        name: encrypted.senderDeviceId,
        deviceId: 1,
      );

      final ciphertext = CiphertextMessage.fromRaw(
        messageType: encrypted.isPreKeyMessage ? 3 : 2,
        ciphertext: encrypted.ciphertext,
      );

      final signalIdentity = await SignalIdentity.loadOrCreate(
        SecureStorageService(),
      );

      final sessionService = SignalSessionService(
        database: widget.device.database,
        identity: signalIdentity,
        localAddress: ProtocolAddress(
          name: widget.device.device.deviceId,
          deviceId: 1,
        ),
      );

      final plaintext = await sessionService.decrypt(
        remoteAddress: senderAddress,
        message: ciphertext,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _lastMessage = utf8.decode(plaintext);
        _status = 'Encrypted message decrypted';
      });

      _socket?.acknowledge(
        encrypted.messageId,
        'delivered',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _status = 'Message processing failed: $error';
      });
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _status = 'Preparing encrypted message...';
    });

    try {
      final familyResponse = await http.get(
        Uri.parse('$serverUrl/v1/devices/family'),
      );

      if (familyResponse.statusCode != 200) {
        throw StateError(
          'Family device lookup failed: '
          '${familyResponse.statusCode} ${familyResponse.body}',
        );
      }

      final family = jsonDecode(familyResponse.body);

      if (family is! List) {
        throw StateError('Invalid family device response.');
      }

      final localDeviceId = widget.device.device.deviceId;

      final peers = family
          .whereType<Map>()
          .where(
            (device) => device['device_id'] != localDeviceId,
          )
          .toList();

      if (peers.isEmpty) {
        throw StateError(
          'No other active family device is available.',
        );
      }

      final peerDeviceId = peers.first['device_id'];

      if (peerDeviceId is! String) {
        throw StateError('Peer device ID is invalid.');
      }

      final conversationResponse = await http.post(
        Uri.parse('$serverUrl/v1/conversations/direct'),
        headers: const {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'device_a': localDeviceId,
          'device_b': peerDeviceId,
        }),
      );

      if (conversationResponse.statusCode != 200) {
        throw StateError(
          'Conversation creation failed: '
          '${conversationResponse.statusCode} '
          '${conversationResponse.body}',
        );
      }

      final conversation =
          jsonDecode(conversationResponse.body);

      if (conversation is! Map ||
          conversation['conversation_id'] is! String) {
        throw StateError(
          'Invalid conversation response.',
        );
      }

      final conversationId =
          conversation['conversation_id'] as String;

      final preKeyApi = PreKeyApi(
        baseUrl: serverUrl,
      );

      final bundle =
          await preKeyApi.fetchSignalPreKeyBundle(
        deviceId: peerDeviceId,
      );

      final signalIdentity =
          await SignalIdentity.loadOrCreate(
        SecureStorageService(),
      );

      final sessionService = SignalSessionService(
        database: widget.device.database,
        identity: signalIdentity,
        localAddress: ProtocolAddress(
          name: localDeviceId,
          deviceId: 1,
        ),
      );

      final remoteAddress = ProtocolAddress(
        name: peerDeviceId,
        deviceId: 1,
      );

      await sessionService.establishSession(
        remoteAddress: remoteAddress,
        remoteBundle: bundle,
      );

      final service = EncryptedMessageService(
        database: widget.device.database,
        sessionService: sessionService,
        messageApi: MessageApi(
          baseUrl: serverUrl,
        ),
        localDeviceId: localDeviceId,
      );

      await service.send(
        conversationId: conversationId,
        recipientDeviceId: peerDeviceId,
        remoteAddress: remoteAddress,
        plaintext: utf8.encode(text),
      );

      _messageController.clear();

      if (!mounted) return;

      setState(() {
        _status =
            'Encrypted message sent to $peerDeviceId';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _status = 'Message send failed: $error';
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _subscription?.cancel();
    _socket?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final device = widget.device;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Private Family Messenger'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            const Text(
              'Device secured',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            const Text('Status'),
            const SizedBox(height: 6),
            Text(_status),
            const SizedBox(height: 20),
            const Text('Device ID'),
            const SizedBox(height: 6),
            SelectableText(device.device.deviceId),
            const SizedBox(height: 20),
            const Text('Identity fingerprint'),
            const SizedBox(height: 6),
            SelectableText(
              device.device.identityFingerprint,
            ),
            const SizedBox(height: 30),
            TextField(
              controller: _messageController,
              decoration: const InputDecoration(
                labelText: 'Message',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _sendMessage,
              icon: const Icon(Icons.lock),
              label: const Text('Send Encrypted Message'),
            ),
            if (_lastMessage != null) ...[
              const SizedBox(height: 30),
              const Text(
                'Decrypted message',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              SelectableText(_lastMessage!),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({
    required this.error,
  });

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Device security initialization failed.\n\n$error',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
