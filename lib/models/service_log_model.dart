class ServiceLogModel {
  final String id;
  final String serviceId;
  final String actor;
  final String action;
  final String? photoPath;
  final String createdAt;

  ServiceLogModel({
    required this.id,
    required this.serviceId,
    required this.actor,
    required this.action,
    this.photoPath,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'service_id': serviceId,
    'actor': actor,
    'action': action,
    'photo_path': photoPath,
    'created_at': createdAt,
  };

  factory ServiceLogModel.fromMap(Map<String, dynamic> map) => ServiceLogModel(
    id:        map['id']?.toString() ?? '',
    serviceId: map['service_id']?.toString() ?? '',
    actor:     map['actor'] ?? '',
    action:    map['action'] ?? '',
    photoPath: map['photo_path'],
    createdAt: map['created_at']?.toString() ?? DateTime.now().toIso8601String(),
  );
}
