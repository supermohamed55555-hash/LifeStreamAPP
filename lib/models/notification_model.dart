class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String timestamp;
  final String type; // 'criticalRequest', 'thanks', 'medicalUpdate', 'fieldCampaign', 'general'
  final bool isRead;
  final String? relatedRequestId;
  final String? hospitalName;
  final String? distanceText;

  const NotificationModel({
    required this.id,
    this.userId = '',
    required this.title,
    required this.body,
    required this.timestamp,
    required this.type,
    this.isRead = false,
    this.relatedRequestId,
    this.hospitalName,
    this.distanceText,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'body': body,
      'timestamp': timestamp,
      'type': type,
      'isRead': isRead,
      'relatedRequestId': relatedRequestId,
      'hospitalName': hospitalName,
      'distanceText': distanceText,
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      timestamp: map['timestamp'] ?? map['createdAt'] ?? '',
      type: map['type'] ?? 'general',
      isRead: map['isRead'] ?? false,
      relatedRequestId: map['relatedRequestId'],
      hospitalName: map['hospitalName'],
      distanceText: map['distanceText'],
    );
  }

  NotificationModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? body,
    String? timestamp,
    String? type,
    bool? isRead,
    String? relatedRequestId,
    String? hospitalName,
    String? distanceText,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      relatedRequestId: relatedRequestId ?? this.relatedRequestId,
      hospitalName: hospitalName ?? this.hospitalName,
      distanceText: distanceText ?? this.distanceText,
    );
  }
}
