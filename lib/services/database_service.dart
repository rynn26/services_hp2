import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'wib_time_helper.dart';
import '../models/service_model.dart';
import '../models/customer_model.dart';
import '../models/technician_model.dart';
import '../models/service_log_model.dart';
import '../models/spare_part_model.dart';
import '../models/service_spare_part_model.dart';

/// Singleton DatabaseService yang menggunakan Supabase sebagai backend.
class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  DatabaseService._init();

  final _uuid = const Uuid();

  // Shortcut ke Supabase client
  SupabaseClient get _client => Supabase.instance.client;

  // ─── Invoice Number Generator ────────────────────────────────────────────────

  Future<String> generateInvoiceNumber() async {
    final today = DateFormat('yyyyMMdd').format(WibTimeHelper.now());
    final prefix = 'SRV-$today-';

    final result = await _client
        .from('services')
        .select('invoice_number')
        .like('invoice_number', '$prefix%');

    final count = (result as List).length + 1;
    return '$prefix${count.toString().padLeft(3, '0')}';
  }

  // ─── SERVICES ────────────────────────────────────────────────────────────────

  Future<String> createService(ServiceModel service) async {
    await _client.from('services').insert(service.toSupabaseMap());
    await addLog(service.id, 'admin', 'Servis baru dibuat - ${service.deviceBrand} ${service.deviceType}');
    return service.id;
  }

  Future<List<ServiceModel>> getAllServices() async {
    final data = await _client
        .from('services')
        .select()
        .order('created_at', ascending: false);
    return (data as List).map((m) => ServiceModel.fromMap(m)).toList();
  }

  Future<List<ServiceModel>> getActiveServices() async {
    final data = await _client
        .from('services')
        .select()
        .neq('status', ServiceStatus.sudahDiambil.key)
        .neq('status', ServiceStatus.dibatalkan.key)
        .order('created_at', ascending: false);
    return (data as List).map((m) => ServiceModel.fromMap(m)).toList();
  }

  Future<ServiceModel?> getServiceByInvoice(String invoice) async {
    final data = await _client
        .from('services')
        .select()
        .eq('invoice_number', invoice)
        .maybeSingle();
    if (data == null) return null;
    return ServiceModel.fromMap(data);
  }

  Future<void> updateServiceStatus(String id, ServiceStatus status, {String actor = 'admin'}) async {
    final now = WibTimeHelper.nowIso8601();
    final updates = <String, dynamic>{
      'status': status.key,
      'updated_at': now,
    };
    if (status == ServiceStatus.selesai) updates['completed_at'] = now;
    if (status == ServiceStatus.sudahDiambil) updates['picked_up_at'] = now;

    await _client.from('services').update(updates).eq('id', id);
    await addLog(id, actor, 'Status diubah menjadi: ${status.label}');
  }

  Future<void> updateService(ServiceModel service) async {
    await _client.from('services').update(service.toSupabaseMap()).eq('id', service.id);
  }

  Future<List<ServiceModel>> getTodayServices() async {
    final today = DateFormat('yyyy-MM-dd').format(WibTimeHelper.now());
    final offset = WibTimeHelper.current.offsetString;
    final data = await _client
        .from('services')
        .select()
        .gte('created_at', '${today}T00:00:00$offset')
        .lte('created_at', '${today}T23:59:59$offset')
        .order('created_at', ascending: false);
    return (data as List).map((m) => ServiceModel.fromMap(m)).toList();
  }

  Future<Map<String, int>> getStatusCounts() async {
    final data = await _client
        .from('services')
        .select('status')
        .neq('status', ServiceStatus.sudahDiambil.key)
        .neq('status', ServiceStatus.dibatalkan.key);
    final counts = <String, int>{};
    for (final row in (data as List)) {
      final s = row['status'] as String;
      counts[s] = (counts[s] ?? 0) + 1;
    }
    return counts;
  }

  // ─── SERVICE LOGS ─────────────────────────────────────────────────────────────

  Future<void> addLog(String serviceId, String actor, String action, {String? photoPath}) async {
    await _client.from('service_logs').insert({
      'id': _uuid.v4(),
      'service_id': serviceId,
      'actor': actor,
      'action': action,
      'photo_path': photoPath,
      'created_at': WibTimeHelper.nowIso8601(),
    });
  }

  Future<List<ServiceLogModel>> getLogsForService(String serviceId) async {
    final data = await _client
        .from('service_logs')
        .select()
        .eq('service_id', serviceId)
        .order('created_at', ascending: false);
    return (data as List).map((m) => ServiceLogModel.fromMap(m)).toList();
  }

  // ─── TECHNICIANS ─────────────────────────────────────────────────────────────

  Future<List<TechnicianModel>> getAllTechnicians() async {
    final data = await _client
        .from('technicians')
        .select()
        .eq('is_active', true)
        .order('name');
    return (data as List).map((m) => TechnicianModel.fromMap(m)).toList();
  }

  Future<void> addTechnician(TechnicianModel tech) async {
    await _client.from('technicians').insert(tech.toMap());
  }

  Future<void> deactivateTechnician(String id) async {
    await _client.from('technicians').update({'is_active': false}).eq('id', id);
  }

  // ─── SPARE PARTS ─────────────────────────────────────────────────────────────

  Future<List<SparePartModel>> getAllParts() async {
    final data = await _client.from('spare_parts').select().order('name');
    return (data as List).map((m) => SparePartModel.fromMap(m)).toList();
  }

  Future<List<SparePartModel>> getLowStockParts() async {
    // Fetch semua, filter di client karena PostgREST tidak support kolom-vs-kolom
    final data = await _client.from('spare_parts').select().order('stock');
    return (data as List)
        .map((m) => SparePartModel.fromMap(m))
        .where((p) => p.stock <= p.minStock)
        .toList();
  }

  Future<void> addPart(SparePartModel part) async {
    await _client.from('spare_parts').insert(part.toMap());
  }

  Future<void> updatePartStock(String id, int newStock) async {
    await _client.from('spare_parts').update({'stock': newStock}).eq('id', id);
  }

  Future<void> updateStock(String id, int delta) async {
    final data = await _client.from('spare_parts').select('stock').eq('id', id).single();
    final current = data['stock'] as int;
    final updated = (current + delta).clamp(0, 99999);
    await _client.from('spare_parts').update({'stock': updated}).eq('id', id);
  }

  Future<void> updatePart(SparePartModel part) async {
    await _client.from('spare_parts').update({
      'name': part.name,
      'category': part.category,
      'stock': part.stock,
      'buy_price': part.buyPrice,
      'sell_price': part.sellPrice,
      'min_stock': part.minStock,
    }).eq('id', part.id);
  }

  Future<void> deletePart(String id) async {
    await _client.from('spare_parts').delete().eq('id', id);
  }

  // ─── SERVICE SPARE PARTS ───────────────────────────────────────────

  /// Simpan satu item sparepart ke tabel service_spare_parts.
  /// Untuk tipe 'dalam', stok di spare_parts akan dikurangi otomatis.
  Future<void> addServiceSparePart(ServiceSparePartModel item) async {
    await _client.from('service_spare_parts').insert(item.toMap());
    if (item.type == 'dalam' && item.sparePartId != null) {
      await updateStock(item.sparePartId!, -item.qty);
    }
  }

  /// Ambil semua sparepart yang dipakai pada satu servis.
  Future<List<ServiceSparePartModel>> getServiceSpareParts(String serviceId) async {
    final data = await _client
        .from('service_spare_parts')
        .select()
        .eq('service_id', serviceId)
        .order('created_at');
    return (data as List).map((m) => ServiceSparePartModel.fromMap(m)).toList();
  }

  /// Hapus satu item sparepart dari catatan servis.
  /// Untuk tipe 'dalam', stok dikembalikan (rollback).
  Future<void> deleteServiceSparePart(ServiceSparePartModel item) async {
    await _client.from('service_spare_parts').delete().eq('id', item.id);
    if (item.type == 'dalam' && item.sparePartId != null) {
      await updateStock(item.sparePartId!, item.qty); // kembalikan stok
    }
  }

  // ─── CUSTOMERS ─────────────────────────────────────────────────────────────────

  Future<void> saveCustomer(CustomerModel customer) async {
    await _client.from('customers').upsert(customer.toMap());
  }

  Future<List<CustomerModel>> getAllCustomers() async {
    final data = await _client.from('customers').select().order('name');
    return (data as List).map((m) => CustomerModel.fromMap(m)).toList();
  }
}
