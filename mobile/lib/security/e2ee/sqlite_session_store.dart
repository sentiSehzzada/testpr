import 'dart:typed_data';

import 'session_store.dart';

class SqliteSessionStore implements E2eeSessionStore {
  SqliteSessionStore({
    required Future<Uint8List?> Function(String address) reader,
    required Future<void> Function(
      String address,
      Uint8List serializedSession,
    ) writer,
    required Future<void> Function(String address) remover,
    required Future<bool> Function(String address) exists,
    required Future<void> Function() clearer,
  })  : _reader = reader,
        _writer = writer,
        _remover = remover,
        _exists = exists,
        _clearer = clearer;

  final Future<Uint8List?> Function(String address) _reader;
  final Future<void> Function(
    String address,
    Uint8List serializedSession,
  ) _writer;
  final Future<void> Function(String address) _remover;
  final Future<bool> Function(String address) _exists;
  final Future<void> Function() _clearer;

  @override
  Future<Uint8List?> readSession(
    String address,
  ) {
    return _reader(address);
  }

  @override
  Future<void> writeSession(
    String address,
    Uint8List serializedSession,
  ) {
    return _writer(
      address,
      serializedSession,
    );
  }

  @override
  Future<void> deleteSession(
    String address,
  ) {
    return _remover(address);
  }

  @override
  Future<bool> containsSession(
    String address,
  ) {
    return _exists(address);
  }

  @override
  Future<void> clear() {
    return _clearer();
  }
}
