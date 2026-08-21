import 'dart:convert';
import 'dart:math';

import 'package:libsignal/libsignal.dart';

import '../secure_storage_service.dart';

class SignalIdentity {
  SignalIdentity({
    required this.keyPair,
    required this.registrationId,
  });

  final IdentityKeyPair keyPair;
  final int registrationId;

  static Future<SignalIdentity> loadOrCreate(
    SecureStorageService storage,
  ) async {
    final storedKeyPair =
        await storage.readSignalIdentityKeyPair();

    final storedRegistrationId =
        await storage.readSignalRegistrationId();

    if (storedKeyPair != null &&
        storedKeyPair.isNotEmpty &&
        storedRegistrationId != null &&
        storedRegistrationId.isNotEmpty) {
      final keyBytes = base64Url.decode(storedKeyPair);
      final registrationId =
          int.tryParse(storedRegistrationId);

      if (registrationId == null || registrationId <= 0) {
        throw StateError(
          'Stored Signal registration ID is invalid.',
        );
      }

      return SignalIdentity(
        keyPair: IdentityKeyPair.deserialize(
          bytes: keyBytes,
        ),
        registrationId: registrationId,
      );
    }

    final keyPair = IdentityKeyPair.generate();

    // Signal registration IDs are 14-bit values.
    final registrationId =
        Random.secure().nextInt(16383) + 1;

    await storage.writeSignalIdentityKeyPair(
      base64UrlEncode(keyPair.serialize()),
    );

    await storage.writeSignalRegistrationId(
      registrationId,
    );

    return SignalIdentity(
      keyPair: keyPair,
      registrationId: registrationId,
    );
  }
}
