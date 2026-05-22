import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/service_model.dart';
import '../models/technician_model.dart';
import '../models/customer_model.dart';
import '../models/service_spare_part_model.dart';
import '../services/database_service.dart';
import '../services/wib_time_helper.dart';

class ServiceProvider extends ChangeNotifier {
  final _db = DatabaseService.instance;
  final _uuid = const Uuid();

  List<ServiceModel> _services = [];
  List<TechnicianModel> _technicians = [];
  bool _isLoading = false;
  String? _error;

  List<ServiceModel> get services => _services;
  List<TechnicianModel> get technicians => _technicians;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Servis aktif: kecualikan yang sudah diambil dan yang dibatalkan
  List<ServiceModel> get aktifServices =>
      _services.where((s) =>
        s.status != ServiceStatus.sudahDiambil &&
        s.status != ServiceStatus.dibatalkan
      ).toList();

  // Statistik Dashboard
  int get totalTodayServices {
    final today = WibTimeHelper.now();
    return _services.where((s) {
      try {
        // Konversi ke timezone lokal sebelum membandingkan tanggal
        final created = WibTimeHelper.toLocal(DateTime.parse(s.createdAt));
        return created.year == today.year && created.month == today.month && created.day == today.day;
      } catch (_) { return false; }
    }).length;
  }

  int get selesaiCount       => _services.where((s) => s.status == ServiceStatus.selesai).length;
  int get belumDiambilCount  => _services.where((s) => s.status == ServiceStatus.selesai).length; // selesai tapi belum diambil (siap diambil)
  int get menungguCount      => _services.where((s) => s.status == ServiceStatus.menungguPengecekan || s.status == ServiceStatus.menungguSparepart).length;
  int get sedangDiperbaikiCount => _services.where((s) => s.status == ServiceStatus.sedangDiperbaiki).length;

  Future<void> loadAll() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      // Load SEMUA service (termasuk sudah_diambil) agar Tracking & Riwayat bisa tampilkan
      _services    = await _db.getAllServices();
      _technicians = await _db.getAllTechnicians();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<String> addService({
    required String customerName,
    required String customerPhone,
    required String deviceBrand,
    required String deviceType,
    required String complaint,
    required String physicalCondition,
    required double estimatedCost,
    double downPayment = 0.0,
    String? technicianId,
    String? technicianName,
    String? photoBefore,
    String? notes,
    String? estimatedCompletionAt,
    int warrantyDays = 30,
  }) async {
    final invoice    = await _db.generateInvoiceNumber();
    final now        = WibTimeHelper.nowIso8601();
    final customerId = _uuid.v4();
    final serviceId  = _uuid.v4();

    await _db.saveCustomer(CustomerModel(
      id: customerId, name: customerName, phone: customerPhone, createdAt: now,
    ));

    final service = ServiceModel(
      id: serviceId,
      invoiceNumber: invoice,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      technicianId: technicianId,
      technicianName: technicianName,
      deviceBrand: deviceBrand,
      deviceType: deviceType,
      complaint: complaint,
      physicalCondition: physicalCondition,
      photoBefore: photoBefore,
      estimatedCost: estimatedCost,
      downPayment: downPayment,
      status: ServiceStatus.menungguPengecekan,
      warrantyDays: warrantyDays,
      notes: notes,
      estimatedCompletionAt: estimatedCompletionAt,
      createdAt: now,
    );

    await _db.createService(service);
    await loadAll();
    return invoice;
  }

  Future<void> updateStatus(String id, ServiceStatus status, {String actor = 'admin'}) async {
    await _db.updateServiceStatus(id, status, actor: actor);
    await loadAll();
  }

  Future<void> updateServiceData(ServiceModel service) async {
    await _db.updateService(service);
    await loadAll();
  }

  Future<ServiceModel?> getByInvoice(String invoice) =>
      _db.getServiceByInvoice(invoice);

  // ─── USED SPARE PARTS ──────────────────────────────────────────

  Future<List<ServiceSparePartModel>> getUsedParts(String serviceId) async {
    return await _db.getServiceSpareParts(serviceId);
  }

  Future<void> addUsedPart(ServiceSparePartModel part) async {
    await _db.addServiceSparePart(part);
    notifyListeners();
  }

  Future<void> removeUsedPart(ServiceSparePartModel part) async {
    await _db.deleteServiceSparePart(part);
    notifyListeners();
  }
}
