import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class AuthApi {
  AuthApi({
    required this.baseUrl,
  });

  final String baseUrl;

  Future<Map<String, dynamic>> registerDevice({
    required String username,
    required String displayName,
    required String deviceName,
    required String platform,
    required String appVersion,
    required int registrationId,
    required int signedPreKeyId,
    required int kyberPreKeyId,
    required Uint8List identityPublicKey,
    required Uint8List signedPreKeyPublic,
    required Uint8List signedPreKeySignature,
    required Uint8List kyberPreKeyPublic,
    required Uint8List kyberPreKeySignature,
    required List<Map<String, dynamic>> oneTimePreKeys,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/v1/auth/devices/register',
    );

    final response = await http.post(
      uri,
      headers: const {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'username': username,
        'display_name': displayName,
        'device_name': deviceName,
        'platform': platform,
        'app_version': appVersion,
        'registration_id': registrationId,
        'signed_prekey_id': signedPreKeyId,
        'kyber_prekey_id': kyberPreKeyId,
        'identity_public_key': base64Encode(identityPublicKey),
        'signed_prekey_public': base64Encode(signedPreKeyPublic),
        'signed_prekey_signature': base64Encode(
          signedPreKeySignature,
        ),
        'kyber_prekey_public': base64Encode(
          kyberPreKeyPublic,
        ),
        'kyber_prekey_signature': base64Encode(
          kyberPreKeySignature,
        ),
        'one_time_prekeys': oneTimePreKeys
            .map(
              (key) => {
                'key_id': key['key_id'] ?? key['id'],
                'public_key': base64Encode(
                  List<int>.from(
                    key['public_key'] as List,
                  ),
                ),
              },
            )
            .toList(),
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Device registration failed: '
        '${response.statusCode} ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw StateError(
        'The registration response has an invalid format.',
      );
    }

    return decoded;
  }
}