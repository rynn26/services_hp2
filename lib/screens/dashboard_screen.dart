import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/service_provider.dart';
import '../models/service_model.dart';
import '../services/reports_service.dart';
import '../services/wib_time_helper.dart';
import 'add_service_screen.dart';
import 'service_detail_screen.dart';
import 'tracking_screen.dart';
import 'history_screen.dart';
import 'parts_screen.dart';
import 'reports_screen.dart';
import 'technician_mgmt_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  double _todayRevenue = 0;
  bool _revenueLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRevenue();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRevenue() async {
    setState(() => _revenueLoading = true);
    try {
      final now = WibTimeHelper.now();
      final rev = await ReportsService.getRevenueByRange(now, now);
      if (mounted) setState(() { _todayRevenue = rev; _revenueLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _revenueLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider  = context.watch<ServiceProvider>();
    final aktif     = provider.aktifServices;
    final filtered  = _searchQuery.isEmpty
        ? aktif
        : aktif.where((s) =>
            s.invoiceNumber.toLowerCase().contains(_searchQuery) ||
            s.customerName.toLowerCase().contains(_searchQuery) ||
            s.deviceBrand.toLowerCase().contains(_searchQuery) ||
            s.deviceType.toLowerCase().contains(_searchQuery)).toList();

    final currency = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
    final now      = WibTimeHelper.now();
    final dateStr  = DateFormat('EEEE, d MMMM yyyy', 'id').format(now);

    // Servis urgent: menunggu sparepart atau sudah lama menunggu pengecekan
    final urgent = aktif.where((s) =>
        s.status == ServiceStatus.menungguSparepart ||
        s.status == ServiceStatus.selesai).toList();

    // Sudah diambil hari ini
    final sudahDiambilHariIni = provider.services.where((s) {
      if (s.status != ServiceStatus.sudahDiambil) return false;
      try {
        final raw = s.pickedUpAt ?? s.createdAt;
        final d = WibTimeHelper.toLocal(DateTime.parse(raw));
        return d.year == now.year && d.month == now.month && d.day == now.day;
      } catch (_) { return false; }
    }).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 0,
        leading: const SizedBox.shrink(),
        title: null,
        toolbarHeight: 0,
      ),
      body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                await provider.loadAll();
                await _loadRevenue();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ─── HEADER GRADIENT ─────────────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.only(
                        top: MediaQuery.of(context).padding.top + 16,
                        left: 20, right: 20, bottom: 24,
                      ),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF1D4ED8), Color(0xFF1E40AF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                              child: const Icon(Icons.admin_panel_settings, color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 10),
                            const Text('Dashboard Admin', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.refresh, color: Colors.white70, size: 20),
                              onPressed: () { provider.loadAll(); _loadRevenue(); },
                            ),
                          ]),
                          const SizedBox(height: 12),
                          Text(dateStr, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 4),
                          const Text('Selamat Datang! 👋', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 20),

                          // Omzet Hari Ini
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                            ),
                            child: Row(children: [
                              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.payments_outlined, color: Colors.amber, size: 20)),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                const Text('Omzet Hari Ini', style: TextStyle(color: Colors.white70, fontSize: 11)),
                                const SizedBox(height: 2),
                                _revenueLoading
                                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                    : Text(currency.format(_todayRevenue), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                              ])),
                              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                const Text('Diambil hari ini', style: TextStyle(color: Colors.white60, fontSize: 10)),
                                Text('$sudahDiambilHariIni servis', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                              ]),
                            ]),
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          // Error Banner
                          if (provider.error != null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(12)),
                              child: Row(children: [
                                const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 16),
                                const SizedBox(width: 8),
                                Expanded(child: Text('Koneksi error: ${provider.error}', style: const TextStyle(color: Colors.red, fontSize: 12))),
                              ]),
                            ),

                          // ─── STAT CARDS ────────────────────────────────────
                          Row(children: [
                            Expanded(child: _statCard('Hari Ini', '${provider.totalTodayServices}', Icons.work_outline, const Color(0xFFDBEAFE))),
                            const SizedBox(width: 10),
                            Expanded(child: _statCard('Menunggu', '${provider.menungguCount}', Icons.hourglass_empty, const Color(0xFFFEF3C7), valueColor: provider.menungguCount > 0 ? const Color(0xFFD97706) : null)),
                          ]),
                          const SizedBox(height: 10),
                          Row(children: [
                            Expanded(child: _statCard('Diperbaiki', '${provider.sedangDiperbaikiCount}', Icons.build, const Color(0xFFE0F2FE))),
                            const SizedBox(width: 10),
                            Expanded(child: _statCard('Siap Diambil', '${provider.belumDiambilCount}', Icons.inventory_2_outlined, const Color(0xFFFEE2E2), valueColor: provider.belumDiambilCount > 0 ? const Color(0xFFDC2626) : null)),
                          ]),
                          const SizedBox(height: 10),
                          Row(children: [
                            Expanded(child: _statCard('Aktif', '${aktif.length}', Icons.pending_actions_outlined, const Color(0xFFF3E8FF))),
                            const SizedBox(width: 10),
                            Expanded(child: _statCard('Tunggu Part', '${provider.services.where((s) => s.status == ServiceStatus.menungguSparepart).length}', Icons.hardware_outlined, const Color(0xFFFEE2E2), valueColor: const Color(0xFFDC2626))),
                          ]),
                          const SizedBox(height: 24),

                          // ─── QUICK ACTIONS ─────────────────────────────────
                          const Text('Aksi Cepat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                          const SizedBox(height: 12),
                          Row(children: [
                            _quickAction('Servis Baru', Icons.add_circle_outline, const Color(0xFF1D4ED8), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddServiceScreen()))),
                            const SizedBox(width: 10),
                            _quickAction('Repair List', Icons.build_circle_outlined, const Color(0xFF0891B2), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TrackingScreen()))),
                            const SizedBox(width: 10),
                            _quickAction('Sparepart', Icons.inventory_2_outlined, const Color(0xFF7C3AED), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PartsScreen()))),
                            const SizedBox(width: 10),
                            _quickAction('Laporan', Icons.bar_chart_outlined, const Color(0xFF16A34A), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()))),
                          ]),
                          const SizedBox(height: 10),
                          Row(children: [
                            _quickAction('Riwayat', Icons.history_rounded, const Color(0xFF475569), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()))),
                            const SizedBox(width: 10),
                            _quickAction('Teknisi', Icons.engineering_outlined, const Color(0xFFD97706), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TechnicianMgmtScreen()))),
                            const SizedBox(width: 10),
                            const Expanded(child: SizedBox()),
                            const SizedBox(width: 10),
                            const Expanded(child: SizedBox()),
                          ]),
                          const SizedBox(height: 24),

                          // ─── PERLU PERHATIAN ───────────────────────────────
                          if (urgent.isNotEmpty) ...[
                            Row(children: [
                              const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 18),
                              const SizedBox(width: 6),
                              const Text('Perlu Perhatian', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(20)),
                                child: Text('${urgent.length}', style: const TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.bold, fontSize: 11)),
                              ),
                            ]),
                            const SizedBox(height: 10),
                            ...urgent.take(3).map((s) => _urgentCard(context, s)),
                            if (urgent.length > 3) Padding(
                              padding: const EdgeInsets.only(top: 4, bottom: 4),
                              child: TextButton(
                                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TrackingScreen())),
                                child: Text('Lihat ${urgent.length - 3} servis lainnya →', style: const TextStyle(color: Color(0xFF2563EB))),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // ─── SEARCH ────────────────────────────────────────
                          TextField(
                            controller: _searchCtrl,
                            onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
                            decoration: InputDecoration(
                              hintText: 'Cari invoice, customer, merek HP...',
                              prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8)),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () { _searchCtrl.clear(); setState(() => _searchQuery = ''); })
                                  : null,
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // List Header
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text(_searchQuery.isEmpty ? 'Servis Aktif Terbaru' : 'Hasil Pencarian',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Row(children: [
                              Text('${filtered.length} servis', style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                              if (_searchQuery.isEmpty) ...[
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TrackingScreen())),
                                  child: const Text('Lihat semua →', style: TextStyle(color: Color(0xFF2563EB), fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ]),
                          ]),
                          const SizedBox(height: 10),

                          if (filtered.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                              child: Center(child: Column(children: [
                                Icon(_searchQuery.isEmpty ? Icons.inbox_outlined : Icons.search_off, size: 48, color: const Color(0xFFCBD5E1)),
                                const SizedBox(height: 12),
                                Text(_searchQuery.isEmpty ? 'Belum ada servis aktif' : 'Tidak ada hasil untuk "$_searchQuery"',
                                    style: const TextStyle(color: Color(0xFF94A3B8))),
                              ])),
                            )
                          else
                            ...filtered.take(_searchQuery.isEmpty ? 8 : 50).map((s) => _serviceCard(context, s)),

                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color bgColor, {Color? valueColor}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)), child: Icon(icon, size: 16, color: const Color(0xFF1E293B))),
        const SizedBox(height: 10),
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: valueColor ?? const Color(0xFF1E293B))),
        Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 11)),
      ]),
    );
  }

  Widget _quickAction(String label, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.15)),
          ),
          child: Column(children: [
            Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 18)),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF475569)), textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }

  Widget _urgentCard(BuildContext context, ServiceModel s) {
    final isSparepart = s.status == ServiceStatus.menungguSparepart;
    final isSelesai   = s.status == ServiceStatus.selesai;
    final color       = isSparepart ? const Color(0xFFDC2626) : const Color(0xFF16A34A);
    final bgColor     = isSparepart ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7);
    final icon        = isSparepart ? Icons.hardware_outlined : Icons.check_circle_outline;
    final hint        = isSelesai ? 'Belum diambil customer' : 'Menunggu sparepart datang';

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceDetailScreen(service: s))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: bgColor)),
        child: Row(children: [
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color, size: 16)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s.deviceBrand} ${s.deviceType}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            Text('${s.customerName}  •  $hint', style: TextStyle(color: color, fontSize: 11)),
          ])),
          const Icon(Icons.chevron_right, color: Color(0xFF94A3B8), size: 16),
        ]),
      ),
    );
  }

  Widget _serviceCard(BuildContext context, ServiceModel s) {
    Color statusColor;
    Color textColor;
    switch (s.status) {
      case ServiceStatus.menungguPengecekan:
        statusColor = const Color(0xFFFEF3C7); textColor = const Color(0xFFD97706); break;
      case ServiceStatus.sedangDiperbaiki:
        statusColor = const Color(0xFFDBEAFE); textColor = const Color(0xFF2563EB); break;
      case ServiceStatus.menungguSparepart:
        statusColor = const Color(0xFFFEE2E2); textColor = const Color(0xFFDC2626); break;
      case ServiceStatus.selesai:
        statusColor = const Color(0xFFDCFCE7); textColor = const Color(0xFF16A34A); break;
      default:
        statusColor = const Color(0xFFF1F5F9); textColor = const Color(0xFF475569);
    }

    String? tgl;
    try { tgl = DateFormat('dd MMM', 'id').format(DateTime.parse(s.createdAt)); } catch (_) {}

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceDetailScreen(service: s))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF1F5F9))),
        child: Row(children: [
          Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.smartphone, color: Color(0xFF475569), size: 18)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s.deviceBrand} ${s.deviceType}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            Text('${s.invoiceNumber} • ${s.customerName}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
            if (tgl != null) Text(tgl, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(20)),
            child: Text(s.status.label, style: TextStyle(color: textColor, fontSize: 9, fontWeight: FontWeight.bold)),
          ),
        ]),
      ),
    );
  }
}
