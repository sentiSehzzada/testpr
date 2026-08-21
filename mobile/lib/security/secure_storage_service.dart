import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  SecureStorageService()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(
            encryptedSharedPreferences: true,
          ),
        );

  static const String _databaseKeyName = 'database_key_v1';
  static const String _deviceSecretName = 'device_secret_v1';
  static const String _identityPrivateKeyName =
      'identity_private_key_v1';
  static const String _signalIdentityKeyPairName =
      'signal_identity_key_pair_v1';
  static const String _signalRegistrationIdName =
      'signal_registration_id_v1';

  final FlutterSecureStorage _storage;

  Future<String> getOrCreateDatabaseKey() {
    return _getOrCreateSecret(_databaseKeyName);
  }

  Future<String> getOrCreateDeviceSecret() {
    return _getOrCreateSecret(_deviceSecretName);
  }

  Future<String?> readIdentityPrivateKey() {
    return _storage.read(key: _identityPrivateKeyName);
  }

  Future<void> writeIdentityPrivateKey(String value) async {
    if (value.isEmpty) {
      throw ArgumentError.value(
        value,
        'value',
        'Identity private key cannot be empty.',
      );
    }

    await _storage.write(
      key: _identityPrivateKeyName,
      value: value,
    );
  }

  Future<void> deleteIdentityPrivateKey() {
    return _storage.delete(key: _identityPrivateKeyName);
  }

  Future<String?> readSignalIdentityKeyPair() {
    return _storage.read(key: _signalIdentityKeyPairName);
  }

  Future<void> writeSignalIdentityKeyPair(String value) async {
    if (value.isEmpty) {
      throw ArgumentError.value(
        value,
        'value',
        'Signal identity key pair cannot be empty.',
      );
    }

    await _storage.write(
      key: _signalIdentityKeyPairName,
      value: value,
    );
  }

  Future<String?> readSignalRegistrationId() {
    return _storage.read(key: _signalRegistrationIdName);
  }

  Future<void> writeSignalRegistrationId(int value) async {
    if (value <= 0) {
      throw ArgumentError.value(
        value,
        'value',
        'Signal registration ID must be positive.',
      );
    }

    await _storage.write(
      key: _signalRegistrationIdName,
      value: value.toString(),
    );
  }

  Future<void> deleteAllApplicationSecrets() async {
    await _storage.delete(key: _databaseKeyName);
    await _storage.delete(key: _deviceSecretName);
    await _storage.delete(key: _identityPrivateKeyName);
    await _storage.delete(key: _signalIdentityKeyPairName);
    await _storage.delete(key: _signalRegistrationIdName);
  }

  Future<String> _getOrCreateSecret(String key) async {
    final existing = await _storage.read(key: key);

    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final secret = _generateRandomSecret();

    await _storage.write(
      key: key,
      value: secret,
    );

    final persisted = await _storage.read(key: key);

    if (persisted != secret) {
      throw StateError(
        'Secure storage verification failed for key "$key".',
      );
    }

    return secret;
  }

  String _generateRandomSecret() {
    final random = Random.secure();
    final bytes = Uint8List.fromList(
      List<int>.generate(
        32,
        (_) => random.nextInt(256),
        growable: false,
      ),
    );

    return base64UrlEncode(bytes);
  }
}
