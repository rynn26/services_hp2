import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/service_model.dart';
import '../services/database_service.dart';
import '../models/service_log_model.dart';
import '../services/whatsapp_service.dart';
import '../services/reports_service.dart'; // TokoConfig
import 'warranty_screen.dart';

class CustomerTrackingScreen extends StatefulWidget {
  const CustomerTrackingScreen({super.key});

  @override
  State<CustomerTrackingScreen> createState() => _CustomerTrackingScreenState();
}

class _CustomerTrackingScreenState extends State<CustomerTrackingScreen> {
  final _invoiceCtrl = TextEditingController();
  ServiceModel? _result;
  List<ServiceLogModel> _logs = [];
  bool _isSearching = false;
  bool _searched = false;

  Future<void> _search() async {
    final query = _invoiceCtrl.text.trim();
    if (query.isEmpty) return;

    setState(() { _isSearching = true; _searched = true; _result = null; });

    final service = await DatabaseService.instance.getServiceByInvoice(query);
    final logs = service != null ? await DatabaseService.instance.getLogsForService(service.id) : <ServiceLogModel>[];

    setState(() {
      _result = service;
      _logs = logs;
      _isSearching = false;
    });
  }

  double _statusProgress(ServiceStatus s) {
    switch (s) {
      case ServiceStatus.menungguPengecekan: return 0.1;
      case ServiceStatus.sedangDiperbaiki: return 0.55;
      case ServiceStatus.menungguSparepart: return 0.3;
      case ServiceStatus.selesai: return 1.0;
      case ServiceStatus.sudahDiambil: return 1.0;
      case ServiceStatus.dibatalkan: return 0.0;
    }
  }

  @override
  void dispose() {
    _invoiceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)), onPressed: () => Navigator.pop(context)),
        title: const Text('Barokah Cell', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Lacak Perbaikan', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
            const SizedBox(height: 8),
            const Text('Masukkan nomor invoice untuk melihat status perbaikan perangkat Anda secara real-time.', style: TextStyle(color: Color(0xFF64748B), fontSize: 14)),
            const SizedBox(height: 24),

            // Search
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2E8F0))),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _invoiceCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(hintText: 'Contoh: SRV-20260515-001', border: InputBorder.none),
                      onSubmitted: (_) => _search(),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isSearching ? null : _search,
                    icon: _isSearching ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.search, size: 18),
                    label: const Text('Cek'),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            if (_searched && !_isSearching && _result == null)
              const Center(
                child: Column(
                  children: [
                    Icon(Icons.search_off, size: 64, color: Color(0xFFCBD5E1)),
                    SizedBox(height: 16),
                    Text('Invoice tidak ditemukan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('Periksa kembali nomor invoice Anda.', style: TextStyle(color: Color(0xFF94A3B8))),
                  ],
                ),
              ),

            if (_result != null) ...[
              // Status Card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Status Sekarang', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(20)),
                              child: Row(children: [const Icon(Icons.circle, color: Color(0xFF2563EB), size: 8), const SizedBox(width: 8), Text(_result!.status.label, style: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold, fontSize: 11))]),
                            ),
                          ],
                        ),
                        Text('${(_statusProgress(_result!.status) * 100).toInt()}%', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                      ],
                    ),
                    const SizedBox(height: 24),
                    LinearProgressIndicator(value: _statusProgress(_result!.status), backgroundColor: const Color(0xFFF1F5F9), color: const Color(0xFF2563EB), minHeight: 8, borderRadius: BorderRadius.circular(4)),
                    const SizedBox(height: 12),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Masuk', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                        Text('Selesai', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(child: _infoBox('Teknisi', _result!.technicianName ?? '-')),
                        const SizedBox(width: 16),
                        Expanded(child: _infoBox('Estimasi Biaya', 'Rp ${NumberFormat.compact().format(_result!.estimatedCost)}')),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Device Info
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.smartphone, color: Color(0xFF475569))),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${_result!.deviceBrand} ${_result!.deviceType}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              Text('Invoice: ${_result!.invoiceNumber}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    const Text('Keluhan:', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(_result!.complaint, style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Timeline
              const Text('RIWAYAT AKTIVITAS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 1)),
              const SizedBox(height: 16),
              if (_logs.isEmpty)
                const Text('Belum ada aktivitas.', style: TextStyle(color: Color(0xFF94A3B8)))
              else
                ...List.generate(_logs.length, (i) => _timelineItem(_logs[i], i == _logs.length - 1)),
              const SizedBox(height: 32),

              // Help
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF1D4ED8), Color(0xFF2563EB)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.support_agent, color: Colors.white, size: 36),
                    const SizedBox(height: 12),
                    const Text('Butuh bantuan?', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Hubungi tim kami jika ada pertanyaan mengenai perbaikan Anda.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WarrantyScreen())),
                      icon: const Icon(Icons.verified_user_outlined),
                      label: const Text('Cek Garansi Servis'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => WhatsappService.sendMessage(
                        TokoConfig.wa,
                        'Halo Barokah Cell, saya ingin menanyakan status servis HP saya.',
                      ),
                      icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
                      label: const Text('Chat WhatsApp', style: TextStyle(color: Colors.white)),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white38), minimumSize: const Size(double.infinity, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _infoBox(String label, String value) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 11)),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A))),
    ]),
  );

  Widget _timelineItem(ServiceLogModel log, bool isLast) {
    return IntrinsicHeight(
      child: Row(
        children: [
          Column(
            children: [
              Container(width: 24, height: 24, decoration: const BoxDecoration(color: Color(0xFF2563EB), shape: BoxShape.circle), child: const Icon(Icons.check, size: 14, color: Colors.white)),
              if (!isLast) Expanded(child: Container(width: 2, color: const Color(0xFFE2E8F0))),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(log.action, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text(_formatDate(log.createdAt), style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      return DateFormat('dd MMM yyyy, HH:mm', 'id').format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso;
    }
  }
}
