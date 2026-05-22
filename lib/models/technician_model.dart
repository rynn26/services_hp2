class TechnicianModel {
  final String id;
  final String name;
  final String phone;
  final String specialization;
  final bool isActive;

  TechnicianModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.specialization,
    required this.isActive,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'phone': phone,
    'specialization': specialization,
    'is_active': isActive, // Supabase menggunakan boolean native
  };

  factory TechnicianModel.fromMap(Map<String, dynamic> map) => TechnicianModel(
    id:             map['id']?.toString() ?? '',
    name:           map['name'] ?? '',
    phone:          map['phone'] ?? '',
    specialization: map['specialization'] ?? '',
    // Supabase returns bool, SQLite returns int — handle keduanya
    isActive: map['is_active'] == true || map['is_active'] == 1,
  );
}
