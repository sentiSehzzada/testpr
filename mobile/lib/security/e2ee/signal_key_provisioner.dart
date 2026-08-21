import 'dart:typed_data';

import 'package:libsignal/libsignal.dart';

import '../../storage/local_database.dart';
import 'signal_identity.dart';

class SignalKeyProvisioner {
  SignalKeyProvisioner({
    required this.database,
    required this.identity,
  });

  final LocalDatabase database;
  final SignalIdentity identity;

  static const int regularPreKeyTarget = 100;
  static const int kyberPreKeyTarget = 10;

  Future<void> provision() async {
    await _provisionRegularPreKeys();
    await _provisionSignedPreKey();
    await _provisionKyberPreKeys();
  }

  Future<void> _provisionRegularPreKeys() async {
    final existingIds =
        await database.getAllSignalPreKeyIds();

    if (existingIds.length >= regularPreKeyTarget) {
      return;
    }

    var nextId = existingIds.isEmpty
        ? 1
        : existingIds.reduce(
              (a, b) => a > b ? a : b,
            ) +
            1;

    final required =
        regularPreKeyTarget - existingIds.length;

    for (var i = 0; i < required; i++) {
      final privateKey = PrivateKey.generate();
      final publicKey = privateKey.getPublicKey();

      final record = PreKeyRecord(
        id: nextId,
        publicKey: publicKey,
        privateKey: privateKey,
      );

      await database.saveSignalPreKey(
        keyId: nextId,
        serializedRecord: Uint8List.fromList(
          record.serialize(),
        ),
      );

      nextId++;
    }
  }

  Future<void> _provisionSignedPreKey() async {
    final existingIds =
        await database.getAllSignedPreKeyIds();

    if (existingIds.isNotEmpty) {
      return;
    }

    final privateKey = PrivateKey.generate();
    final publicKey = privateKey.getPublicKey();

    final identityPrivateKey = PrivateKey.deserialize(
      bytes: identity.keyPair.privateKey.toList(),
    );

    final signature = identityPrivateKey.sign(
      message: publicKey.serialize().toList(),
    );

    final record = SignedPreKeyRecord(
      id: 1,
      timestamp: BigInt.from(
        DateTime.now().millisecondsSinceEpoch,
      ),
      publicKey: publicKey,
      privateKey: privateKey,
      signature: signature.toList(),
    );

    await database.saveSignedPreKey(
      keyId: 1,
      serializedRecord: Uint8List.fromList(
        record.serialize(),
      ),
    );
  }

  Future<void> _provisionKyberPreKeys() async {
    final existingIds =
        await database.getAllKyberPreKeyIds();

    if (existingIds.length >= kyberPreKeyTarget) {
      return;
    }

    var nextId = existingIds.isEmpty
        ? 1
        : existingIds.reduce(
              (a, b) => a > b ? a : b,
            ) +
            1;

    final required =
        kyberPreKeyTarget - existingIds.length;

    final identityPrivateKey = PrivateKey.deserialize(
      bytes: identity.keyPair.privateKey.toList(),
    );

    for (var i = 0; i < required; i++) {
      final keyPair = KyberKeyPair.generate();
      final publicKey = keyPair.getPublicKey();

      final signature = identityPrivateKey.sign(
        message: publicKey.serialize().toList(),
      );

      final record = KyberPreKeyRecord.create(
        id: nextId,
        timestamp: BigInt.from(
          DateTime.now().millisecondsSinceEpoch,
        ),
        keyPair: keyPair,
        signature: signature.toList(),
      );

      await database.saveKyberPreKey(
        keyId: nextId,
        serializedRecord: Uint8List.fromList(
          record.serialize(),
        ),
      );

      nextId++;
    }
  }
}
