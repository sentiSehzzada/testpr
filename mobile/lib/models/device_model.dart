class DeviceModel {
  const DeviceModel({
    required this.deviceId,
    required this.identityFingerprint,
    required this.createdAt,
  });

  final String deviceId;
  final String identityFingerprint;
  final DateTime createdAt;

  Map<String, Object?> toJson() {
    return {
      'device_id': deviceId,
      'identity_fingerprint': identityFingerprint,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory DeviceModel.fromDatabase(
    Map<String, Object?> row,
  ) {
    final deviceId = row['device_id'];

    final fingerprint = row['identity_fingerprint'];

    final createdAt = row['created_at'];

    if (deviceId is! String ||
        fingerprint is! String ||
        createdAt is! int) {
      throw const FormatException(
        'Invalid device state stored in local database.',
      );
    }

    return DeviceModel(
      deviceId: deviceId,
      identityFingerprint: fingerprint,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        createdAt,
        isUtc: true,
      ),
    );
  }
}
