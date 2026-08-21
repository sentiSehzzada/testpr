import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

class MessageSocket {
  MessageSocket({
    required this.baseUrl,
    required this.deviceId,
  });

  final String baseUrl;
  final String deviceId;

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;

  final StreamController<Map<String, dynamic>> _messages =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get messages => _messages.stream;

  void connect() {
    if (_channel != null) {
      return;
    }

    final httpUri = Uri.parse(baseUrl);

    final scheme = httpUri.scheme == 'https' ? 'wss' : 'ws';

    final uri = httpUri.replace(
      scheme: scheme,
      path: '${httpUri.path.replaceFirst(RegExp(r'/$'), '')}/ws/$deviceId',
    );

    _channel = WebSocketChannel.connect(uri);

    _subscription = _channel!.stream.listen(
      (event) {
        if (event is! String) {
          return;
        }

        try {
          final decoded = jsonDecode(event);

          if (decoded is Map<String, dynamic>) {
            _messages.add(decoded);
          }
        } catch (error, stackTrace) {
          _messages.addError(error, stackTrace);
        }
      },
      onError: _messages.addError,
    );
  }

  void acknowledge(
    String messageId,
    String status,
  ) {
    _channel?.sink.add(
      jsonEncode({
        'type': 'ack',
        'message_id': messageId,
        'status': status,
      }),
    );
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _channel?.sink.close();
    _channel = null;
    _subscription = null;
    await _messages.close();
  }
}
