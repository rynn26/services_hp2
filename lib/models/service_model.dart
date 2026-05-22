import 'package:uuid/uuid.dart';

// Status servis
enum ServiceStatus {
  menungguPengecekan,
  sedangDiperbaiki,
  menungguSparepart,
  selesai,
  sudahDiambil,
  dibatalkan,
}

extension ServiceStatusExtension on ServiceStatus {
  String get label {
    switch (this) {
      case ServiceStatus.menungguPengecekan: return 'Menunggu Pengecekan';
      case ServiceStatus.sedangDiperbaiki:   return 'Sedang Diperbaiki';
      case ServiceStatus.menungguSparepart:  return 'Menunggu Sparepart';
      case ServiceStatus.selesai:            return 'Selesai';
      case ServiceStatus.sudahDiambil:       return 'Sudah Diambil';
      case ServiceStatus.dibatalkan:         return 'Dibatalkan';
    }
  }

  String get key {
    switch (this) {
      case ServiceStatus.menungguPengecekan: return 'menunggu_pengecekan';
      case ServiceStatus.sedangDiperbaiki:   return 'sedang_diperbaiki';
      case ServiceStatus.menungguSparepart:  return 'menunggu_sparepart';
      case ServiceStatus.selesai:            return 'selesai';
      case ServiceStatus.sudahDiambil:       return 'sudah_diambil';
      case ServiceStatus.dibatalkan:         return 'dibatalkan';
    }
  }

  static ServiceStatus fromKey(String key) {
    switch (key) {
      case 'sedang_diperbaiki':   return ServiceStatus.sedangDiperbaiki;
      case 'menunggu_sparepart':  return ServiceStatus.menungguSparepart;
      case 'selesai':             return ServiceStatus.selesai;
      case 'sudah_diambil':       return ServiceStatus.sudahDiambil;
      case 'dibatalkan':          return ServiceStatus.dibatalkan;
      default:                    return ServiceStatus.menungguPengecekan;
    }
  }
}

class ServiceModel {
  final String id;
  final String invoiceNumber;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String? technicianId;
  final String? technicianName;
  final String deviceBrand;
  final String deviceType;
  final String complaint;
  final String physicalCondition;
  final String? photoBefore;
  final String? photoAfter;
  final double estimatedCost;
  final double downPayment;
  final double? finalCost;
  final ServiceStatus status;
  final int warrantyDays;
  final String? notes;
  final String? estimatedCompletionAt;
  final String createdAt;
  final String? updatedAt;
  final String? completedAt;
  final String? pickedUpAt;

  ServiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    this.technicianId,
    this.technicianName,
    required this.deviceBrand,
    required this.deviceType,
    required this.complaint,
    required this.physicalCondition,
    this.photoBefore,
    this.photoAfter,
    required this.estimatedCost,
    this.downPayment = 0.0,
    this.finalCost,
    required this.status,
    this.warrantyDays = 30,
    this.notes,
    this.estimatedCompletionAt,
    required this.createdAt,
    this.updatedAt,
    this.completedAt,
    this.pickedUpAt,
  });

  // Untuk Supabase insert/update (snake_case sesuai kolom)
  Map<String, dynamic> toSupabaseMap() => {
    'id': id,
    'invoice_number': invoiceNumber,
    'customer_id': customerId,
    'customer_name': customerName,
    'customer_phone': customerPhone,
    'technician_id': technicianId,
    'technician_name': technicianName,
    'device_brand': deviceBrand,
    'device_type': deviceType,
    'complaint': complaint,
    'physical_condition': physicalCondition,
    'photo_before': photoBefore,
    'photo_after': photoAfter,
    'estimated_cost': estimatedCost,
    'down_payment': downPayment,
    'final_cost': finalCost,
    'status': status.key,
    'warranty_days': warrantyDays,
    'notes': notes,
    'estimated_completion_at': estimatedCompletionAt,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'completed_at': completedAt,
    'picked_up_at': pickedUpAt,
  };

  // Alias untuk SQLite compat (tidak dipakai lagi tapi tidak merusak)
  Map<String, dynamic> toMap() => toSupabaseMap();

  // fromMap kompatibel dengan response Supabase (string ISO8601)
  factory ServiceModel.fromMap(Map<String, dynamic> map) => ServiceModel(
    id:                map['id']?.toString() ?? const Uuid().v4(),
    invoiceNumber:     map['invoice_number'] ?? '',
    customerId:        map['customer_id']?.toString() ?? '',
    customerName:      map['customer_name'] ?? '',
    customerPhone:     map['customer_phone'] ?? '',
    technicianId:      map['technician_id']?.toString(),
    technicianName:    map['technician_name'],
    deviceBrand:       map['device_brand'] ?? '',
    deviceType:        map['device_type'] ?? '',
    complaint:         map['complaint'] ?? '',
    physicalCondition: map['physical_condition'] ?? '',
    photoBefore:       map['photo_before'],
    photoAfter:        map['photo_after'],
    estimatedCost:     (map['estimated_cost'] as num?)?.toDouble() ?? 0,
    downPayment:       (map['down_payment'] as num?)?.toDouble() ?? 0,
    finalCost:         (map['final_cost'] as num?)?.toDouble(),
    status:            ServiceStatusExtension.fromKey(map['status'] ?? ''),
    warrantyDays:      (map['warranty_days'] as num?)?.toInt() ?? 30,
    notes:             map['notes'],
    estimatedCompletionAt: map['estimated_completion_at']?.toString(),
    createdAt:         map['created_at']?.toString() ?? DateTime.now().toIso8601String(),
    updatedAt:         map['updated_at']?.toString(),
    completedAt:       map['completed_at']?.toString(),
    pickedUpAt:        map['picked_up_at']?.toString(),
  );

  ServiceModel copyWith({
    String? technicianId,
    String? technicianName,
    String? photoAfter,
    double? finalCost,
    ServiceStatus? status,
    String? notes,
    String? estimatedCompletionAt,
    String? updatedAt,
    String? completedAt,
    String? pickedUpAt,
  }) => ServiceModel(
    id: id,
    invoiceNumber: invoiceNumber,
    customerId: customerId,
    customerName: customerName,
    customerPhone: customerPhone,
    technicianId:  technicianId  ?? this.technicianId,
    technicianName: technicianName ?? this.technicianName,
    deviceBrand: deviceBrand,
    deviceType: deviceType,
    complaint: complaint,
    physicalCondition: physicalCondition,
    photoBefore: photoBefore,
    photoAfter:  photoAfter  ?? this.photoAfter,
    estimatedCost: estimatedCost,
    downPayment: downPayment,
    finalCost:    finalCost   ?? this.finalCost,
    status:       status      ?? this.status,
    warrantyDays: warrantyDays,
    notes:        notes        ?? this.notes,
    estimatedCompletionAt: estimatedCompletionAt ?? this.estimatedCompletionAt,
    createdAt: createdAt,
    updatedAt:    updatedAt    ?? this.updatedAt,
    completedAt:  completedAt  ?? this.completedAt,
    pickedUpAt:   pickedUpAt   ?? this.pickedUpAt,
  );
}
