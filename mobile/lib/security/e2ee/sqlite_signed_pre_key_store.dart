import 'package:libsignal/libsignal.dart';

import '../../storage/local_database.dart';

class SqliteSignedPreKeyStore implements SignedPreKeyStore {
  SqliteSignedPreKeyStore(this._database);

  final LocalDatabase _database;

  @override
  Future<SignedPreKeyRecord?> loadSignedPreKey(
    int signedPreKeyId,
  ) async {
    final data = await _database.readSignedPreKey(
      signedPreKeyId,
    );

    if (data == null) {
      return null;
    }

    return SignedPreKeyRecord.deserialize(
      bytes: data.toList(),
    );
  }

  @override
  Future<void> storeSignedPreKey(
    int signedPreKeyId,
    SignedPreKeyRecord record,
  ) async {
    await _database.saveSignedPreKey(
      keyId: signedPreKeyId,
      serializedRecord: record.serialize(),
    );
  }

  @override
  Future<bool> containsSignedPreKey(
    int signedPreKeyId,
  ) {
    return _database.hasSignedPreKey(signedPreKeyId);
  }

  @override
  Future<void> removeSignedPreKey(
    int signedPreKeyId,
  ) {
    return _database.deleteSignedPreKey(signedPreKeyId);
  }

  @override
  Future<List<int>> getAllSignedPreKeyIds() {
    return _database.getAllSignedPreKeyIds();
  }

}
