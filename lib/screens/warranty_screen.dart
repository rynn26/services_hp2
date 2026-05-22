import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import '../models/service_model.dart';
import '../services/database_service.dart';
import '../services/whatsapp_service.dart';
import '../services/reports_service.dart'; // untuk TokoConfig
import '../services/wib_time_helper.dart';

class WarrantyScreen extends StatefulWidget {
  const WarrantyScreen({super.key});
  @override
  State<WarrantyScreen> createState() => _WarrantyScreenState();
}

class _WarrantyScreenState extends State<WarrantyScreen> {
  final _ctrl = TextEditingController();
  ServiceModel? _result;
  bool _isSearching = false;
  bool _searched = false;

  Future<void> _search() async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    setState(() { _isSearching = true; _searched = true; _result = null; });
    final service = await DatabaseService.instance.getServiceByInvoice(q);
    if (mounted) setState(() { _result = service; _isSearching = false; });
  }

  WarrantyInfo? _calcWarranty(ServiceModel s) {
    if (s.completedAt == null) return null;
    try {
      final completed = DateTime.parse(s.completedAt!);
      final expiry    = completed.add(Duration(days: s.warrantyDays));
      final now       = WibTimeHelper.now();
      final remaining = expiry.difference(now).inDays;
      return WarrantyInfo(
        completedAt: completed,
        expiryDate: expiry,
        remainingDays: remaining,
        // Garansi aktif hanya jika servis sudah benar-benar selesai
        isActive: remaining > 0 &&
            (s.status == ServiceStatus.selesai ||
             s.status == ServiceStatus.sudahDiambil),
      );
    } catch (_) { return null; }
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final warranty = _result != null ? _calcWarranty(_result!) : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)), onPressed: () => Navigator.pop(context)),
        title: const Text('Cek Garansi', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1D4ED8), Color(0xFF2563EB)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: const Color(0xFF1D4ED8).withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
              ),
              child: Column(children: [
                Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle), child: const Icon(Icons.verified_user, color: Colors.white, size: 40)),
                const SizedBox(height: 16),
                const Text('Cek Status Garansi', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Masukkan nomor invoice untuk memeriksa garansi servis Anda.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 13)),
              ]),
            ),
            const SizedBox(height: 24),

            // Search
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                TextField(
                  controller: _ctrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: SRV-20260515-001',
                    prefixIcon: Icon(Icons.receipt_long_outlined, color: Color(0xFF2563EB)),
                    border: OutlineInputBorder(),
                    label: Text('Nomor Invoice'),
                  ),
                  onSubmitted: (_) => _search(),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isSearching ? null : _search,
                    icon: _isSearching ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.search),
                    label: const Text('Cek Garansi'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ]),
            ),

            // Not found
            if (_searched && !_isSearching && _result == null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: const Column(children: [
                  Icon(Icons.search_off, size: 48, color: Color(0xFFCBD5E1)),
                  SizedBox(height: 12),
                  Text('Invoice tidak ditemukan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  SizedBox(height: 4),
                  Text('Pastikan nomor invoice sudah benar.', style: TextStyle(color: Color(0xFF94A3B8))),
                ]),
              ),
            ],

            // Result
            if (_result != null) ...[
              const SizedBox(height: 24),

              // Status garansi utama
              if (warranty != null) _warrantyStatusCard(warranty) else _noWarrantyCard(_result!),
              const SizedBox(height: 16),

              // Info perangkat
              _infoCard(
                title: 'Detail Perangkat',
                children: [
                  _row('Perangkat', '${_result!.deviceBrand} ${_result!.deviceType}'),
                  _row('Customer', _result!.customerName),
                  _row('Invoice', _result!.invoiceNumber),
                  _row('Teknisi', _result!.technicianName ?? '-'),
                  _row('Status Servis', _result!.status.label),
                ],
              ),
              const SizedBox(height: 16),

              // QR Garansi
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  const Text('QR Kartu Garansi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  const Text('Tunjukkan QR ini saat klaim garansi', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                  const SizedBox(height: 16),
                  QrImageView(data: 'WARRANTY:${_result!.invoiceNumber}', version: QrVersions.auto, size: 160),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(20)),
                    child: Text(_result!.invoiceNumber, style: const TextStyle(color: Color(0xFF1D4ED8), fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ]),
              ),
              const SizedBox(height: 16),

              // Tombol WA klaim
              ElevatedButton.icon(
                onPressed: () => WhatsappService.sendMessage(
                  TokoConfig.wa,
                  'Halo, saya ingin klaim garansi untuk servis dengan invoice ${_result!.invoiceNumber} atas nama ${_result!.customerName}.',
                ),
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Hubungi untuk Klaim Garansi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ],
        ),
      ),
    );
  }

  Widget _warrantyStatusCard(WarrantyInfo w) {
    final isActive  = w.isActive;
    final bg        = isActive ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2);
    final tc        = isActive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    final icon      = isActive ? Icons.verified_user    : Icons.gpp_bad;
    final pct       = isActive ? (w.remainingDays / _result!.warrantyDays).clamp(0.0, 1.0) : 0.0;
    final fmt       = DateFormat('dd MMMM yyyy', 'id');

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bg, width: 2),
      ),
      child: Column(children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(icon, color: tc, size: 28)),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(isActive ? 'GARANSI AKTIF ✅' : 'GARANSI KADALUARSA ❌', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: tc)),
            Text(isActive ? '${w.remainingDays} hari tersisa' : 'Garansi telah berakhir', style: TextStyle(color: tc.withValues(alpha: 0.7), fontSize: 13)),
          ])),
          Text('${(pct * 100).toInt()}%', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: tc)),
        ]),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: pct, minHeight: 10, backgroundColor: const Color(0xFFF1F5F9), color: tc),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _dateBox('Tanggal Selesai', fmt.format(w.completedAt), const Color(0xFF64748B))),
          const SizedBox(width: 12),
          Expanded(child: _dateBox('Garansi Hingga', fmt.format(w.expiryDate), tc)),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: bg.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Icon(Icons.info_outline, size: 16, color: tc),
            const SizedBox(width: 8),
            Expanded(child: Text(isActive ? 'Garansi mencakup kerusakan yang berkaitan dengan perbaikan yang dilakukan.' : 'Masa garansi telah habis. Hubungi kami untuk servis berbayar.', style: TextStyle(color: tc, fontSize: 11))),
          ]),
        ),
      ]),
    );
  }

  Widget _noWarrantyCard(ServiceModel s) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFFEF3C7), width: 2)),
      child: Row(children: [
        const Icon(Icons.pending_actions, color: Color(0xFFD97706), size: 32),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Servis Belum Selesai', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 4),
          Text('Status: ${s.status.label}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
          const SizedBox(height: 4),
          Text('Garansi ${s.warrantyDays} hari akan aktif setelah servis selesai.', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
        ])),
      ]),
    );
  }

  Widget _infoCard({required String title, required List<Widget> children}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      const Divider(height: 20),
      ...children,
    ]),
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      SizedBox(width: 100, child: Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13))),
      Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), textAlign: TextAlign.right)),
    ]),
  );

  Widget _dateBox(String label, String value, Color color) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
    ]),
  );
}

class WarrantyInfo {
  final DateTime completedAt;
  final DateTime expiryDate;
  final int remainingDays;
  final bool isActive;
  const WarrantyInfo({required this.completedAt, required this.expiryDate, required this.remainingDays, required this.isActive});
}
