import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/customer_model.dart';
import '../models/service_model.dart';
import '../services/database_service.dart';
import 'service_detail_screen.dart';

/// Halaman Data Pelanggan – menampilkan semua pelanggan yang pernah service
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  static const _blue    = Color(0xFF1D4ED8);
  static const _blueLt  = Color(0xFFDBEAFE);

  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  bool _isLoading = true;
  List<CustomerModel> _customers = [];
  List<ServiceModel> _allServices = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final db = DatabaseService.instance;
      final customers = await db.getAllCustomers();
      final services  = await db.getAllServices();
      if (mounted) {
        setState(() {
          _customers   = customers;
          _allServices = services;
          _isLoading   = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<ServiceModel> _servicesForCustomer(CustomerModel c) {
    return _allServices.where((s) =>
        s.customerPhone == c.phone || s.customerId == c.id).toList();
  }

  List<CustomerModel> get _filteredCustomers {
    if (_searchQuery.isEmpty) return _customers;
    return _customers.where((c) =>
        c.name.toLowerCase().contains(_searchQuery) ||
        c.phone.toLowerCase().contains(_searchQuery)).toList();
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredCustomers;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // ─── HEADER ─────────────────────────────────────────
                  SliverToBoxAdapter(child: _buildHeader(filtered.length)),
                  // ─── SEARCH ─────────────────────────────────────────
                  SliverToBoxAdapter(child: _buildSearch()),
                  // ─── LIST ───────────────────────────────────────────
                  if (filtered.isEmpty)
                    SliverFillRemaining(child: _emptyState())
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => _customerCard(filtered[i]),
                          childCount: filtered.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  // ─── Header ───────────────────────────────────────────────────────────────

  Widget _buildHeader(int count) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        left: 20, right: 20, bottom: 20,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1D4ED8), Color(0xFF1E40AF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.people_alt_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          const Text('Data Pelanggan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70, size: 20),
            onPressed: _loadData,
          ),
        ]),
        const SizedBox(height: 14),
        // Summary cards
        Row(children: [
          _summaryChip(Icons.person, '$count', 'Total Pelanggan'),
          const SizedBox(width: 12),
          _summaryChip(Icons.build_circle_outlined, '${_allServices.length}', 'Total Servis'),
        ]),
      ]),
    );
  }

  Widget _summaryChip(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ]),
        ]),
      ),
    );
  }

  // ─── Search ───────────────────────────────────────────────────────────────

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
        decoration: InputDecoration(
          hintText: 'Cari nama atau nomor HP...',
          prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () { _searchCtrl.clear(); setState(() => _searchQuery = ''); },
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
      ),
    );
  }

  // ─── Empty State ──────────────────────────────────────────────────────────

  Widget _emptyState() {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(
          _searchQuery.isEmpty ? Icons.people_outline : Icons.search_off,
          size: 56,
          color: const Color(0xFFCBD5E1),
        ),
        const SizedBox(height: 16),
        Text(
          _searchQuery.isEmpty
              ? 'Belum ada data pelanggan'
              : 'Tidak ada hasil untuk "$_searchQuery"',
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
        ),
      ]),
    );
  }

  // ─── Customer Card ────────────────────────────────────────────────────────

  Widget _customerCard(CustomerModel customer) {
    final services = _servicesForCustomer(customer);
    final totalService = services.length;
    final lastService  = services.isNotEmpty ? services.first : null;

    String? lastDate;
    if (lastService != null) {
      try {
        final dt = DateTime.parse(lastService.createdAt).toLocal();
        lastDate = DateFormat('dd MMM yyyy, HH:mm', 'id').format(dt);
      } catch (_) {}
    }

    // Status summary
    final aktif    = services.where((s) => s.status != ServiceStatus.sudahDiambil && s.status != ServiceStatus.dibatalkan).length;
    final selesai  = services.where((s) => s.status == ServiceStatus.selesai || s.status == ServiceStatus.sudahDiambil).length;

    return GestureDetector(
      onTap: () => _showCustomerDetail(customer, services),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))],
        ),
        child: Row(children: [
          // Avatar
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)]),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: 14),
          // Info
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(customer.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
            const SizedBox(height: 3),
            Row(children: [
              const Icon(Icons.phone_outlined, size: 12, color: Color(0xFF64748B)),
              const SizedBox(width: 4),
              Text(customer.phone, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              _miniChip('$totalService servis', _blue, _blueLt),
              if (aktif > 0) ...[
                const SizedBox(width: 6),
                _miniChip('$aktif aktif', const Color(0xFFD97706), const Color(0xFFFEF3C7)),
              ],
              if (selesai > 0) ...[
                const SizedBox(width: 6),
                _miniChip('$selesai selesai', const Color(0xFF16A34A), const Color(0xFFDCFCE7)),
              ],
            ]),
          ])),
          // Right side
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (lastDate != null)
              Text(lastDate, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
            const SizedBox(height: 6),
            const Icon(Icons.chevron_right, color: Color(0xFF94A3B8), size: 18),
          ]),
        ]),
      ),
    );
  }

  Widget _miniChip(String text, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: textColor, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }

  // ─── Customer Detail Bottom Sheet ─────────────────────────────────────────

  void _showCustomerDetail(CustomerModel customer, List<ServiceModel> services) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (_, scrollCtrl) => Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Row(children: [
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(customer.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF0F172A))),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.phone_outlined, size: 14, color: Color(0xFF64748B)),
                    const SizedBox(width: 4),
                    Text(customer.phone, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                  ]),
                ])),
              ]),
            ),
            const SizedBox(height: 16),
            // Stats
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                _detailStat('Total Servis', '${services.length}', Icons.build, _blue),
                const SizedBox(width: 10),
                _detailStat(
                  'Total Biaya',
                  NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0).format(
                    services.fold<double>(0, (sum, s) => sum + (s.finalCost ?? s.estimatedCost)),
                  ),
                  Icons.payments_outlined,
                  const Color(0xFF16A34A),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            // Riwayat Servis header
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Riwayat Servis', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B))),
              ),
            ),
            const SizedBox(height: 8),
            // List
            Expanded(
              child: services.isEmpty
                  ? const Center(child: Text('Belum ada riwayat servis', style: TextStyle(color: Color(0xFF94A3B8))))
                  : ListView.builder(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      itemCount: services.length,
                      itemBuilder: (_, i) => _serviceHistoryTile(services[i]),
                    ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _detailStat(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 10)),
            const SizedBox(height: 2),
            Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis),
          ])),
        ]),
      ),
    );
  }

  Widget _serviceHistoryTile(ServiceModel s) {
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
      case ServiceStatus.sudahDiambil:
        statusColor = const Color(0xFFF1F5F9); textColor = const Color(0xFF475569); break;
      case ServiceStatus.dibatalkan:
        statusColor = const Color(0xFFFEE2E2); textColor = const Color(0xFF991B1B); break;
    }

    String? tgl;
    try {
      final dt = DateTime.parse(s.createdAt).toLocal();
      tgl = DateFormat('dd MMM yyyy, HH:mm', 'id').format(dt);
    } catch (_) {}

    final currency = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);

    return GestureDetector(
      onTap: () {
        Navigator.pop(context); // close bottom sheet
        Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceDetailScreen(service: s)));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.smartphone, color: Color(0xFF475569), size: 16),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${s.deviceBrand} ${s.deviceType}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text(s.invoiceNumber, style: const TextStyle(color: Color(0xFF64748B), fontSize: 11)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(20)),
              child: Text(s.status.label, style: TextStyle(color: textColor, fontSize: 9, fontWeight: FontWeight.bold)),
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Text(tgl ?? '-', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
            const Spacer(),
            Text(currency.format(s.finalCost ?? s.estimatedCost), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F172A))),
          ]),
          const SizedBox(height: 4),
          Text(s.complaint, style: const TextStyle(color: Color(0xFF64748B), fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}
