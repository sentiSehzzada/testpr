import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DeviceIdentity {
  DeviceIdentity({
    required this.privateKey,
    required this.publicKey,
  });

  final SimpleKeyPair privateKey;
  final SimplePublicKey publicKey;

  static const String _privateKeyStorageKey =
      'device_identity_private_key_v1';

  static final Ed25519 _algorithm = Ed25519();

  static Future<DeviceIdentity> loadOrCreate(
    FlutterSecureStorage storage,
  ) async {
    final encoded = await storage.read(
      key: _privateKeyStorageKey,
    );

    if (encoded == null || encoded.isEmpty) {
      return _createAndPersist(storage);
    }

    try {
      final privateBytes = base64Url.decode(encoded);

      if (privateBytes.length != 32) {
        throw const FormatException(
          'Invalid Ed25519 private key length.',
        );
      }

      final privateKey = await _algorithm.newKeyPairFromSeed(
        Uint8List.fromList(privateBytes),
      );

      final publicKey = await privateKey.extractPublicKey();

      return DeviceIdentity(
        privateKey: privateKey,
        publicKey: publicKey,
      );
    } catch (error) {
      throw StateError(
        'Stored device identity is invalid: $error',
      );
    }
  }

  static Future<DeviceIdentity> _createAndPersist(
    FlutterSecureStorage storage,
  ) async {
    final keyPair = await _algorithm.newKeyPair();
    final seed = await keyPair.extractPrivateKeyBytes();
    final publicKey = await keyPair.extractPublicKey();

    await storage.write(
      key: _privateKeyStorageKey,
      value: base64UrlEncode(seed),
    );

    final persisted = await storage.read(
      key: _privateKeyStorageKey,
    );

    if (persisted == null || persisted.isEmpty) {
      throw StateError(
        'Device identity could not be persisted.',
      );
    }

    return DeviceIdentity(
      privateKey: keyPair,
      publicKey: publicKey,
    );
  }

  Future<String> publicKeyBase64() async {
    final bytes = publicKey.bytes;
    return base64UrlEncode(bytes);
  }

  Future<String> fingerprint() async {
    final hash = await Sha256().hash(publicKey.bytes);

    return hash.bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  Future<List<int>> sign(List<int> message) async {
    final signature = await _algorithm.sign(
      message,
      keyPair: privateKey,
    );

    return signature.bytes;
  }

  Future<bool> verify(
    List<int> message,
    List<int> signature,
  ) async {
    final signatureObject = Signature(
      signature,
      publicKey: publicKey,
    );

    return _algorithm.verify(
      message,
      signature: signatureObject,
    );
  }
}
