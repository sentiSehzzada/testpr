import 'dart:typed_data';

import 'package:libsignal/libsignal.dart';

class E2eeSession {
  E2eeSession({
    required this.address,
    required this.record,
  });

  final ProtocolAddress address;
  final SessionRecord record;

  Uint8List serialize() {
    return record.serialize();
  }

  static E2eeSession deserialize({
    required ProtocolAddress address,
    required Uint8List serialized,
  }) {
    return E2eeSession(
      address: address,
      record: SessionRecord.deserialize(
        bytes: serialized,
      ),
    );
  }
}
