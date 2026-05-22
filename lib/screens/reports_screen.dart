import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../services/reports_service.dart';
import '../services/wib_time_helper.dart';
import '../models/service_model.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _isLoading = true;
  bool _isProfitLoading = false;

  // Data ringkasan bulanan
  double _monthlyRevenue = 0;
  int _monthlyCount = 0;
  String _topTech = '-';
  List<Map<String, dynamic>> _last6Months = [];
  List<Map<String, dynamic>> _unpicked = [];
  Map<String, int> _statusCounts = {};

  // Filter tanggal & data profit
  DateTime _fromDate = DateTime(WibTimeHelper.now().year, WibTimeHelper.now().month, 1);
  DateTime _toDate = WibTimeHelper.now();
  double _rangeRevenue = 0;
  List<Map<String, dynamic>> _profitableServices = [];

  final _currency = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
  final _dateLabel = DateFormat('dd MMM yyyy', 'id');

  @override
  void initState() {
    super.initState();
    _load();
    _loadProfitRange();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ReportsService.getMonthlyRevenue(),
        ReportsService.getMonthlyServiceCount(),
        ReportsService.getTopTechnician(),
        ReportsService.getLast6MonthsRevenue(),
        ReportsService.getUnpickedDevices(),
        ReportsService.getMonthlyStatusCounts(),
      ]);
      if (mounted) {
        setState(() {
          _monthlyRevenue = results[0] as double;
          _monthlyCount   = results[1] as int;
          _topTech        = results[2] as String;
          _last6Months    = results[3] as List<Map<String, dynamic>>;
          _unpicked       = results[4] as List<Map<String, dynamic>>;
          _statusCounts   = results[5] as Map<String, int>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadProfitRange() async {
    setState(() => _isProfitLoading = true);
    try {
      final results = await Future.wait([
        ReportsService.getRevenueByRange(_fromDate, _toDate),
        ReportsService.getProfitableServices(_fromDate, _toDate),
      ]);
      if (mounted) {
        setState(() {
          _rangeRevenue        = results[0] as double;
          _profitableServices  = results[1] as List<Map<String, dynamic>>;
          _isProfitLoading     = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isProfitLoading = false);
    }
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: WibTimeHelper.now(),
      initialDateRange: DateTimeRange(start: _fromDate, end: _toDate),
      locale: const Locale('id'),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF2563EB),
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      _fromDate = picked.start;
      _toDate   = picked.end;
      _loadProfitRange();
    }
  }

  Future<void> _exportPdf() async {
    final pdf = pw.Document();
    final now = DateFormat('dd MMMM yyyy', 'id').format(WibTimeHelper.now());

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => [
          pw.Header(level: 0, child: pw.Text('Laporan ${TokoConfig.nama}', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold))),
          pw.Text('Dicetak: $now'),
          pw.SizedBox(height: 20),
          pw.Text('RINGKASAN BULAN INI', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: ['Metrik', 'Nilai'],
            data: [
              ['Total Omzet Bulan Ini', _currency.format(_monthlyRevenue)],
              ['Total Servis', '$_monthlyCount servis'],
              ['Teknisi Terbaik', _topTech],
              ['Belum Diambil', '${_unpicked.length} device'],
            ],
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'SERVIS PROFIT: ${_dateLabel.format(_fromDate)} s/d ${_dateLabel.format(_toDate)}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14),
          ),
          pw.SizedBox(height: 4),
          pw.Text('Total: ${_currency.format(_rangeRevenue)}'),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: ['Tgl Diambil', 'Invoice', 'Customer', 'Perangkat', 'Keluhan', 'Teknisi', 'Bayar'],
            data: _profitableServices.map((s) {
              final tgl = s['picked_up_at'] != null
                  ? DateFormat('dd/MM/yy', 'id').format(DateTime.parse(s['picked_up_at']).toLocal())
                  : '-';
              final cost = (s['final_cost'] ?? s['estimated_cost'] ?? 0) as num;
              return [
                tgl,
                s['invoice_number'] ?? '-',
                s['customer_name'] ?? '-',
                '${s['device_brand']} ${s['device_type']}',
                s['complaint'] ?? '-',
                s['technician_name'] ?? '-',
                _currency.format(cost),
              ];
            }).toList(),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (_) => pdf.save());
  }

  double get _maxRevenue {
    if (_last6Months.isEmpty) return 1;
    final max = _last6Months.map((m) => (m['revenue'] as double)).reduce((a, b) => a > b ? a : b);
    return max > 0 ? max : 1;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const Padding(padding: EdgeInsets.all(8), child: CircleAvatar(backgroundColor: Color(0xFFE0F2FE), child: Icon(Icons.bar_chart, color: Color(0xFF2563EB), size: 18))),
        title: const Text('Laporan', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Color(0xFF1E293B)), onPressed: () { _load(); _loadProfitRange(); }),
          IconButton(icon: const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFFDC2626)), tooltip: 'Export PDF', onPressed: _exportPdf),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async { await _load(); await _loadProfitRange(); },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ─── Omzet Header ─────────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF1E293B), Color(0xFF0F172A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.payments_outlined, color: Colors.amber)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                              child: Text(DateFormat('MMMM yyyy', 'id').format(WibTimeHelper.now()), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            ),
                          ]),
                          const SizedBox(height: 16),
                          const Text('Total Omzet Bulan Ini', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
                          const SizedBox(height: 8),
                          Text(_currency.format(_monthlyRevenue), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ─── Stats Cards ──────────────────────────────────────────
                    Row(children: [
                      Expanded(child: _statCard('Total Servis', '$_monthlyCount', Icons.work_outline, const Color(0xFFDBEAFE))),
                      const SizedBox(width: 12),
                      Expanded(child: _statCard('Belum Diambil', '${_unpicked.length}', Icons.inventory_2_outlined, const Color(0xFFFEE2E2), valueColor: _unpicked.isNotEmpty ? Colors.red : null)),
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: _statCard('Teknisi Terbaik', _topTech, Icons.emoji_events_outlined, const Color(0xFFFEF3C7))),
                      const SizedBox(width: 12),
                      Expanded(child: _statCard('Selesai', '${_statusCounts[ServiceStatus.selesai.key] ?? 0}', Icons.check_circle_outline, const Color(0xFFDCFCE7), valueColor: const Color(0xFF16A34A))),
                    ]),
                    const SizedBox(height: 24),

                    // ─── SEKSI PROFIT FILTER TANGGAL ─────────────────────────
                    const Text('Laporan Profit per Tanggal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),

                    // Date Range Picker Button
                    GestureDetector(
                      onTap: _pickDateRange,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF2563EB), width: 1.5),
                        ),
                        child: Row(children: [
                          const Icon(Icons.date_range, color: Color(0xFF2563EB), size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${_dateLabel.format(_fromDate)}  →  ${_dateLabel.format(_toDate)}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B), fontSize: 13),
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down, color: Color(0xFF2563EB)),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Total Profit Range Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF16A34A), Color(0xFF15803D)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(children: [
                        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.trending_up, color: Colors.white, size: 22)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('Total Profit Periode Ini', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            const SizedBox(height: 4),
                            _isProfitLoading
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : Text(_currency.format(_rangeRevenue), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                          ]),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                          child: Text('${_profitableServices.length} servis', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 16),

                    // Daftar Servis Profit
                    _isProfitLoading
                        ? const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
                        : _profitableServices.isEmpty
                            ? Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                                child: const Center(child: Column(children: [
                                  Icon(Icons.search_off, size: 40, color: Color(0xFF94A3B8)),
                                  SizedBox(height: 8),
                                  Text('Tidak ada servis selesai di periode ini', style: TextStyle(color: Color(0xFF94A3B8))),
                                ])),
                              )
                            : Column(
                                children: _profitableServices.map((s) => _profitCard(s)).toList(),
                              ),

                    const SizedBox(height: 24),

                    // ─── Grafik Omzet ─────────────────────────────────────────
                    const Text('Pendapatan 6 Bulan Terakhir', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                      child: _last6Months.isEmpty
                          ? const Center(child: Text('Belum ada data', style: TextStyle(color: Color(0xFF94A3B8))))
                          : Column(children: [
                              SizedBox(
                                height: 180,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  children: _last6Months.map((m) {
                                    final rev = (m['revenue'] as double);
                                    final ratio = rev / _maxRevenue;
                                    final isMax = rev == _maxRevenue && rev > 0;
                                    return _barItem(m['label'] as String, ratio, isMax, rev);
                                  }).toList(),
                                ),
                              ),
                            ]),
                    ),
                    const SizedBox(height: 24),

                    // ─── Status Breakdown ─────────────────────────────────────
                    const Text('Status Servis Bulan Ini', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                      child: Column(
                        children: ServiceStatus.values.map((s) {
                          final count = _statusCounts[s.key] ?? 0;
                          final total = _statusCounts.values.fold(0, (a, b) => a + b);
                          final pct = total > 0 ? count / total : 0.0;
                          Color color;
                          switch (s) {
                            case ServiceStatus.menungguPengecekan: color = const Color(0xFFD97706); break;
                            case ServiceStatus.sedangDiperbaiki:   color = const Color(0xFF2563EB); break;
                            case ServiceStatus.menungguSparepart:  color = const Color(0xFFDC2626); break;
                            case ServiceStatus.selesai:            color = const Color(0xFF16A34A); break;
                            case ServiceStatus.sudahDiambil:       color = const Color(0xFF475569); break;
                            case ServiceStatus.dibatalkan:         color = const Color(0xFF991B1B); break;
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Column(children: [
                              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                Row(children: [Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)), const SizedBox(width: 8), Text(s.label, style: const TextStyle(fontSize: 13))]),
                                Text('$count (${(pct * 100).toStringAsFixed(0)}%)', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
                              ]),
                              const SizedBox(height: 6),
                              ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: pct, minHeight: 6, backgroundColor: const Color(0xFFF1F5F9), color: color)),
                            ]),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ─── Device Belum Diambil ─────────────────────────────────
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Device Belum Diambil', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      if (_unpicked.isNotEmpty) Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(20)),
                        child: Text('${_unpicked.length} device', style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold, fontSize: 11)),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    _unpicked.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                            child: const Center(child: Column(children: [Icon(Icons.check_circle_outline, size: 48, color: Color(0xFF16A34A)), SizedBox(height: 8), Text('Semua device sudah diambil 🎉', style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.bold))])),
                          )
                        : Column(
                            children: _unpicked.map((u) {
                              final cost = (u['final_cost'] ?? u['estimated_cost'] ?? 0) as num;
                              final completed = u['completed_at'] != null
                                  ? DateFormat('dd MMM', 'id').format(DateTime.parse(u['completed_at'] as String))
                                  : '-';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFFEE2E2))),
                                child: Row(children: [
                                  Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.phone_android, color: Color(0xFFDC2626), size: 20)),
                                  const SizedBox(width: 12),
                                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('${u['device_brand']} ${u['device_type']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                    Text('${u['customer_name']} • Selesai $completed', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                                  ])),
                                  Text(_currency.format(cost), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFDC2626))),
                                ]),
                              );
                            }).toList(),
                          ),
                    const SizedBox(height: 24),

                    // ─── Export Actions ───────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(20)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Export Laporan', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          const Text('Cetak laporan termasuk daftar servis profit.', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _exportPdf,
                              icon: const Icon(Icons.picture_as_pdf_outlined),
                              label: const Text('Export PDF'),
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _profitCard(Map<String, dynamic> s) {
    final cost = (s['final_cost'] ?? s['estimated_cost'] ?? 0) as num;
    final tgl = s['picked_up_at'] != null
        ? DateFormat('dd MMM yyyy, HH:mm', 'id').format(DateTime.parse(s['picked_up_at']).toLocal())
        : '-';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCFCE7)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s['device_brand']} ${s['device_type']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Text('${s['customer_name']}  •  ${s['technician_name'] ?? '-'}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 11)),
            Text(tgl, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
            if ((s['complaint'] ?? '').toString().isNotEmpty)
              Text(s['complaint'], style: const TextStyle(color: Color(0xFF475569), fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        const SizedBox(width: 8),
        Text(_currency.format(cost), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF16A34A), fontSize: 13)),
      ]),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color bgColor, {Color? valueColor}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 18, color: const Color(0xFF1E293B))),
        const SizedBox(height: 12),
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: valueColor ?? const Color(0xFF1E293B)), maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 11)),
      ]),
    );
  }

  Widget _barItem(String label, double ratio, bool isMax, double revenue) {
    final compact = NumberFormat.compactCurrency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (revenue > 0) Text(compact.format(revenue), style: const TextStyle(fontSize: 8, color: Color(0xFF64748B))),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          width: 40,
          height: (150 * ratio).clamp(4, 150),
          decoration: BoxDecoration(
            color: isMax ? const Color(0xFF0F172A) : const Color(0xFF2563EB),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.bold)),
      ],
    );
  }
}
