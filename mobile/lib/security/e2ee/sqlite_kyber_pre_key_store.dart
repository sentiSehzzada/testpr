import 'package:libsignal/libsignal.dart';

import '../../storage/local_database.dart';

class SqliteKyberPreKeyStore implements KyberPreKeyStore {
  SqliteKyberPreKeyStore(this._database);

  final LocalDatabase _database;

  @override
  Future<KyberPreKeyRecord?> loadKyberPreKey(
    int kyberPreKeyId,
  ) async {
    final data = await _database.readKyberPreKey(
      kyberPreKeyId,
    );

    if (data == null) {
      return null;
    }

    return KyberPreKeyRecord.deserialize(
      bytes: data.toList(),
    );
  }

  @override
  Future<void> storeKyberPreKey(
    int kyberPreKeyId,
    KyberPreKeyRecord record,
  ) async {
    await _database.saveKyberPreKey(
      keyId: kyberPreKeyId,
      serializedRecord: record.serialize(),
    );
  }

  @override
  Future<bool> containsKyberPreKey(
    int kyberPreKeyId,
  ) {
    return _database.hasKyberPreKey(kyberPreKeyId);
  }

  @override
  Future<void> removeKyberPreKey(
    int kyberPreKeyId,
  ) {
    return _database.deleteKyberPreKey(kyberPreKeyId);
  }


  @override
  Future<void> markKyberPreKeyUsed(
    int kyberPreKeyId,
    int signedPreKeyId,
    PublicKey baseKey,
  ) async {
    // libsignal uses these values when marking a Kyber prekey as used.
    // The local database currently stores the record itself, so we retain
    // the record rather than deleting it.
    //
    // The arguments are intentionally accepted to satisfy the libsignal
    // store contract.
    await _database.readKyberPreKey(kyberPreKeyId);
  }

  @override
  Future<List<int>> getAllKyberPreKeyIds() {
    return _database.getAllKyberPreKeyIds();
  }
}
