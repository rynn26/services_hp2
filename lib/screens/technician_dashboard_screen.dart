import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/service_provider.dart';
import '../models/service_model.dart';
import '../services/session_service.dart';
import 'service_detail_screen.dart';
import 'update_service_screen.dart';

class TechnicianDashboardScreen extends StatefulWidget {
  const TechnicianDashboardScreen({super.key});

  @override
  State<TechnicianDashboardScreen> createState() => _TechnicianDashboardScreenState();
}

class _TechnicianDashboardScreenState extends State<TechnicianDashboardScreen> {
  String _techName = '';
  String _techId   = '';

  static const _yellow   = Color(0xFFF59E0B);
  static const _yellowDk = Color(0xFFD97706);
  static const _yellowLt = Color(0xFFFEF3C7);

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    final name = await SessionService.getName();
    final id   = await SessionService.getId();
    if (mounted) setState(() { _techName = name; _techId = id; });
  }

  @override
  Widget build(BuildContext context) {
    final provider   = context.watch<ServiceProvider>();
    final allActive  = provider.aktifServices;
    final myServices = allActive.where((s) => s.technicianId == _techId || s.technicianName == _techName).toList();
    final unassigned = allActive.where((s) => s.technicianId == null && s.technicianName == null).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: RefreshIndicator(
        color: _yellow,
        onRefresh: () => provider.loadAll(),
        child: CustomScrollView(
          slivers: [
            // ─── App Bar ─────────────────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 160,
              pinned: true,
              backgroundColor: _yellowDk,
              elevation: 0,
              actions: [
                IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: () => provider.loadAll()),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFD97706)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            _techName.isEmpty ? '...' : 'Halo, $_techName 👋',
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text('${myServices.length} tugas aktif hari ini', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Stats Row
                  Row(children: [
                    Expanded(child: _miniStat('Tugas Saya', '${myServices.length}', Icons.assignment_ind, _yellowLt, _yellowDk)),
                    const SizedBox(width: 12),
                    Expanded(child: _miniStat('Belum Ditugaskan', '${unassigned.length}', Icons.inbox, const Color(0xFFDBEAFE), const Color(0xFF2563EB))),
                    const SizedBox(width: 12),
                    Expanded(child: _miniStat('Total Aktif', '${allActive.length}', Icons.work, const Color(0xFFDCFCE7), const Color(0xFF16A34A))),
                  ]),
                  const SizedBox(height: 24),

                  // ── Tugas Saya ──
                  _sectionHeader('Tugas Saya', '${myServices.length} servis', _yellow),
                  const SizedBox(height: 12),
                  if (myServices.isEmpty)
                    _emptyCard('Tidak ada tugas yang ditugaskan ke Anda saat ini.', icon: Icons.check_circle_outline, iconColor: const Color(0xFF16A34A))
                  else
                    ...myServices.map((s) => _serviceCard(context, s, isHighlighted: true)),
                  const SizedBox(height: 24),

                  // ── Belum Ditugaskan ──
                  if (unassigned.isNotEmpty) ...[
                    _sectionHeader('Menunggu Penugasan', '${unassigned.length} servis', const Color(0xFF2563EB)),
                    const SizedBox(height: 12),
                    ...unassigned.map((s) => _serviceCard(context, s)),
                    const SizedBox(height: 24),
                  ],

                  // ── Semua Servis Aktif ──
                  _sectionHeader('Semua Servis Aktif', '${allActive.length} total', const Color(0xFF64748B)),
                  const SizedBox(height: 12),
                  if (allActive.isEmpty)
                    _emptyCard('Belum ada servis aktif.')
                  else
                    ...allActive.take(8).map((s) => _serviceCard(context, s)),
                  const SizedBox(height: 80),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniStat(String label, String value, IconData icon, Color bg, Color tc) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)), child: Icon(icon, size: 16, color: tc)),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: tc)),
        Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }

  Widget _sectionHeader(String title, String sub, Color accentColor) {
    return Row(children: [
      Container(width: 4, height: 20, decoration: BoxDecoration(color: accentColor, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 10),
      Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
        child: Text(sub, style: TextStyle(color: accentColor, fontSize: 11, fontWeight: FontWeight.bold)),
      ),
    ]);
  }

  Widget _serviceCard(BuildContext context, ServiceModel s, {bool isHighlighted = false}) {
    Color statusBg, statusTc;
    IconData statusIcon;
    switch (s.status) {
      case ServiceStatus.menungguPengecekan:
        statusBg = const Color(0xFFFEF3C7); statusTc = const Color(0xFFD97706); statusIcon = Icons.hourglass_empty; break;
      case ServiceStatus.sedangDiperbaiki:
        statusBg = const Color(0xFFDBEAFE); statusTc = const Color(0xFF2563EB); statusIcon = Icons.build; break;
      case ServiceStatus.menungguSparepart:
        statusBg = const Color(0xFFFEE2E2); statusTc = const Color(0xFFDC2626); statusIcon = Icons.inventory; break;
      case ServiceStatus.selesai:
        statusBg = const Color(0xFFDCFCE7); statusTc = const Color(0xFF16A34A); statusIcon = Icons.done_all; break;
      default:
        statusBg = const Color(0xFFF1F5F9); statusTc = const Color(0xFF475569); statusIcon = Icons.archive;
    }

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceDetailScreen(service: s))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isHighlighted ? Border.all(color: _yellow, width: 2) : null,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // Status indicator
                  Container(width: 4, height: 50, decoration: BoxDecoration(color: statusTc, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 12),
                  Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(10)), child: Icon(statusIcon, size: 20, color: statusTc)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${s.deviceBrand} ${s.deviceType}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text('${s.invoiceNumber} • ${s.customerName}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                      const SizedBox(height: 4),
                      Text(s.complaint, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  Column(children: [
                    Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(20)), child: Text(s.status.label, style: TextStyle(color: statusTc, fontSize: 9, fontWeight: FontWeight.bold))),
                    const SizedBox(height: 8),
                    const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1), size: 18),
                  ]),
                ],
              ),
            ),
            // Action bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16))),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UpdateServiceScreen(service: s))),
                    icon: const Icon(Icons.edit_note, size: 16),
                    label: const Text('Update', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _yellowDk,
                      side: const BorderSide(color: _yellow),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceDetailScreen(service: s))),
                    icon: const Icon(Icons.visibility_outlined, size: 16),
                    label: const Text('Detail', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _yellowDk,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard(String msg, {IconData icon = Icons.inbox_outlined, Color iconColor = const Color(0xFFCBD5E1)}) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Center(child: Column(children: [
        Icon(icon, size: 40, color: iconColor),
        const SizedBox(height: 8),
        Text(msg, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13), textAlign: TextAlign.center),
      ])),
    );
  }
}
