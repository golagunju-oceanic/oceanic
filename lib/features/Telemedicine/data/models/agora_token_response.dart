class AgoraTokenResponse {
  final String appId;
  final String token;
  final String channel;
  final int uid;
  final String role; // "doctor" | "member"
  final String callType; // "VIDEO" | "AUDIO"
  final String appointmentId;
  final int durationMinutes;

  AgoraTokenResponse({
    required this.appId,
    required this.token,
    required this.channel,
    required this.uid,
    required this.role,
    required this.callType,
    required this.appointmentId,
    required this.durationMinutes,
  });

  bool get isVideo => callType.toUpperCase() == 'VIDEO';
  bool get isAudio => callType.toUpperCase() == 'AUDIO';
  bool get isDoctor => role.toLowerCase() == 'doctor';

  factory AgoraTokenResponse.fromJson(Map<String, dynamic> json) {
    return AgoraTokenResponse(
      appId: json['appId']?.toString() ?? '',
      token: json['token']?.toString() ?? '',
      channel: json['channel']?.toString() ?? '',
      uid: json['uid'] is int
          ? json['uid'] as int
          : int.tryParse(json['uid']?.toString() ?? '0') ?? 0,
      role: json['role']?.toString() ?? 'member',
      callType: (json['callType']?.toString() ?? 'VIDEO').toUpperCase(),
      appointmentId: json['appointmentId']?.toString() ?? '',
      durationMinutes: json['durationMinutes'] is int
          ? json['durationMinutes'] as int
          : int.tryParse(json['durationMinutes']?.toString() ?? '30') ?? 30,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'appId': appId,
      'token': token,
      'channel': channel,
      'uid': uid,
      'role': role,
      'callType': callType,
      'appointmentId': appointmentId,
      'durationMinutes': durationMinutes,
    };
  }

  AgoraTokenResponse copyWith({
    String? appId,
    String? token,
    String? channel,
    int? uid,
    String? role,
    String? callType,
    String? appointmentId,
    int? durationMinutes,
  }) {
    return AgoraTokenResponse(
      appId: appId ?? this.appId,
      token: token ?? this.token,
      channel: channel ?? this.channel,
      uid: uid ?? this.uid,
      role: role ?? this.role,
      callType: callType ?? this.callType,
      appointmentId: appointmentId ?? this.appointmentId,
      durationMinutes: durationMinutes ?? this.durationMinutes,
    );
  }
}
