import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import '../models/service_model.dart';
import '../models/service_spare_part_model.dart';
import '../providers/service_provider.dart';
import '../services/database_service.dart';
import '../services/whatsapp_service.dart';
import '../services/print_service.dart';
import '../models/service_log_model.dart';
import 'update_service_screen.dart';
import 'warranty_screen.dart';
import '../widgets/bluetooth_printer_dialog.dart';
import '../services/wib_time_helper.dart';

class ServiceDetailScreen extends StatefulWidget {
  final ServiceModel service;
  const ServiceDetailScreen({super.key, required this.service});

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  List<ServiceLogModel> _logs = [];
  List<ServiceSparePartModel> _usedParts = [];
  late ServiceModel _service;
  bool _isUpdating = false;
  bool _isLoadingParts = true;

  @override
  void initState() {
    super.initState();
    _service = widget.service;
    _loadLogs();
    // Gunakan addPostFrameCallback agar context.read aman dipanggil
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadParts());
  }

  Future<void> _loadParts() async {
    if (!mounted) return;
    final parts = await context.read<ServiceProvider>().getUsedParts(_service.id);
    if (mounted) {
      setState(() {
        _usedParts = parts;
        _isLoadingParts = false;
      });
    }
  }

  Future<void> _loadLogs() async {
    final logs = await DatabaseService.instance.getLogsForService(_service.id);
    if (mounted) setState(() => _logs = logs);
  }

  Future<void> _updateStatus(ServiceStatus newStatus) async {
    setState(() => _isUpdating = true);
    await context.read<ServiceProvider>().updateStatus(_service.id, newStatus);
    final updated = await DatabaseService.instance.getServiceByInvoice(_service.invoiceNumber);
    if (updated != null && mounted) {
      setState(() { _service = updated; _isUpdating = false; });
      _loadLogs();

      // Kirim WA otomatis saat selesai
      if (newStatus == ServiceStatus.selesai) {
        _askSendWhatsapp();
      }
    } else {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  void _askSendWhatsapp() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(children: [Icon(Icons.chat_bubble_outline, color: Color(0xFF25D366)), SizedBox(width: 8), Text('Kirim Notif WA?')]),
        content: Text('Kirim notifikasi WhatsApp ke ${_service.customerName} bahwa HP-nya sudah selesai?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Nanti')),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              WhatsappService.notifikasiSelesai(
                phone: _service.customerPhone,
                customerName: _service.customerName,
                deviceBrand: _service.deviceBrand,
                deviceType: _service.deviceType,
                invoiceNumber: _service.invoiceNumber,
                finalCost: NumberFormat('#,###', 'id').format(_service.finalCost ?? _service.estimatedCost),
              );
            },
            icon: const Icon(Icons.send),
            label: const Text('Kirim WA'),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366), foregroundColor: Colors.white),
          ),
        ],
      ),
    );
  }

  void _showCancelDialog() {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFF991B1B)),
            SizedBox(width: 8),
            Text('Batalkan Servis?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Apakah Anda yakin ingin membatalkan servis ini? Tindakan ini akan dicatat dalam riwayat.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonCtrl,
              decoration: InputDecoration(
                labelText: 'Alasan Pembatalan (Opsional)',
                labelStyle: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                hintText: 'Contoh: Pelanggan tidak setuju biaya',
                hintStyle: const TextStyle(fontSize: 12, color: Color(0xFFCBD5E1)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isUpdating = true);
              final reason = reasonCtrl.text.trim();
              await context.read<ServiceProvider>().updateStatus(_service.id, ServiceStatus.dibatalkan);
              if (reason.isNotEmpty) {
                await DatabaseService.instance.addLog(_service.id, 'admin', 'Alasan pembatalan: $reason');
              }
              final updated = await DatabaseService.instance.getServiceByInvoice(_service.invoiceNumber);
              if (updated != null && mounted) {
                setState(() {
                  _service = updated;
                  _isUpdating = false;
                });
                _loadLogs();
              } else {
                if (mounted) setState(() => _isUpdating = false);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF991B1B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    ).then((_) => reasonCtrl.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final currencyFmt = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)), onPressed: () => Navigator.pop(context)),
        title: const Text('Detail Servis', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.print_rounded, color: Color(0xFF16A34A)),
            tooltip: 'Cetak Nota Thermal',
            onPressed: () => showBluetoothPrinterDialog(context, _service),
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Color(0xFF64748B)),
            tooltip: 'Share / Print Nota PDF',
            onPressed: () => PrintService.shareNota(_service),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: Color(0xFF2563EB)),
            tooltip: 'Update Servis',
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => UpdateServiceScreen(service: _service)));
              // Reload setelah kembali
              final updated = await DatabaseService.instance.getServiceByInvoice(_service.invoiceNumber);
              if (updated != null && mounted) {
                setState(() => _service = updated);
                _loadLogs();
                _loadParts();
              }
            },
          ),
          PopupMenuButton<ServiceStatus>(
            icon: _isUpdating ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.more_vert, color: Color(0xFF1E293B)),
            onSelected: _updateStatus,
            itemBuilder: (_) => ServiceStatus.values.map((s) => PopupMenuItem(value: s, child: Row(children: [_statusDot(s), const SizedBox(width: 8), Text(s.label)]))).toList(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ──────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1E293B), Color(0xFF0F172A)]), borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_service.invoiceNumber, style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 4),
                          Text('${_service.deviceBrand} ${_service.deviceType}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          _statusBadge(_service.status),
                        ]),
                      ),
                      const SizedBox(width: 16),
                      GestureDetector(
                        onTap: () => _showQrDialog(),
                        child: Container(padding: const EdgeInsets.all(4), color: Colors.white, child: QrImageView(data: _service.invoiceNumber, version: QrVersions.auto, size: 80)),
                      ),
                    ],
                  ),
                  const Divider(color: Color(0xFF334155), height: 32),
                  Row(children: [
                    Expanded(child: _headerInfo('Customer', _service.customerName)),
                    Expanded(child: _headerInfo('No. WA', _service.customerPhone)),
                    Expanded(child: _headerInfo('Teknisi', _service.technicianName ?? '-')),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ─── Keluhan ──────────────────────────────────────────────────────
            _section('Keluhan & Kondisi', [
              _infoRow('Keluhan', _service.complaint),
              const Divider(height: 24),
              _infoRow('Kondisi Fisik', _service.physicalCondition),
              if (_service.notes != null && _service.notes!.isNotEmpty) ...[
                const Divider(height: 24),
                _infoRow('Catatan Teknisi', _service.notes!),
              ],
            ]),
            const SizedBox(height: 16),

            // ─── Foto Dokumentasi ─────────────────────────────────────────────
            if (_service.photoBefore != null || _service.photoAfter != null) ...[
              _section('Foto Dokumentasi', [
                if (_service.photoBefore != null) ...[
                  const Text('Foto Sebelum', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      _service.photoBefore!,
                      width: double.infinity, height: 180, fit: BoxFit.cover,
                      loadingBuilder: (_, child, p) => p == null ? child
                          : Container(height: 180, color: const Color(0xFFF1F5F9), child: const Center(child: CircularProgressIndicator())),
                      errorBuilder: (_, __, ___) => Container(height: 100, color: const Color(0xFFF1F5F9),
                          child: const Center(child: Icon(Icons.broken_image_outlined, color: Color(0xFFCBD5E1), size: 40))),
                    ),
                  ),
                ],
                if (_service.photoBefore != null && _service.photoAfter != null) const Divider(height: 24),
                if (_service.photoAfter != null) ...[
                  const Text('Foto Sesudah', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      _service.photoAfter!,
                      width: double.infinity, height: 180, fit: BoxFit.cover,
                      loadingBuilder: (_, child, p) => p == null ? child
                          : Container(height: 180, color: const Color(0xFFF1F5F9), child: const Center(child: CircularProgressIndicator())),
                      errorBuilder: (_, __, ___) => Container(height: 100, color: const Color(0xFFF1F5F9),
                          child: const Center(child: Icon(Icons.broken_image_outlined, color: Color(0xFFCBD5E1), size: 40))),
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: 16),
            ],

            // ─── Sparepart ───────────────────────────────────────────────────
            _section('Sparepart Digunakan', [
              if (_isLoadingParts)
                const Center(child: CircularProgressIndicator())
              else if (_usedParts.isEmpty)
                const Text('Tidak ada sparepart yang digunakan.', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12))
              else
                ..._usedParts.map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      Icon(
                        p.type == 'dalam' ? Icons.inventory_2 : Icons.shopping_cart,
                        size: 14,
                        color: p.type == 'dalam' ? const Color(0xFF2563EB) : const Color(0xFFD97706),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(p.partName, style: const TextStyle(fontSize: 14))),
                      Text('${p.qty}x', style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 12),
                      Text(currencyFmt.format(p.totalPrice), style: const TextStyle(color: Color(0xFF1E293B))),
                    ],
                  ),
                )),
            ]),
            const SizedBox(height: 16),

            // ─── Biaya ───────────────────────────────────────────────────────
            _section('Biaya', [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Estimasi', style: TextStyle(color: Color(0xFF64748B))),
                Text(currencyFmt.format(_service.estimatedCost), style: const TextStyle(fontWeight: FontWeight.bold)),
              ]),
              if (_service.downPayment > 0) ...[
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Uang Muka / DP', style: TextStyle(color: Color(0xFF64748B))),
                  Text(currencyFmt.format(_service.downPayment), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFD97706))),
                ]),
              ],
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Biaya Final', style: TextStyle(color: Color(0xFF64748B))),
                Text(
                  _service.finalCost != null ? currencyFmt.format(_service.finalCost) : 'Belum ditentukan',
                  style: TextStyle(fontWeight: FontWeight.bold, color: _service.finalCost != null ? const Color(0xFF16A34A) : const Color(0xFF94A3B8)),
                ),
              ]),
              if (_service.downPayment > 0) ...[
                const Divider(height: 16),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const Text('Sisa Pembayaran', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                  Text(
                    currencyFmt.format(
                      ((_service.finalCost ?? _service.estimatedCost) - _service.downPayment).clamp(0.0, double.infinity)
                    ),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2563EB), fontSize: 16),
                  ),
                ]),
              ],
            ]),
            const SizedBox(height: 20),

            // ─── Quick Actions ────────────────────────────────────────────────
            if (_service.status != ServiceStatus.sudahDiambil) ...[
              Row(children: [
                if (_service.status == ServiceStatus.selesai)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _updateStatus(ServiceStatus.sudahDiambil),
                      icon: const Icon(Icons.check_circle),
                      label: const Text('Sudah Diambil'),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  ),
                if (_service.status != ServiceStatus.selesai && _service.status != ServiceStatus.dibatalkan)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _updateStatus(ServiceStatus.selesai),
                      icon: const Icon(Icons.done_all),
                      label: const Text('Servis Selesai'),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  ),
                const SizedBox(width: 12),
                if (_service.status != ServiceStatus.dibatalkan)
                  OutlinedButton.icon(
                    onPressed: () => WhatsappService.notifikasiSiapDiambil(
                      phone: _service.customerPhone,
                      customerName: _service.customerName,
                      deviceBrand: _service.deviceBrand,
                      deviceType: _service.deviceType,
                      invoiceNumber: _service.invoiceNumber,
                    ),
                    icon: const Icon(Icons.chat, color: Color(0xFF25D366)),
                    label: const Text('WA', style: TextStyle(color: Color(0xFF25D366))),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF25D366)), padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  ),
              ]),
              const SizedBox(height: 10),
              // Tombol Batalkan — hanya muncul jika belum dibatalkan
              if (_service.status != ServiceStatus.dibatalkan)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _showCancelDialog,
                    icon: const Icon(Icons.cancel_outlined, color: Color(0xFF991B1B), size: 18),
                    label: const Text('Batalkan Servis', style: TextStyle(color: Color(0xFF991B1B))),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF991B1B)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
            ],

            // ─── Timeline ─────────────────────────────────────────────────────
            const Text('Timeline Aktivitas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (_logs.isEmpty)
              const Center(child: Text('Belum ada aktivitas.', style: TextStyle(color: Color(0xFF94A3B8))))
            else
              ...List.generate(_logs.length, (i) => _timelineItem(_logs[i], i == _logs.length - 1)),

            // ─── Informasi Waktu ─────────────────────────────────────────────
            const SizedBox(height: 16),
            _section('Informasi Waktu', [
              _infoRow('Diterima', _formatDate(_service.createdAt)),
              if (_service.estimatedCompletionAt != null) ...[const Divider(height: 16), _infoRow('Estimasi Selesai', _formatDate(_service.estimatedCompletionAt!))],
              if (_service.completedAt != null) ...[const Divider(height: 16), _infoRow('Selesai', _formatDate(_service.completedAt!))],
              if (_service.pickedUpAt != null) ...[const Divider(height: 16), _infoRow('Diambil', _formatDate(_service.pickedUpAt!))],
            ]),
            const SizedBox(height: 16),

            // ─── Garansi ─────────────────────────────────────────────────────
            _section('Garansi Servis', [
              Row(children: [
                Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.verified_user, color: Color(0xFF16A34A), size: 18)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Garansi ${_service.warrantyDays} Hari', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(_service.completedAt != null ? 'Aktif sejak selesai diperbaiki' : 'Aktif setelah servis selesai', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                ])),
                ElevatedButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WarrantyScreen())),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1D4ED8), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                  child: const Text('Cek', style: TextStyle(fontSize: 12)),
                ),
              ]),
            ]),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _showQrDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(_service.invoiceNumber, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          QrImageView(data: _service.invoiceNumber, version: QrVersions.auto, size: 200),
          const SizedBox(height: 8),
          const Text('Scan QR ini untuk melihat status servis', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
      ),
    );
  }

  Widget _statusDot(ServiceStatus s) {
    final colors = {
      ServiceStatus.menungguPengecekan: const Color(0xFFD97706),
      ServiceStatus.sedangDiperbaiki: const Color(0xFF2563EB),
      ServiceStatus.menungguSparepart: const Color(0xFFDC2626),
      ServiceStatus.selesai: const Color(0xFF16A34A),
      ServiceStatus.sudahDiambil: const Color(0xFF475569),
      ServiceStatus.dibatalkan: const Color(0xFF991B1B),
    };
    return Container(width: 8, height: 8, decoration: BoxDecoration(color: colors[s], shape: BoxShape.circle));
  }

  Widget _statusBadge(ServiceStatus status) {
    Color bg, tc;
    switch (status) {
      case ServiceStatus.menungguPengecekan: bg = const Color(0xFFFEF3C7); tc = const Color(0xFFD97706); break;
      case ServiceStatus.sedangDiperbaiki:   bg = const Color(0xFFDBEAFE); tc = const Color(0xFF2563EB); break;
      case ServiceStatus.menungguSparepart:  bg = const Color(0xFFFEE2E2); tc = const Color(0xFFDC2626); break;
      case ServiceStatus.selesai:            bg = const Color(0xFFDCFCE7); tc = const Color(0xFF16A34A); break;
      case ServiceStatus.sudahDiambil:       bg = const Color(0xFFF1F5F9); tc = const Color(0xFF475569); break;
      case ServiceStatus.dibatalkan:         bg = const Color(0xFFFEE2E2); tc = const Color(0xFF991B1B); break;
    }
    return Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)), child: Text(status.label, style: TextStyle(color: tc, fontWeight: FontWeight.bold, fontSize: 12)));
  }

  Widget _headerInfo(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
    const SizedBox(height: 4),
    Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis),
  ]);

  Widget _section(String title, List<Widget> children) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)),
  ]);

  Widget _infoRow(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
    const SizedBox(height: 4),
    Text(value, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
  ]);

  Widget _timelineItem(ServiceLogModel log, bool isLast) {
    return IntrinsicHeight(
      child: Row(
        children: [
          Column(children: [
            Container(width: 24, height: 24, decoration: const BoxDecoration(color: Color(0xFF2563EB), shape: BoxShape.circle), child: const Icon(Icons.check, size: 14, color: Colors.white)),
            if (!isLast) Expanded(child: Container(width: 2, color: const Color(0xFFE2E8F0))),
          ]),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(log.action, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                Text('${log.actor} • ${_formatDate(log.createdAt)}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try { return DateFormat('dd MMM yyyy, HH:mm', 'id').format(WibTimeHelper.parseToLocal(iso)); } catch (_) { return iso; }
  }
}
