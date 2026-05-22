import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/service_provider.dart';
import '../models/service_model.dart';
import 'service_detail_screen.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  int _activeFilterIndex = 0;
  String _searchQuery = '';

  // Index: 0=Semua, 1=Menunggu, 2=Diperbaiki, 3=Selesai, 4=Sudah Diambil, 5=Dibatalkan
  final List<(String, IconData, Color)> _filters = [
    ('Semua',          Icons.list_alt_rounded,        Color(0xFF475569)),
    ('Menunggu',       Icons.hourglass_empty_rounded,  Color(0xFFD97706)),
    ('Diperbaiki',     Icons.build_rounded,            Color(0xFF2563EB)),
    ('Selesai',        Icons.done_all_rounded,         Color(0xFF16A34A)),
    ('Sudah Diambil',  Icons.check_circle_rounded,     Color(0xFF7C3AED)),
    ('Dibatalkan',     Icons.cancel_outlined,          Color(0xFF991B1B)),
  ];

  List<ServiceModel> _filteredServices(List<ServiceModel> all) {
    List<ServiceModel> list = all;

    switch (_activeFilterIndex) {
      case 1:
        list = list.where((s) => s.status == ServiceStatus.menungguPengecekan || s.status == ServiceStatus.menungguSparepart).toList();
        break;
      case 2:
        list = list.where((s) => s.status == ServiceStatus.sedangDiperbaiki).toList();
        break;
      case 3:
        list = list.where((s) => s.status == ServiceStatus.selesai).toList();
        break;
      case 4:
        list = list.where((s) => s.status == ServiceStatus.sudahDiambil).toList();
        break;
      case 5:
        list = list.where((s) => s.status == ServiceStatus.dibatalkan).toList();
        break;
    }

    if (_searchQuery.isNotEmpty) {
      list = list.where((s) =>
        s.invoiceNumber.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        s.customerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        s.deviceBrand.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        s.deviceType.toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    }
    return list;
  }

  Color _statusColor(ServiceStatus status) {
    switch (status) {
      case ServiceStatus.menungguPengecekan: return const Color(0xFFFEF3C7);
      case ServiceStatus.sedangDiperbaiki: return const Color(0xFFDBEAFE);
      case ServiceStatus.menungguSparepart: return const Color(0xFFFEE2E2);
      case ServiceStatus.selesai: return const Color(0xFFDCFCE7);
      case ServiceStatus.sudahDiambil: return const Color(0xFFF1F5F9);
      case ServiceStatus.dibatalkan: return const Color(0xFFFEE2E2);
    }
  }

  Color _statusTextColor(ServiceStatus status) {
    switch (status) {
      case ServiceStatus.menungguPengecekan: return const Color(0xFFD97706);
      case ServiceStatus.sedangDiperbaiki: return const Color(0xFF2563EB);
      case ServiceStatus.menungguSparepart: return const Color(0xFFDC2626);
      case ServiceStatus.selesai: return const Color(0xFF16A34A);
      case ServiceStatus.sudahDiambil: return const Color(0xFF475569);
      case ServiceStatus.dibatalkan: return const Color(0xFF991B1B);
    }
  }

  double _statusProgress(ServiceStatus status) {
    switch (status) {
      case ServiceStatus.menungguPengecekan: return 0.1;
      case ServiceStatus.sedangDiperbaiki: return 0.5;
      case ServiceStatus.menungguSparepart: return 0.3;
      case ServiceStatus.selesai: return 1.0;
      case ServiceStatus.sudahDiambil: return 1.0;
      case ServiceStatus.dibatalkan: return 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServiceProvider>();
    // Selalu pakai provider.services (sudah include semua status setelah fix provider)
    final services = _filteredServices(provider.services);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const Padding(
          padding: EdgeInsets.all(8.0),
          child: CircleAvatar(backgroundColor: Color(0xFFE0F2FE), child: Icon(Icons.build, color: Color(0xFF2563EB), size: 18)),
        ),
        title: const Text('Repair Tracking', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_outlined, color: Color(0xFF1E293B)), onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Cari invoice, nama, atau perangkat...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8)),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filters.length,
              itemBuilder: (context, index) {
                final isActive = _activeFilterIndex == index;
                final (label, icon, color) = _filters[index];
                return GestureDetector(
                  onTap: () => setState(() => _activeFilterIndex = index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isActive ? color : color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isActive ? color : color.withOpacity(0.3),
                        width: isActive ? 0 : 1,
                      ),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icon, size: 14, color: isActive ? Colors.white : color),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: TextStyle(
                          color: isActive ? Colors.white : color,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ]),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : services.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_outlined, size: 64, color: Color(0xFFCBD5E1)),
                            SizedBox(height: 16),
                            Text('Tidak ada data servis', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => provider.loadAll(),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: services.length,
                          itemBuilder: (context, index) {
                            final s = services[index];
                            return GestureDetector(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServiceDetailScreen(service: s))),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(s.invoiceNumber, style: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold, fontSize: 13)),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                          decoration: BoxDecoration(color: _statusColor(s.status), borderRadius: BorderRadius.circular(20)),
                                          child: Text(s.status.label, style: TextStyle(color: _statusTextColor(s.status), fontWeight: FontWeight.bold, fontSize: 10)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text('${s.deviceBrand} ${s.deviceType}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        const Icon(Icons.person_outline, size: 14, color: Color(0xFF64748B)),
                                        const SizedBox(width: 4),
                                        Text(s.customerName, style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                                        const SizedBox(width: 16),
                                        const Icon(Icons.engineering_outlined, size: 14, color: Color(0xFF64748B)),
                                        const SizedBox(width: 4),
                                        Text(s.technicianName ?? 'Belum ditentukan', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text('Progress Repair', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                                        Text('${(_statusProgress(s.status) * 100).toInt()}%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _statusTextColor(s.status))),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    LinearProgressIndicator(
                                      value: _statusProgress(s.status),
                                      backgroundColor: const Color(0xFFF1F5F9),
                                      color: _statusTextColor(s.status),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
