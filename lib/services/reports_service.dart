import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../models/service_model.dart';
import 'wib_time_helper.dart';

// Konfigurasi toko — ubah sesuai data toko Anda
class TokoConfig {
  static const nama    = 'Barokah Cell';
  static const tagline = 'Solusi Servis HP Terpercaya';
  static const alamat  = 'Jl. SKB No.4 Karadenan (Depan Sekolah Rakyat)';
  static const telp    = '081213146160';
  static const wa      = '081213146160';
}

class ReportsService {
  static final _client = Supabase.instance.client;

  /// Omzet bulan tertentu — hanya dari servis yang sudah diambil
  static Future<double> getMonthlyRevenue({DateTime? month}) async {
    final target = month ?? WibTimeHelper.now();
    final offset = WibTimeHelper.current.offsetString;
    final start = '${target.year}-${target.month.toString().padLeft(2,'0')}-01T00:00:00$offset';
    final endDt = DateTime(target.year, target.month + 1, 1).subtract(const Duration(seconds: 1));
    final end   = '${endDt.year}-${endDt.month.toString().padLeft(2,'0')}-${endDt.day.toString().padLeft(2,'0')}T23:59:59$offset';

    final data = await _client
        .from('services')
        .select('final_cost, estimated_cost')
        .eq('status', ServiceStatus.sudahDiambil.key)
        .gte('picked_up_at', start)
        .lte('picked_up_at', end);

    double total = 0;
    for (final row in (data as List)) {
      total += ((row['final_cost'] ?? row['estimated_cost'] ?? 0) as num).toDouble();
    }
    return total;
  }

  /// Omzet dalam range tanggal tertentu
  static Future<double> getRevenueByRange(DateTime from, DateTime to) async {
    final offset = WibTimeHelper.current.offsetString;
    final start = '${from.year}-${from.month.toString().padLeft(2,'0')}-${from.day.toString().padLeft(2,'0')}T00:00:00$offset';
    final end   = '${to.year}-${to.month.toString().padLeft(2,'0')}-${to.day.toString().padLeft(2,'0')}T23:59:59$offset';

    final data = await _client
        .from('services')
        .select('final_cost, estimated_cost')
        .eq('status', ServiceStatus.sudahDiambil.key)
        .gte('picked_up_at', start)
        .lte('picked_up_at', end);

    double total = 0;
    for (final row in (data as List)) {
      total += ((row['final_cost'] ?? row['estimated_cost'] ?? 0) as num).toDouble();
    }
    return total;
  }

  /// Daftar servis yang sudah profit (sudah diambil) dalam range tanggal
  static Future<List<Map<String, dynamic>>> getProfitableServices(
      DateTime from, DateTime to) async {
    final offset = WibTimeHelper.current.offsetString;
    final start = '${from.year}-${from.month.toString().padLeft(2,'0')}-${from.day.toString().padLeft(2,'0')}T00:00:00$offset';
    final end   = '${to.year}-${to.month.toString().padLeft(2,'0')}-${to.day.toString().padLeft(2,'0')}T23:59:59$offset';

    final data = await _client
        .from('services')
        .select(
          'invoice_number, customer_name, device_brand, device_type, '
          'final_cost, estimated_cost, technician_name, picked_up_at, '
          'complaint',
        )
        .eq('status', ServiceStatus.sudahDiambil.key)
        .gte('picked_up_at', start)
        .lte('picked_up_at', end)
        .order('picked_up_at', ascending: false);

    return List<Map<String, dynamic>>.from(data as List);
  }

  /// Omzet 6 bulan terakhir untuk grafik batang
  static Future<List<Map<String, dynamic>>> getLast6MonthsRevenue() async {
    final now    = WibTimeHelper.now();
    final result = <Map<String, dynamic>>[];

    for (int i = 5; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i, 1);
      final revenue = await getMonthlyRevenue(month: m);
      result.add({
        'label':   DateFormat('MMM', 'id').format(m),
        'revenue': revenue,
        'month':   m,
      });
    }
    return result;
  }

  /// Jumlah servis per status bulan ini
  static Future<Map<String, int>> getMonthlyStatusCounts() async {
    final now   = WibTimeHelper.now();
    final offset = WibTimeHelper.current.offsetString;
    final start = '${now.year}-${now.month.toString().padLeft(2,'0')}-01T00:00:00$offset';

    final data = await _client
        .from('services')
        .select('status')
        .gte('created_at', start);

    final counts = <String, int>{};
    for (final row in (data as List)) {
      final s = row['status'] as String;
      counts[s] = (counts[s] ?? 0) + 1;
    }
    return counts;
  }

  /// Total servis bulan ini (semua status)
  static Future<int> getMonthlyServiceCount() async {
    final now   = WibTimeHelper.now();
    final offset = WibTimeHelper.current.offsetString;
    final start = '${now.year}-${now.month.toString().padLeft(2,'0')}-01T00:00:00$offset';
    final data  = await _client
        .from('services')
        .select('id')
        .gte('created_at', start);
    return (data as List).length;
  }

  /// Teknisi paling banyak handle servis bulan ini
  static Future<String> getTopTechnician() async {
    final now   = WibTimeHelper.now();
    final offset = WibTimeHelper.current.offsetString;
    final start = '${now.year}-${now.month.toString().padLeft(2,'0')}-01T00:00:00$offset';

    final data = await _client
        .from('services')
        .select('technician_name')
        .gte('created_at', start)
        .not('technician_name', 'is', null);

    final counts = <String, int>{};
    for (final row in (data as List)) {
      final name = row['technician_name'] as String;
      counts[name] = (counts[name] ?? 0) + 1;
    }

    if (counts.isEmpty) return '-';
    return counts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  /// Device selesai tapi belum diambil lebih dari N jam
  static Future<List<Map<String, dynamic>>> getUnpickedDevices({int hoursThreshold = 24}) async {
    final threshold = WibTimeHelper.now()
        .subtract(Duration(hours: hoursThreshold))
        .toIso8601String();

    final data = await _client
        .from('services')
        .select('invoice_number, customer_name, customer_phone, device_brand, device_type, final_cost, estimated_cost, completed_at')
        .eq('status', ServiceStatus.selesai.key)
        .lte('completed_at', threshold)
        .order('completed_at');

    return List<Map<String, dynamic>>.from(data as List);
  }

  /// Total revenue all-time
  static Future<double> getAllTimeRevenue() async {
    final data = await _client
        .from('services')
        .select('final_cost, estimated_cost')
        .eq('status', ServiceStatus.sudahDiambil.key);

    double total = 0;
    for (final row in (data as List)) {
      total += ((row['final_cost'] ?? row['estimated_cost'] ?? 0) as num).toDouble();
    }
    return total;
  }
}
