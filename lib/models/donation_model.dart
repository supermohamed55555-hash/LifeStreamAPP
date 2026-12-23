class DonationModel {
  final String id;
  final String requestId;
  final String donorId;
  final String status; // 'pending', 'confirmed', 'cancelled', 'completed'
  final String verificationCode;
  final String createdAt;

  const DonationModel({
    required this.id,
    required this.requestId,
    required this.donorId,
    this.status = 'confirmed',
    required this.verificationCode,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'requestId': requestId,
      'donorId': donorId,
      'status': status,
      'verificationCode': verificationCode,
      'createdAt': createdAt,
    };
  }

  factory DonationModel.fromMap(Map<String, dynamic> map) {
    return DonationModel(
      id: map['id'] ?? '',
      requestId: map['requestId'] ?? '',
      donorId: map['donorId'] ?? '',
      status: map['status'] ?? 'confirmed',
      verificationCode: map['verificationCode'] ?? '',
      createdAt: map['createdAt'] ?? '',
    );
  }

  DonationModel copyWith({
    String? id,
    String? requestId,
    String? donorId,
    String? status,
    String? verificationCode,
    String? createdAt,
  }) {
    return DonationModel(
      id: id ?? this.id,
      requestId: requestId ?? this.requestId,
      donorId: donorId ?? this.donorId,
      status: status ?? this.status,
      verificationCode: verificationCode ?? this.verificationCode,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
