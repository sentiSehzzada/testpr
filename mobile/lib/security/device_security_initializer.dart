import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:libsignal/libsignal.dart';
import 'package:uuid/uuid.dart';

import '../models/device_model.dart';
import '../network/auth_api.dart';
import '../storage/local_database.dart';
import 'device_identity.dart';
import 'secure_storage_service.dart';
import 'e2ee/e2ee_engine.dart';
import 'e2ee/e2ee_initializer.dart';
import 'e2ee/signal_identity.dart';

class DeviceSecurityState {
  const DeviceSecurityState({
    required this.device,
    required this.identity,
    required this.database,
    required this.e2ee,
  });

  final DeviceModel device;
  final DeviceIdentity identity;
  final LocalDatabase database;
  final E2eeEngine e2ee;
}

class DeviceSecurityInitializer {
  DeviceSecurityInitializer({
    SecureStorageService? secureStorage,
  }) : _secureStorage = secureStorage ?? SecureStorageService();

  final SecureStorageService _secureStorage;

  final FlutterSecureStorage _rawStorage =
      const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );

  static const String serverUrl = 'http://10.242.69.116:8000';

  Future<DeviceSecurityState> initialize() async {
    await E2eeEngine.instance.initialize();

    final deviceSecret =
        await _secureStorage.getOrCreateDeviceSecret();

    final databaseKey =
        await _secureStorage.getOrCreateDatabaseKey();

    final identity = await DeviceIdentity.loadOrCreate(
      _rawStorage,
    );

    final fingerprint = await identity.fingerprint();

    final localDeviceId = await _getOrCreateDeviceId(
      deviceSecret,
    );

    final database = LocalDatabase(
      databaseKey: databaseKey,
    );

    await database.clearDeviceState();

    await database.database;

    final signalIdentity = await SignalIdentity.loadOrCreate(
      _secureStorage,
    );

    final e2eeInitializer = E2eeInitializer();

    await e2eeInitializer.initialize(
      database: database,
      identity: signalIdentity,
    );

    final existing = await database.readDeviceState();

    String serverDeviceId;

    if (existing != null) {
      final storedDeviceId = existing['device_id'];

      if (storedDeviceId is! String ||
          storedDeviceId.isEmpty) {
        await database.close();
        throw StateError(
          'Stored device ID is invalid.',
        );
      }

      serverDeviceId = storedDeviceId;

      final existingFingerprint =
          existing['identity_fingerprint'];

      if (existingFingerprint != fingerprint) {
        await database.close();

        throw StateError(
          'Local device security state does not match '
          'stored cryptographic identity.',
        );
      }
    } else {
      final authApi = AuthApi(
        baseUrl: serverUrl,
      );
      final signedPreKeyIds =
          await database.getAllSignedPreKeyIds();

      if (signedPreKeyIds.isEmpty) {
        await database.close();
        throw StateError(
          'No signed pre-key is available for device registration.',
        );
      }

      final signedPreKeyId = signedPreKeyIds.last;

      final kyberPreKeyIds =
          await database.getAllKyberPreKeyIds();

      if (kyberPreKeyIds.isEmpty) {
        await database.close();
        throw StateError(
          'No Kyber pre-key is available for device registration.',
        );
      }

      final kyberPreKeyId = kyberPreKeyIds.last;

      final kyberPreKeyBytes =
          await database.readKyberPreKey(kyberPreKeyId);

      if (kyberPreKeyBytes == null) {
        await database.close();
        throw StateError(
          'Kyber pre-key record is missing.',
        );
      }

      final kyberPreKey =
          KyberPreKeyRecord.deserialize(
        bytes: kyberPreKeyBytes.toList(),
      );

      final response = await authApi.registerDevice(
        username: localDeviceId,
        displayName: 'Private Family Device',
        deviceName: 'Android Device',
        platform: 'android',
        appVersion: '0.2.0',
        registrationId: signalIdentity.registrationId,
        signedPreKeyId: signedPreKeyId,
        kyberPreKeyId: kyberPreKeyId,
        kyberPreKeyPublic: Uint8List.fromList(
          kyberPreKey.getPublicKey().serialize(),
        ),
        kyberPreKeySignature: Uint8List.fromList(
          kyberPreKey.signature(),
        ),
        identityPublicKey: signalIdentity.keyPair.publicKey,
        signedPreKeyPublic:
            await _getSignedPreKeyPublic(database),
        signedPreKeySignature:
            await _getSignedPreKeySignature(database),
        oneTimePreKeys:
            await _getOneTimePreKeys(database),
      );

      final registeredDeviceId =
          response['device_id'];

      if (registeredDeviceId is! String ||
          registeredDeviceId.isEmpty) {
        await database.close();

        throw StateError(
          'Server registration returned an invalid device ID.',
        );
      }

      serverDeviceId = registeredDeviceId;

      await database.saveDeviceState(
        deviceId: serverDeviceId,
        identityFingerprint: fingerprint,
      );
    }

    final createdAt = existing?['created_at'];

    final createdAtDate = createdAt is int
        ? DateTime.fromMillisecondsSinceEpoch(
            createdAt,
            isUtc: true,
          )
        : DateTime.now().toUtc();

    return DeviceSecurityState(
      device: DeviceModel(
        deviceId: serverDeviceId,
        identityFingerprint: fingerprint,
        createdAt: createdAtDate,
      ),
      identity: identity,
      database: database,
      e2ee: E2eeEngine.instance,
    );
  }

  Future<Uint8List> _getSignedPreKeyPublic(
    LocalDatabase database,
  ) async {
    final ids = await database.getAllSignedPreKeyIds();

    if (ids.isEmpty) {
      throw StateError(
        'No signed pre-key is available.',
      );
    }

    final record = await database.readSignedPreKey(ids.first);

    if (record == null) {
      throw StateError(
        'Signed pre-key record is missing.',
      );
    }

    final parsed = _deserializeSignedPreKey(record);

    return Uint8List.fromList(
      parsed.publicKey(),
    );
  }

  Future<Uint8List> _getSignedPreKeySignature(
    LocalDatabase database,
  ) async {
    final ids = await database.getAllSignedPreKeyIds();

    if (ids.isEmpty) {
      throw StateError(
        'No signed pre-key is available.',
      );
    }

    final record = await database.readSignedPreKey(ids.first);

    if (record == null) {
      throw StateError(
        'Signed pre-key record is missing.',
      );
    }

    final parsed = _deserializeSignedPreKey(record);

    return Uint8List.fromList(
      parsed.signature(),
    );
  }

  Future<List<Map<String, dynamic>>> _getOneTimePreKeys(
    LocalDatabase database,
  ) async {
    final ids = await database.getAllSignalPreKeyIds();

    final result = <Map<String, dynamic>>[];

    for (final id in ids.take(100)) {
      final serialized =
          await database.readSignalPreKey(id);

      if (serialized == null) {
        continue;
      }

      final record = _deserializePreKey(serialized);

      result.add({
        'key_id': id,
        'public_key': Uint8List.fromList(
          record.publicKey(),
        ),
      });
    }

    if (result.isEmpty) {
      throw StateError(
        'No one-time pre-keys are available.',
      );
    }

    return result;
  }

  SignedPreKeyRecord _deserializeSignedPreKey(
    Uint8List bytes,
  ) {
    return SignedPreKeyRecord.deserialize(
      bytes: bytes.toList(),
    );
  }

  PreKeyRecord _deserializePreKey(
    Uint8List bytes,
  ) {
    return PreKeyRecord.deserialize(
      bytes: bytes.toList(),
    );
  }

  Future<String> _getOrCreateDeviceId(
    String deviceSecret,
  ) async {
    const storageKey = 'device_id_v1';

    final existing = await _rawStorage.read(
      key: storageKey,
    );

    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final digest = await Sha256().hash(
      deviceSecret.codeUnits,
    );

    final uuid = const Uuid();

    final deviceId = uuid.v5(
      '6ba7b811-9dad-11d1-80b4-00c04fd430c8',
      digest.bytes
          .map(
            (value) => value.toRadixString(16).padLeft(2, '0'),
          )
          .join(),
    );

    await _rawStorage.write(
      key: storageKey,
      value: deviceId,
    );

    return deviceId;
  }
}
