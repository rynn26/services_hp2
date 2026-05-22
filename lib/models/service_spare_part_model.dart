/// Model untuk sparepart yang digunakan dalam satu pekerjaan servis.
///
/// [type] dapat berisi:
///   - 'dalam' → sparepart dari stok internal (SparePartModel), stok akan dikurangi
///   - 'luar'  → sparepart luar / beli di tempat, input manual (nama & harga bebas)
class ServiceSparePartModel {
  final String id;
  final String serviceId;
  final String type; // 'dalam' | 'luar'

  // Untuk tipe 'dalam' → referensi ke spare_parts.id
  final String? sparePartId;

  // Nama part (dari SparePartModel.name untuk 'dalam', atau input bebas untuk 'luar')
  final String partName;

  final int qty;
  final double unitPrice; // harga jual (dalam) atau harga manual (luar)
  final String createdAt;

  const ServiceSparePartModel({
    required this.id,
    required this.serviceId,
    required this.type,
    this.sparePartId,
    required this.partName,
    required this.qty,
    required this.unitPrice,
    required this.createdAt,
  });

  double get totalPrice => unitPrice * qty;

  Map<String, dynamic> toMap() => {
    'id': id,
    'service_id': serviceId,
    'type': type,
    'spare_part_id': sparePartId,
    'part_name': partName,
    'qty': qty,
    'unit_price': unitPrice,
    'created_at': createdAt,
  };

  factory ServiceSparePartModel.fromMap(Map<String, dynamic> map) =>
      ServiceSparePartModel(
        id:          map['id']?.toString() ?? '',
        serviceId:   map['service_id']?.toString() ?? '',
        type:        map['type'] ?? 'luar',
        sparePartId: map['spare_part_id']?.toString(),
        partName:    map['part_name'] ?? '',
        qty:         (map['qty'] as num?)?.toInt() ?? 1,
        unitPrice:   (map['unit_price'] as num?)?.toDouble() ?? 0,
        createdAt:   map['created_at']?.toString() ?? DateTime.now().toIso8601String(),
      );
}
