import 'dart:convert';

import 'package:http/http.dart' as http;

class ConversationApi {
  ConversationApi({
    required this.baseUrl,
  });

  final String baseUrl;

  Future<String> createDirectConversation({
    required String deviceA,
    required String deviceB,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/v1/conversations/direct'),
      headers: const {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'device_a': deviceA,
        'device_b': deviceB,
      }),
    );

    if (response.statusCode != 200) {
      throw StateError(
        'Conversation creation failed: '
        '${response.statusCode} ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic> ||
        decoded['conversation_id'] is! String) {
      throw StateError(
        'Invalid conversation response.',
      );
    }

    return decoded['conversation_id'] as String;
  }
}
