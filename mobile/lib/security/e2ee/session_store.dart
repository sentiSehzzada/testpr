import 'dart:typed_data';

abstract interface class E2eeSessionStore {
  Future<Uint8List?> readSession(
    String address,
  );

  Future<void> writeSession(
    String address,
    Uint8List serializedSession,
  );

  Future<void> deleteSession(
    String address,
  );

  Future<bool> containsSession(
    String address,
  );

  Future<void> clear();
}
