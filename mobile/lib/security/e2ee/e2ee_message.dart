import 'dart:convert';
import 'dart:typed_data';

class E2eeMessage {
  const E2eeMessage({
    required this.version,
    required this.senderDeviceId,
    required this.recipientDeviceId,
    required this.messageId,
    required this.ciphertext,
    required this.createdAt,
    this.isPreKeyMessage = false,
  });

  final int version;
  final String senderDeviceId;
  final String recipientDeviceId;
  final String messageId;
  final Uint8List ciphertext;
  final DateTime createdAt;
  final bool isPreKeyMessage;

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'sender_device_id': senderDeviceId,
      'recipient_device_id': recipientDeviceId,
      'message_id': messageId,
      'ciphertext': base64Encode(ciphertext),
      'created_at': createdAt.toUtc().toIso8601String(),
      'is_prekey_message': isPreKeyMessage,
    };
  }

  factory E2eeMessage.fromJson(
    Map<String, dynamic> json,
  ) {
    final ciphertextValue = json['ciphertext'];

    if (ciphertextValue is! String) {
      throw const FormatException(
        'Encrypted message ciphertext must be base64 text.',
      );
    }

    final version = json['version'];

    if (version is! int) {
      throw const FormatException(
        'Encrypted message version must be an integer.',
      );
    }

    final senderDeviceId =
        json['sender_device_id'];

    final recipientDeviceId =
        json['recipient_device_id'];

    final messageId =
        json['message_id'];

    final createdAt =
        json['created_at'];

    if (senderDeviceId is! String ||
        recipientDeviceId is! String ||
        messageId is! String ||
        createdAt is! String) {
      throw const FormatException(
        'Encrypted message contains invalid metadata.',
      );
    }

    final parsedDate =
        DateTime.tryParse(createdAt);

    if (parsedDate == null) {
      throw const FormatException(
        'Encrypted message contains an invalid timestamp.',
      );
    }

    final preKey =
        json['is_prekey_message'];

    if (preKey != null && preKey is! bool) {
      throw const FormatException(
        'is_prekey_message must be boolean.',
      );
    }

    return E2eeMessage(
      version: version,
      senderDeviceId: senderDeviceId,
      recipientDeviceId: recipientDeviceId,
      messageId: messageId,
      ciphertext: base64Decode(ciphertextValue),
      createdAt: parsedDate.toUtc(),
      isPreKeyMessage: preKey ?? false,
    );
  }
}
