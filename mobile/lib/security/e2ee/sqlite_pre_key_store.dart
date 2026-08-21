import 'package:libsignal/libsignal.dart';

import '../../storage/local_database.dart';

class SqlitePreKeyStore implements PreKeyStore {
  SqlitePreKeyStore(this._database);

  final LocalDatabase _database;

  @override
  Future<PreKeyRecord?> loadPreKey(int preKeyId) async {
    final data = await _database.readSignalPreKey(preKeyId);

    if (data == null) {
      return null;
    }

    return PreKeyRecord.deserialize(
      bytes: data.toList(),
    );
  }

  @override
  Future<void> storePreKey(
    int preKeyId,
    PreKeyRecord record,
  ) async {
    await _database.saveSignalPreKey(
      keyId: preKeyId,
      serializedRecord: record.serialize(),
    );
  }

  @override
  Future<bool> containsPreKey(int preKeyId) {
    return _database.hasSignalPreKey(preKeyId);
  }

  @override
  Future<void> removePreKey(int preKeyId) {
    return _database.deleteSignalPreKey(preKeyId);
  }

  @override
  Future<List<int>> getAllPreKeyIds() async {
    return _database.getAllSignalPreKeyIds();
  }
}
