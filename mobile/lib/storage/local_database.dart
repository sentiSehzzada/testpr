import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

class LocalDatabase {
  LocalDatabase({
    required this.databaseKey,
  });

  static const int _version = 2;
  static const String _databaseName = 'private_family_messenger.db';

  final String databaseKey;

  Database? _database;

  Future<Database> get database async {
    final existing = _database;

    if (existing != null && existing.isOpen) {
      return existing;
    }

    return _open();
  }

  Future<Database> _open() async {
    final directory = await getApplicationDocumentsDirectory();

    final databasePath = path.join(
      directory.path,
      _databaseName,
    );

    final database = await openDatabase(
      databasePath,
      password: databaseKey,
      version: _version,
      onConfigure: _configure,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );

    _database = database;

    return database;
  }

  Future<void> _configure(Database database) async {
    await database.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _createDatabase(
    Database database,
    int version,
  ) async {
    await database.transaction(
      (transaction) async {
        await transaction.execute('''
          CREATE TABLE device_state (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            device_id TEXT NOT NULL,
            identity_fingerprint TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');

        await transaction.execute('''
          CREATE TABLE key_state (
            key_name TEXT PRIMARY KEY,
            key_version INTEGER NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');

        await transaction.execute('''
          CREATE TABLE signal_sessions (
            address TEXT PRIMARY KEY,
            serialized_session BLOB NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');

        await transaction.execute('''
          CREATE TABLE signal_remote_identities (
            address TEXT PRIMARY KEY,
            identity_key BLOB NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');

        await transaction.execute('''
          CREATE TABLE signal_prekeys (
            key_id INTEGER PRIMARY KEY,
            serialized_record BLOB NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');

        await transaction.execute('''
          CREATE TABLE signal_signed_prekeys (
            key_id INTEGER PRIMARY KEY,
            serialized_record BLOB NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');

        await transaction.execute('''
          CREATE TABLE signal_kyber_prekeys (
            key_id INTEGER PRIMARY KEY,
            serialized_record BLOB NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');

        await transaction.execute('''
          CREATE TABLE signal_kyber_agreements (
            agreement_key TEXT PRIMARY KEY,
            kyber_prekey_id INTEGER NOT NULL,
            signed_prekey_id INTEGER NOT NULL,
            base_key BLOB NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');

        await transaction.execute('''
          CREATE TABLE conversations (
            id TEXT PRIMARY KEY,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');

        await transaction.execute('''
          CREATE TABLE messages (
            id TEXT PRIMARY KEY,
            conversation_id TEXT NOT NULL,
            sender_device_id TEXT NOT NULL,
            ciphertext BLOB NOT NULL,
            created_at INTEGER NOT NULL,
            delivered_at INTEGER,
            read_at INTEGER,
            FOREIGN KEY (conversation_id)
              REFERENCES conversations(id)
              ON DELETE CASCADE
          )
        ''');

        await transaction.execute('''
          CREATE INDEX idx_messages_conversation_created
          ON messages(conversation_id, created_at)
        ''');

        await _createE2eeTables(transaction);
      },
    );
  }

  Future<void> _createE2eeTables(DatabaseExecutor database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS signal_sessions (
        address TEXT PRIMARY KEY,
        serialized_session BLOB NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS signal_remote_identities (
        address TEXT PRIMARY KEY,
        identity_key BLOB NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS signal_prekeys (
        key_id INTEGER PRIMARY KEY,
        serialized_record BLOB NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS signal_signed_prekeys (
        key_id INTEGER PRIMARY KEY,
        serialized_record BLOB NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS signal_kyber_prekeys (
        key_id INTEGER PRIMARY KEY,
        serialized_record BLOB NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _upgradeDatabase(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2 && newVersion >= 2) {
      await database.transaction(
        (transaction) async {
          await transaction.execute('''
            ALTER TABLE device_state
            ADD COLUMN last_server_sync INTEGER
          ''');

          await _createE2eeTables(transaction);
        },
      );
    }
  }

  Future<void> saveDeviceState({
    required String deviceId,
    required String identityFingerprint,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert(
      'device_state',
      {
        'id': 1,
        'device_id': deviceId,
        'identity_fingerprint': identityFingerprint,
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearDeviceState() async {
    final db = await database;

    await db.delete(
      'device_state',
      where: 'id = ?',
      whereArgs: const [1],
    );
  }

  Future<Map<String, Object?>?> readDeviceState() async {
    final db = await database;

    final rows = await db.query(
      'device_state',
      where: 'id = ?',
      whereArgs: const [1],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return rows.first;
  }

  Future<void> saveSignalSession({
    required String address,
    required Uint8List serializedSession,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert(
      'signal_sessions',
      {
        'address': address,
        'serialized_session': serializedSession,
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Uint8List?> readSignalSession(
    String address,
  ) async {
    final db = await database;

    final rows = await db.query(
      'signal_sessions',
      columns: const ['serialized_session'],
      where: 'address = ?',
      whereArgs: [address],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    final value = rows.first['serialized_session'];

    if (value is Uint8List) {
      return Uint8List.fromList(value);
    }

    if (value is List<int>) {
      return Uint8List.fromList(value);
    }

    throw StateError(
      'Invalid serialized Signal session stored for $address.',
    );
  }

  Future<void> deleteSignalSession(
    String address,
  ) async {
    final db = await database;

    await db.delete(
      'signal_sessions',
      where: 'address = ?',
      whereArgs: [address],
    );
  }

  Future<bool> hasSignalSession(
    String address,
  ) async {
    final db = await database;

    final result = await db.rawQuery(
      '''
      SELECT EXISTS(
        SELECT 1
        FROM signal_sessions
        WHERE address = ?
      ) AS present
      ''',
      [address],
    );

    return result.first['present'] == 1;
  }

  Future<void> clearSignalSessions() async {
    final db = await database;

    await db.delete('signal_sessions');
  }

  Future<void> saveRemoteIdentity({
    required String address,
    required Uint8List identityKey,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert(
      'signal_remote_identities',
      {
        'address': address,
        'identity_key': identityKey,
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Uint8List?> readRemoteIdentity(
    String address,
  ) async {
    final db = await database;

    final rows = await db.query(
      'signal_remote_identities',
      columns: const ['identity_key'],
      where: 'address = ?',
      whereArgs: [address],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    final value = rows.first['identity_key'];

    if (value is Uint8List) {
      return Uint8List.fromList(value);
    }

    if (value is List<int>) {
      return Uint8List.fromList(value);
    }

    throw StateError(
      'Invalid remote identity stored for $address.',
    );
  }

  Future<void> deleteRemoteIdentity(
    String address,
  ) async {
    final db = await database;

    await db.delete(
      'signal_remote_identities',
      where: 'address = ?',
      whereArgs: [address],
    );
  }

  Future<void> clearRemoteIdentities() async {
    final db = await database;

    await db.delete('signal_remote_identities');
  }

  Future<void> saveSignalPreKey({
    required int keyId,
    required Uint8List serializedRecord,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert(
      'signal_prekeys',
      {
        'key_id': keyId,
        'serialized_record': serializedRecord,
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Uint8List?> readSignalPreKey(
    int keyId,
  ) async {
    final db = await database;

    final rows = await db.query(
      'signal_prekeys',
      columns: const ['serialized_record'],
      where: 'key_id = ?',
      whereArgs: [keyId],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return _blob(
      rows.first['serialized_record'],
      'prekey $keyId',
    );
  }

  Future<void> deleteSignalPreKey(
    int keyId,
  ) async {
    final db = await database;

    await db.delete(
      'signal_prekeys',
      where: 'key_id = ?',
      whereArgs: [keyId],
    );
  }

  Future<void> clearSignalPreKeys() async {
    final db = await database;

    await db.delete('signal_prekeys');
  }

  Future<void> saveSignedPreKey({
    required int keyId,
    required Uint8List serializedRecord,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert(
      'signal_signed_prekeys',
      {
        'key_id': keyId,
        'serialized_record': serializedRecord,
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Uint8List?> readSignedPreKey(
    int keyId,
  ) async {
    final db = await database;

    final rows = await db.query(
      'signal_signed_prekeys',
      columns: const ['serialized_record'],
      where: 'key_id = ?',
      whereArgs: [keyId],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return _blob(
      rows.first['serialized_record'],
      'signed prekey $keyId',
    );
  }

  Future<void> deleteSignedPreKey(
    int keyId,
  ) async {
    final db = await database;

    await db.delete(
      'signal_signed_prekeys',
      where: 'key_id = ?',
      whereArgs: [keyId],
    );
  }

  Future<void> clearSignedPreKeys() async {
    final db = await database;

    await db.delete('signal_signed_prekeys');
  }


  Future<bool> hasSignedPreKey(int keyId) async {
    final db = await database;

    final rows = await db.query(
      'signal_signed_prekeys',
      columns: const ['key_id'],
      where: 'key_id = ?',
      whereArgs: [keyId],
      limit: 1,
    );

    return rows.isNotEmpty;
  }

  Future<List<int>> getAllSignedPreKeyIds() async {
    final db = await database;

    final rows = await db.query(
      'signal_signed_prekeys',
      columns: const ['key_id'],
      orderBy: 'key_id ASC',
    );

    return rows
        .map((row) => row['key_id'])
        .whereType<int>()
        .toList();
  }

  Future<void> saveKyberPreKey({
    required int keyId,
    required Uint8List serializedRecord,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert(
      'signal_kyber_prekeys',
      {
        'key_id': keyId,
        'serialized_record': serializedRecord,
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Uint8List?> readKyberPreKey(
    int keyId,
  ) async {
    final db = await database;

    final rows = await db.query(
      'signal_kyber_prekeys',
      columns: const ['serialized_record'],
      where: 'key_id = ?',
      whereArgs: [keyId],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return _blob(
      rows.first['serialized_record'],
      'Kyber prekey $keyId',
    );
  }


  Future<bool> hasKyberPreKey(int keyId) async {
    final db = await database;

    final rows = await db.query(
      'signal_kyber_prekeys',
      columns: const ['key_id'],
      where: 'key_id = ?',
      whereArgs: [keyId],
      limit: 1,
    );

    return rows.isNotEmpty;
  }

  Future<List<int>> getAllKyberPreKeyIds() async {
    final db = await database;

    final rows = await db.query(
      'signal_kyber_prekeys',
      columns: const ['key_id'],
      orderBy: 'key_id ASC',
    );

    return rows
        .map((row) => row['key_id'])
        .whereType<int>()
        .toList();
  }

  Future<void> deleteKyberPreKey(
    int keyId,
  ) async {
    final db = await database;

    await db.delete(
      'signal_kyber_prekeys',
      where: 'key_id = ?',
      whereArgs: [keyId],
    );
  }

  Future<void> clearKyberPreKeys() async {
    final db = await database;

    await db.delete('signal_kyber_prekeys');
  }


  Future<bool> hasSignalPreKey(int keyId) async {
    final db = await database;

    final rows = await db.query(
      'signal_prekeys',
      columns: const ['key_id'],
      where: 'key_id = ?',
      whereArgs: [keyId],
      limit: 1,
    );

    return rows.isNotEmpty;
  }

  Future<List<int>> getAllSignalPreKeyIds() async {
    final db = await database;

    final rows = await db.query(
      'signal_prekeys',
      columns: const ['key_id'],
      orderBy: 'key_id ASC',
    );

    return rows
        .map((row) => row['key_id'])
        .whereType<int>()
        .toList();
  }

  Uint8List _blob(
    Object? value,
    String description,
  ) {
    if (value is Uint8List) {
      return Uint8List.fromList(value);
    }

    if (value is List<int>) {
      return Uint8List.fromList(value);
    }

    throw StateError(
      'Invalid serialized $description stored in database.',
    );
  }


  Future<void> deleteAllSignalSessions(
    String name,
  ) async {
    final db = await database;

    await db.delete(
      'signal_sessions',
      where: 'address LIKE ?',
      whereArgs: ['$name:%'],
    );
  }

  Future<List<int>> getSignalSubDeviceSessions(
    String name,
  ) async {
    final db = await database;

    final rows = await db.query(
      'signal_sessions',
      columns: const ['address'],
      where: 'address LIKE ?',
      whereArgs: ['$name:%'],
    );

    final deviceIds = <int>[];

    for (final row in rows) {
      final address = row['address'];

      if (address is! String) {
        continue;
      }

      final separator = address.lastIndexOf(':');

      if (separator == -1 || separator == address.length - 1) {
        continue;
      }

      final deviceId = int.tryParse(
        address.substring(separator + 1),
      );

      if (deviceId != null) {
        deviceIds.add(deviceId);
      }
    }

    return deviceIds;
  }

  Future<void> close() async {
    final db = _database;

    if (db == null) {
      return;
    }

    if (db.isOpen) {
      await db.close();
    }

    _database = null;
  }
}