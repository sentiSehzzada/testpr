import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:libsignal/libsignal.dart';

class PreKeyApi {
  PreKeyApi({
    required this.baseUrl,
  });

  final String baseUrl;

  Future<Map<String, dynamic>> fetchPreKeyBundle({
    required String deviceId,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/v1/auth/devices/$deviceId/prekey-bundle',
    );

    final response = await http.get(uri);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Pre-key bundle fetch failed: '
        '${response.statusCode} ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw StateError(
        'Pre-key bundle response has an invalid format.',
      );
    }

    return decoded;
  }

  Uint8List decodeKey(String value) {
    try {
      return Uint8List.fromList(base64Decode(value));
    } on FormatException {
      throw StateError(
        'Pre-key bundle contains invalid Base64 data.',
      );
    }
  }

  Future<PreKeyBundle> fetchSignalPreKeyBundle({
    required String deviceId,
  }) async {
    final data = await fetchPreKeyBundle(
      deviceId: deviceId,
    );

    final deviceIdValue = data['device_id'];
    final identityPublicKey = data['identity_public_key'];
    final signedPreKeyPublic = data['signed_prekey_public'];
    final signedPreKeySignature = data['signed_prekey_signature'];
    final oneTimePreKeyId = data['one_time_prekey_id'];
    final oneTimePreKeyPublic = data['one_time_prekey_public'];
    final registrationId = data['registration_id'];
    final signedPreKeyId = data['signed_prekey_id'];
    final kyberPreKeyId = data['kyber_prekey_id'];
    final kyberPreKeyPublic = data['kyber_prekey_public'];
    final kyberPreKeySignature = data['kyber_prekey_signature'];

    if (deviceIdValue is! String ||
        identityPublicKey is! String ||
        signedPreKeyPublic is! String ||
        signedPreKeySignature is! String ||
        registrationId is! int ||
        signedPreKeyId is! int ||
        kyberPreKeyId is! int ||
        kyberPreKeyPublic is! String ||
        kyberPreKeySignature is! String) {
      throw StateError(
        'Pre-key bundle is missing required fields.',
      );
    }

    if (oneTimePreKeyId != null && oneTimePreKeyId is! int) {
      throw StateError(
        'Pre-key bundle contains an invalid one-time pre-key ID.',
      );
    }

    if (oneTimePreKeyPublic != null && oneTimePreKeyPublic is! String) {
      throw StateError(
        'Pre-key bundle contains an invalid one-time pre-key.',
      );
    }

    return PreKeyBundle(
      registrationId: registrationId,
      deviceId: 1,
      preKeyId: oneTimePreKeyId as int?,
      preKeyPublic:
          oneTimePreKeyPublic == null ? null : decodeKey(oneTimePreKeyPublic),
      signedPreKeyId: signedPreKeyId,
      signedPreKeyPublic: decodeKey(
        signedPreKeyPublic,
      ).toList(),
      signedPreKeySignature: decodeKey(
        signedPreKeySignature,
      ).toList(),
      identityKey: decodeKey(
        identityPublicKey,
      ).toList(),
      kyberPreKeyId: kyberPreKeyId,
      kyberPreKeyPublic: decodeKey(
        kyberPreKeyPublic,
      ).toList(),
      kyberPreKeySignature: decodeKey(
        kyberPreKeySignature,
      ).toList(),
    );
  }
}
