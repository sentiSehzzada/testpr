import 'dart:convert';

import 'package:http/http.dart' as http;

class FamilyDevice {
  const FamilyDevice({
    required this.deviceId,
    required this.userId,
    required this.username,
    required this.displayName,
    required this.deviceName,
  });

  final String deviceId;
  final String userId;
  final String username;
  final String displayName;
  final String deviceName;

  factory FamilyDevice.fromJson(Map<String, dynamic> json) {
    return FamilyDevice(
      deviceId: json['device_id'] as String,
      userId: json['user_id'] as String,
      username: json['username'] as String,
      displayName: json['display_name'] as String,
      deviceName: json['device_name'] as String,
    );
  }
}

class FamilyApi {
  FamilyApi({
    required this.baseUrl,
  });

  final String baseUrl;

  Future<List<FamilyDevice>> getFamily() async {
    final response = await http.get(
      Uri.parse('$baseUrl/v1/devices/family'),
    );

    if (response.statusCode != 200) {
      throw StateError(
        'Family device lookup failed: '
        '${response.statusCode} ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! List) {
      throw StateError('Invalid family device response.');
    }

    return decoded
        .map(
          (item) => FamilyDevice.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }
}
