class IncomingCallEvent {
  final String callId;
  final String appointmentId;
  final String callType; // "VIDEO" | "AUDIO"
  final String callerName;
  final String callerRole; // "doctor" | "member"

  IncomingCallEvent({
    required this.callId,
    required this.appointmentId,
    required this.callType,
    required this.callerName,
    required this.callerRole,
  });

  bool get isVideo => callType.toUpperCase() == 'VIDEO';

  factory IncomingCallEvent.fromJson(Map<String, dynamic> json) {
    return IncomingCallEvent(
      callId: json['callId']?.toString() ?? '',
      appointmentId: json['appointmentId']?.toString() ?? '',
      callType: (json['callType']?.toString() ?? 'VIDEO').toUpperCase(),
      callerName: json['callerName']?.toString() ?? 'Oceanic Health',
      callerRole: (json['callerRole']?.toString() ?? 'member').toLowerCase(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'callId': callId,
      'appointmentId': appointmentId,
      'callType': callType,
      'callerName': callerName,
      'callerRole': callerRole,
    };
  }
}

class CallStatusChangedEvent {
  final String callId;
  final String appointmentId;
  final String status; // "ACCEPTED" | "DECLINED" | "ENDED"

  CallStatusChangedEvent({
    required this.callId,
    required this.appointmentId,
    required this.status,
  });

  bool get isAccepted => status.toUpperCase() == 'ACCEPTED';
  bool get isDeclined => status.toUpperCase() == 'DECLINED';

  factory CallStatusChangedEvent.fromJson(Map<String, dynamic> json) {
    return CallStatusChangedEvent(
      callId: json['callId']?.toString() ?? '',
      appointmentId: json['appointmentId']?.toString() ?? '',
      status: (json['status']?.toString() ?? '').toUpperCase(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'callId': callId,
      'appointmentId': appointmentId,
      'status': status,
    };
  }
}