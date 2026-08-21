import 'dart:typed_data';

import 'package:libsignal/libsignal.dart';

import '../../storage/local_database.dart';

class SqliteLibsignalSessionStore implements SessionStore {
  SqliteLibsignalSessionStore({
    required this.database,
  });

  final LocalDatabase database;

  String _addressKey(ProtocolAddress address) {
    return '${address.name()}:${address.deviceId()}';
  }

  @override
  Future<SessionRecord?> loadSession(
    ProtocolAddress address,
  ) async {
    final serialized = await database.readSignalSession(
      _addressKey(address),
    );

    if (serialized == null) {
      return null;
    }

    return SessionRecord.deserialize(
      bytes: serialized.toList(),
    );
  }

  @override
  Future<void> storeSession(
    ProtocolAddress address,
    SessionRecord record,
  ) async {
    final serialized = record.serialize();

    await database.saveSignalSession(
      address: _addressKey(address),
      serializedSession: Uint8List.fromList(serialized),
    );
  }

  @override
  Future<bool> containsSession(
    ProtocolAddress address,
  ) {
    return database.hasSignalSession(
      _addressKey(address),
    );
  }

  @override
  Future<void> deleteSession(
    ProtocolAddress address,
  ) {
    return database.deleteSignalSession(
      _addressKey(address),
    );
  }

  @override
  Future<void> deleteAllSessions(
    String name,
  ) {
    return database.deleteAllSignalSessions(name);
  }

  @override
  Future<List<int>> getSubDeviceSessions(
    String name,
  ) {
    return database.getSignalSubDeviceSessions(name);
  }
}
