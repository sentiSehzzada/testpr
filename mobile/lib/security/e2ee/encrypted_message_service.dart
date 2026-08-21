import 'dart:typed_data';

import 'package:libsignal/libsignal.dart';

import '../../network/message_api.dart';
import '../../storage/local_database.dart';
import 'signal_session_service.dart';

class EncryptedMessageService {
  EncryptedMessageService({
    required this.database,
    required this.sessionService,
    required this.messageApi,
    required this.localDeviceId,
  });

  final LocalDatabase database;
  final SignalSessionService sessionService;
  final MessageApi messageApi;
  final String localDeviceId;

  Future<Map<String, dynamic>> send({
    required String conversationId,
    required String recipientDeviceId,
    required ProtocolAddress remoteAddress,
    required Uint8List plaintext,
  }) async {
    final ciphertext = await sessionService.encrypt(
      remoteAddress: remoteAddress,
      plaintext: plaintext,
    );

    final response = await messageApi.send(
      conversationId: conversationId,
      senderDeviceId: localDeviceId,
      recipientDeviceId: recipientDeviceId,
      ciphertext: ciphertext.ciphertext,
      kind: 'signal',
    );

    return response;
  }

  Future<Uint8List> decrypt({
    required ProtocolAddress remoteAddress,
    required CiphertextMessage message,
  }) async {
    return sessionService.decrypt(
      remoteAddress: remoteAddress,
      message: message,
    );
  }
}
