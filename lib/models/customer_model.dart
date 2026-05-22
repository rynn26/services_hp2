class CustomerModel {
  final String id;
  final String name;
  final String phone;
  final String createdAt;

  CustomerModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'phone': phone,
    'created_at': createdAt,
  };

  factory CustomerModel.fromMap(Map<String, dynamic> map) => CustomerModel(
    id:        map['id']?.toString() ?? '',
    name:      map['name'] ?? '',
    phone:     map['phone'] ?? '',
    createdAt: map['created_at']?.toString() ?? DateTime.now().toIso8601String(),
  );
}
