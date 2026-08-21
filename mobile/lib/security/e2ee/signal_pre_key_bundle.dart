import 'package:libsignal/libsignal.dart';

import '../../storage/local_database.dart';
import 'signal_identity.dart';

class SignalPreKeyBundle {
  SignalPreKeyBundle({
    required this.identity,
    required this.registrationId,
    required this.deviceId,
    required this.database,
  });

  final SignalIdentity identity;
  final int registrationId;
  final int deviceId;
  final LocalDatabase database;

  Future<PreKeyBundle> build() async {
    final preKeyIds =
        await database.getAllSignalPreKeyIds();

    if (preKeyIds.isEmpty) {
      throw StateError(
        'No Signal pre-key is available.',
      );
    }

    final signedPreKeyIds =
        await database.getAllSignedPreKeyIds();

    if (signedPreKeyIds.isEmpty) {
      throw StateError(
        'No Signal signed pre-key is available.',
      );
    }

    final kyberPreKeyIds =
        await database.getAllKyberPreKeyIds();

    if (kyberPreKeyIds.isEmpty) {
      throw StateError(
        'No Signal Kyber pre-key is available.',
      );
    }

    final preKeyId = preKeyIds.first;
    final signedPreKeyId = signedPreKeyIds.last;
    final kyberPreKeyId = kyberPreKeyIds.last;

    final preKeyBytes =
        await database.readSignalPreKey(preKeyId);

    final signedPreKeyBytes =
        await database.readSignedPreKey(
      signedPreKeyId,
    );

    final kyberPreKeyBytes =
        await database.readKyberPreKey(
      kyberPreKeyId,
    );

    if (preKeyBytes == null ||
        signedPreKeyBytes == null ||
        kyberPreKeyBytes == null) {
      throw StateError(
        'Signal pre-key record is missing.',
      );
    }

    final signedPreKey =
        SignedPreKeyRecord.deserialize(
      bytes: signedPreKeyBytes.toList(),
    );

    final kyberPreKey =
        KyberPreKeyRecord.deserialize(
      bytes: kyberPreKeyBytes.toList(),
    );

    final preKey =
        PreKeyRecord.deserialize(
      bytes: preKeyBytes.toList(),
    );

    return PreKeyBundle(
      registrationId: registrationId,
      deviceId: deviceId,
      preKeyId: preKeyId,
      preKeyPublic: preKey.publicKey(),
      signedPreKeyId: signedPreKeyId,
      signedPreKeyPublic:
          signedPreKey.publicKey().toList(),
      signedPreKeySignature:
          signedPreKey.signature(),
      identityKey:
          identity.keyPair.publicKey.toList(),
      kyberPreKeyId: kyberPreKeyId,
      kyberPreKeyPublic:
          kyberPreKey.getPublicKey().serialize().toList(),
      kyberPreKeySignature:
          kyberPreKey.signature(),
    );
  }
}
