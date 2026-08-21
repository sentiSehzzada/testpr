import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class MessageApi {
  MessageApi({
    required this.baseUrl,
  });

  final String baseUrl;

  Future<Map<String, dynamic>> send({
    required String conversationId,
    required String senderDeviceId,
    required String recipientDeviceId,
    required Uint8List ciphertext,
    required String kind,
    int envelopeVersion = 1,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/v1/messages'),
      headers: const {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'conversation_id': conversationId,
        'sender_device_id': senderDeviceId,
        'recipient_device_id': recipientDeviceId,
        'ciphertext_b64': base64Encode(ciphertext),
        'kind': kind,
        'envelope_version': envelopeVersion,
      }),
    );

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw StateError(
        'Message send failed: '
        '${response.statusCode} ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw StateError(
        'Invalid message response.',
      );
    }

    return decoded;
  }
}
