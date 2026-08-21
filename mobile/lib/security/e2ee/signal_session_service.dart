import 'dart:typed_data';

import 'package:libsignal/libsignal.dart';

import '../../storage/local_database.dart';
import 'signal_identity.dart';
import 'sqlite_identity_key_store.dart';
import 'sqlite_kyber_pre_key_store.dart';
import 'sqlite_libsignal_session_store.dart';
import 'sqlite_pre_key_store.dart';
import 'sqlite_signed_pre_key_store.dart';

class SignalSessionService {
  SignalSessionService({
    required this.database,
    required this.identity,
    required this.localAddress,
  });

  final LocalDatabase database;
  final SignalIdentity identity;
  final ProtocolAddress localAddress;

  late final SqliteLibsignalSessionStore _sessionStore =
      SqliteLibsignalSessionStore(database: database);

  late final SqlitePreKeyStore _preKeyStore =
      SqlitePreKeyStore(database);

  late final SqliteSignedPreKeyStore _signedPreKeyStore =
      SqliteSignedPreKeyStore(database);

  late final SqliteKyberPreKeyStore _kyberPreKeyStore =
      SqliteKyberPreKeyStore(database);

  late final SqliteIdentityKeyStore _identityStore =
      SqliteIdentityKeyStore(
        database: database,
        identityKeyPair: identity.keyPair,
        registrationId: identity.registrationId,
      );

  SessionBuilder createSessionBuilder() {
    return SessionBuilder(
      localAddress: localAddress,
      sessionStore: _sessionStore,
      identityKeyStore: _identityStore,
    );
  }

  SessionCipher createSessionCipher() {
    return SessionCipher(
      localAddress: localAddress,
      sessionStore: _sessionStore,
      identityKeyStore: _identityStore,
      preKeyStore: _preKeyStore,
      signedPreKeyStore: _signedPreKeyStore,
      kyberPreKeyStore: _kyberPreKeyStore,
    );
  }

  Future<void> establishSession({
    required ProtocolAddress remoteAddress,
    required PreKeyBundle remoteBundle,
  }) async {
    final builder = createSessionBuilder();

    await builder.processPreKeyBundle(
      remoteAddress,
      remoteBundle,
    );
  }

  Future<CiphertextMessage> encrypt({
    required ProtocolAddress remoteAddress,
    required Uint8List plaintext,
  }) async {
    final cipher = createSessionCipher();

    return cipher.encrypt(
      remoteAddress,
      plaintext,
    );
  }

  Future<Uint8List> decrypt({
    required ProtocolAddress remoteAddress,
    required CiphertextMessage message,
  }) async {
    final cipher = createSessionCipher();

    return cipher.decrypt(
      remoteAddress,
      message,
    );
  }
}
