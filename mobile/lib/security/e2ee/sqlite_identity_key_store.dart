import 'dart:typed_data';

import 'package:libsignal/libsignal.dart';

import '../../storage/local_database.dart';

class SqliteIdentityKeyStore implements IdentityKeyStore {
  SqliteIdentityKeyStore({
    required LocalDatabase database,
    required IdentityKeyPair identityKeyPair,
    required int registrationId,
  })  : _database = database,
        _identityKeyPair = identityKeyPair,
        _registrationId = registrationId;

  final LocalDatabase _database;
  final IdentityKeyPair _identityKeyPair;
  final int _registrationId;

  @override
  Future<IdentityKeyPair> getIdentityKeyPair() async {
    return _identityKeyPair;
  }

  @override
  Future<int> getLocalRegistrationId() async {
    return _registrationId;
  }

  @override
  Future<bool> saveIdentity(
    ProtocolAddress address,
    PublicKey identityKey,
  ) async {
    final serialized = Uint8List.fromList(
      identityKey.serialize(),
    );

    final addressKey = address.toString();

    final existing = await _database.readRemoteIdentity(
      addressKey,
    );

    final changed = existing == null ||
        !_bytesEqual(existing, serialized);

    await _database.saveRemoteIdentity(
      address: addressKey,
      identityKey: serialized,
    );

    return changed;
  }

  @override
  Future<PublicKey?> getIdentity(
    ProtocolAddress address,
  ) async {
    final serialized = await _database.readRemoteIdentity(
      address.toString(),
    );

    if (serialized == null) {
      return null;
    }

    return PublicKey.deserialize(
      bytes: serialized,
    );
  }

  @override
  Future<bool> isTrustedIdentity(
    ProtocolAddress address,
    PublicKey identityKey,
    Direction direction,
  ) async {
    final existing = await getIdentity(address);

    // Trust-on-first-use.
    if (existing == null) {
      return true;
    }

    final incoming = Uint8List.fromList(
      identityKey.serialize(),
    );

    return _bytesEqual(
      existing.serialize(),
      incoming,
    );
  }

  bool _bytesEqual(
    List<int> a,
    List<int> b,
  ) {
    if (a.length != b.length) {
      return false;
    }

    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }

    return true;
  }
}
