import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/service_model.dart';
import '../services/database_service.dart';
import 'service_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchCtrl = TextEditingController();
  final _currency   = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
  final _dateFmt    = DateFormat('dd MMM yyyy', 'id');

  List<ServiceModel> _all      = [];
  List<ServiceModel> _filtered = [];
  bool _isLoading = true;
  String? _error;
  String _search  = '';
  int    _tabIdx  = 0; // 0=Semua, 1=Selesai, 2=Sudah Diambil, 3=Dibatalkan
  String _sortBy  = 'terbaru';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await DatabaseService.instance.getAllServices();
      // Tampilkan semua yang sudah selesai (selesai + sudah diambil)
      _all = data.where((s) =>
        s.status == ServiceStatus.selesai ||
        s.status == ServiceStatus.sudahDiambil ||
        s.status == ServiceStatus.dibatalkan,
      ).toList();
      _applyFilter();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilter() {
    var list = [..._all];

    // Tab filter
    if (_tabIdx == 1) {
      list = list.where((s) => s.status == ServiceStatus.selesai).toList();
    } else if (_tabIdx == 2) {
      list = list.where((s) => s.status == ServiceStatus.sudahDiambil).toList();
    } else if (_tabIdx == 3) {
      list = list.where((s) => s.status == ServiceStatus.dibatalkan).toList();
    }

    // Search
    if (_search.isNotEmpty) {
      final q = _search.toLowerCase();
      list = list.where((s) =>
        s.invoiceNumber.toLowerCase().contains(q) ||
        s.customerName.toLowerCase().contains(q) ||
        s.deviceBrand.toLowerCase().contains(q) ||
        s.deviceType.toLowerCase().contains(q) ||
        s.customerPhone.contains(q),
      ).toList();
    }

    // Sort
    switch (_sortBy) {
      case 'terlama':
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case 'biaya_tinggi':
        list.sort((a, b) => (b.finalCost ?? b.estimatedCost).compareTo(a.finalCost ?? a.estimatedCost));
        break;
      case 'biaya_rendah':
        list.sort((a, b) => (a.finalCost ?? a.estimatedCost).compareTo(b.finalCost ?? b.estimatedCost));
        break;
      default:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    setState(() => _filtered = list);
  }

  // ── Stats ────────────────────────────────────────────────────────────────

  int    get _countSelesai    => _all.where((s) => s.status == ServiceStatus.selesai).length;
  int    get _countDiambil    => _all.where((s) => s.status == ServiceStatus.sudahDiambil).length;
  double get _totalRevenue    => _all.where((s) => s.status == ServiceStatus.sudahDiambil).fold(0, (sum, s) => sum + (s.finalCost ?? s.estimatedCost));

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [_buildHeader()],
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _buildError()
                : Column(children: [
                    _buildTabsAndSearch(),
                    Expanded(child: _buildList()),
                  ]),
      ),
    );
  }

  Widget _buildHeader() {
    return SliverAppBar(
      expandedHeight: 210,
      pinned: true,
      backgroundColor: const Color(0xFF0F172A),
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0F172A), Color(0xFF1E3A5F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title row
                  const Row(children: [
                    Icon(Icons.history_rounded, color: Colors.white70, size: 20),
                    SizedBox(width: 10),
                    Text('Riwayat Servis', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 4),
                  const Text('Semua servis yang sudah selesai', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  const SizedBox(height: 20),

                  // 3 stat cards
                  Row(children: [
                    Expanded(child: _statCard(
                      icon: Icons.done_all_rounded,
                      label: 'Selesai',
                      value: '$_countSelesai',
                      sub: 'belum diambil',
                      color: const Color(0xFF4ADE80),
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: _statCard(
                      icon: Icons.check_circle_rounded,
                      label: 'Sudah Diambil',
                      value: '$_countDiambil',
                      sub: 'selesai total',
                      color: const Color(0xFF818CF8),
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: _statCard(
                      icon: Icons.payments_rounded,
                      label: 'Pemasukan',
                      value: _currency.format(_totalRevenue),
                      sub: 'total',
                      color: const Color(0xFFFBBF24),
                      smallValue: true,
                    )),
                  ]),
                ],
              ),
            ),
          ),
        ),
        title: const Text('Riwayat Servis', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
      ),
      actions: [
        IconButton(
          onPressed: _load,
          icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required String value,
    required String sub,
    required Color color,
    bool smallValue = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 6),
        Text(value,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: smallValue ? 10 : 18),
          maxLines: 1, overflow: TextOverflow.ellipsis,
        ),
        Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _buildTabsAndSearch() {
    return Container(
      color: Colors.white,
      child: Column(children: [
        // Tab chips
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(children: [
            _tabChip(0, 'Semua', Icons.list_alt_rounded, const Color(0xFF475569)),
            const SizedBox(width: 8),
            _tabChip(1, 'Selesai', Icons.done_all_rounded, const Color(0xFF16A34A)),
            const SizedBox(width: 8),
            _tabChip(2, 'Sudah Diambil', Icons.check_circle_rounded, const Color(0xFF7C3AED)),
            const SizedBox(width: 8),
            _tabChip(3, 'Dibatalkan', Icons.cancel_outlined, const Color(0xFF991B1B)),
          ]),
        ),
        const SizedBox(height: 10),

        // Search + sort
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(children: [
            Expanded(
              child: SizedBox(
                height: 42,
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) { _search = v.toLowerCase(); _applyFilter(); },
                  decoration: InputDecoration(
                    hintText: 'Cari nama, invoice, HP...',
                    hintStyle: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8), size: 18),
                    suffixIcon: _search.isNotEmpty
                        ? IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.close, size: 16, color: Color(0xFF94A3B8)),
                            onPressed: () { _searchCtrl.clear(); _search = ''; _applyFilter(); },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB))),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Sort dropdown
            PopupMenuButton<String>(
              initialValue: _sortBy,
              onSelected: (v) { _sortBy = v; _applyFilter(); },
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Container(
                height: 42, width: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.sort_rounded, color: Color(0xFF475569), size: 20),
              ),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'terbaru',     child: Text('Terbaru')),
                const PopupMenuItem(value: 'terlama',     child: Text('Terlama')),
                const PopupMenuItem(value: 'biaya_tinggi',child: Text('Biaya ↑')),
                const PopupMenuItem(value: 'biaya_rendah',child: Text('Biaya ↓')),
              ],
            ),
          ]),
        ),

        // Count row
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Row(children: [
            Text('${_filtered.length} data ditemukan', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w500)),
          ]),
        ),
      ]),
    );
  }

  Widget _tabChip(int idx, String label, IconData icon, Color color) {
    final isActive = _tabIdx == idx;
    return GestureDetector(
      onTap: () { setState(() => _tabIdx = idx); _applyFilter(); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? color : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isActive ? color : color.withOpacity(0.3), width: isActive ? 0 : 1),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: isActive ? Colors.white : color),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isActive ? Colors.white : color)),
        ]),
      ),
    );
  }

  Widget _buildList() {
    if (_filtered.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72, height: 72,
            decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
            child: const Icon(Icons.history_rounded, color: Color(0xFFCBD5E1), size: 36),
          ),
          const SizedBox(height: 14),
          Text(
            _tabIdx == 2
                ? 'Belum ada yang "Sudah Diambil"'
                : _tabIdx == 1
                    ? 'Belum ada servis "Selesai"'
                    : 'Belum ada riwayat servis',
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          Text(
            _tabIdx == 2
                ? 'Buka Detail Servis → tekan "Sudah Diambil"'
                : 'Servis yang selesai akan muncul di sini',
            style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        itemCount: _filtered.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _historyCard(_filtered[i]),
      ),
    );
  }

  Widget _historyCard(ServiceModel s) {
    final isDiambil = s.status == ServiceStatus.sudahDiambil;
    final cost      = s.finalCost ?? s.estimatedCost;
    final date      = DateTime.tryParse(s.createdAt);
    final picked    = s.pickedUpAt != null ? DateTime.tryParse(s.pickedUpAt!) : null;

    final isBatal   = s.status == ServiceStatus.dibatalkan;
    final badgeColor = isBatal ? const Color(0xFF991B1B) : isDiambil ? const Color(0xFF7C3AED) : const Color(0xFF16A34A);
    final badgeBg    = isBatal ? const Color(0xFFFEE2E2) : isDiambil ? const Color(0xFFEDE9FE) : const Color(0xFFDCFCE7);
    final badgeIcon  = isBatal ? Icons.cancel_outlined : isDiambil ? Icons.check_circle_rounded : Icons.done_all_rounded;
    final badgeLabel = isBatal ? 'Dibatalkan' : isDiambil ? 'Sudah Diambil' : 'Selesai';

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceDetailScreen(service: s))),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isBatal ? const Color(0xFFFEE2E2) : isDiambil ? const Color(0xFFEDE9FE) : const Color(0xFFF0FDF4), width: 1.5),
          boxShadow: [const BoxShadow(color: Color(0x07000000), blurRadius: 8, offset: Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Row 1: device info + badge
          Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: isDiambil ? const Color(0xFFEDE9FE) : const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.smartphone_rounded, color: badgeColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${s.deviceBrand} ${s.deviceType}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
              Text(s.customerName, style: const TextStyle(color: Color(0xFF64748B), fontSize: 11)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(badgeIcon, color: badgeColor, size: 11),
                const SizedBox(width: 4),
                Text(badgeLabel, style: TextStyle(color: badgeColor, fontSize: 9, fontWeight: FontWeight.bold)),
              ]),
            ),
          ]),

          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),

          // Row 2: detail grid 2x2
          Row(children: [
            Expanded(child: _info(Icons.receipt_rounded, 'Invoice', s.invoiceNumber, const Color(0xFF2563EB))),
            Expanded(child: _info(Icons.phone_rounded, 'No. WA', s.customerPhone, const Color(0xFF0891B2))),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: _info(Icons.calendar_today_rounded, 'Tgl Masuk', date != null ? _dateFmt.format(date) : '-', const Color(0xFF7C3AED))),
            Expanded(child: _info(
              isDiambil ? Icons.exit_to_app_rounded : Icons.pending_rounded,
              isDiambil ? 'Tgl Diambil' : 'Status',
              isDiambil && picked != null ? _dateFmt.format(picked) : (isDiambil ? '-' : 'Belum diambil'),
              isDiambil ? const Color(0xFF16A34A) : const Color(0xFFD97706),
            )),
          ]),

          const SizedBox(height: 10),

          // Row 3: keluhan + biaya
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              Expanded(
                child: Text(s.complaint,
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              Text(_currency.format(cost),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _info(IconData icon, String label, String value, Color color) {
    return Row(children: [
      Icon(icon, color: color, size: 13),
      const SizedBox(width: 5),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9, fontWeight: FontWeight.w500)),
        Text(value, style: const TextStyle(color: Color(0xFF1E293B), fontSize: 11, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
      ])),
    ]);
  }

  Widget _buildError() {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 48),
      const SizedBox(height: 12),
      const Text('Gagal memuat data', style: TextStyle(fontWeight: FontWeight.bold)),
      Text(_error ?? '', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
      const SizedBox(height: 16),
      ElevatedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Coba Lagi')),
    ]));
  }
}
