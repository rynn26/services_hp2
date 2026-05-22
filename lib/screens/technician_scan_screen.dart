import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../providers/service_provider.dart';
import '../models/service_model.dart';
import '../services/session_service.dart';
import 'service_detail_screen.dart';
import 'update_service_screen.dart';

class TechnicianScanScreen extends StatefulWidget {
  const TechnicianScanScreen({super.key});

  @override
  State<TechnicianScanScreen> createState() => _TechnicianScanScreenState();
}

class _TechnicianScanScreenState extends State<TechnicianScanScreen>
    with SingleTickerProviderStateMixin {
  bool _scanned = false;
  bool _torchOn = false;
  bool _frontCamera = false;
  final _ctrl = MobileScannerController();

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  static const _yellow   = Color(0xFFF59E0B);
  static const _yellowDk = Color(0xFFD97706);

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_scanned || !mounted) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    setState(() => _scanned = true);
    _pulseCtrl.stop();

    final invoice = barcode!.rawValue!;

    // ignore: use_build_context_synchronously
    final service = await context.read<ServiceProvider>().getByInvoice(invoice);

    if (!mounted) return;

    if (service == null) {
      _showNotFoundDialog(invoice);
    } else {
      _showServiceFoundSheet(service);
    }
  }

  void _resetScan() {
    setState(() => _scanned = false);
    _pulseCtrl.repeat(reverse: true);
  }

  void _showNotFoundDialog(String invoice) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [
          Icon(Icons.search_off_rounded, color: Colors.red, size: 28),
          SizedBox(width: 8),
          Text('Tidak Ditemukan'),
        ]),
        content: Text(
          'Invoice "$invoice" tidak ditemukan dalam sistem.',
          style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
        ),
        actions: [
          ElevatedButton(
            onPressed: () { Navigator.pop(context); _resetScan(); },
            style: ElevatedButton.styleFrom(
              backgroundColor: _yellowDk,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Scan Ulang'),
          ),
        ],
      ),
    );
  }

  void _showServiceFoundSheet(ServiceModel service) {
    Color statusBg, statusTc;
    IconData statusIcon;
    switch (service.status) {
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (_) => _ServiceResultSheet(
        service: service,
        statusBg: statusBg,
        statusTc: statusTc,
        statusIcon: statusIcon,
        onScanAgain: () {
          Navigator.pop(context);
          _resetScan();
        },
        onViewDetail: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ServiceDetailScreen(service: service)),
          ).then((_) => _resetScan());
        },
        onUpdateStatus: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => UpdateServiceScreen(service: service)),
          ).then((_) => _resetScan());
        },
        onQuickStatus: (newStatus) async {
          Navigator.pop(context);
          final techName = await SessionService.getName();
          // ignore: use_build_context_synchronously
          await context.read<ServiceProvider>().updateStatus(
            service.id, newStatus, actor: techName,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 8),
                  Text('Status diubah ke: ${newStatus.label}'),
                ]),
                backgroundColor: const Color(0xFF16A34A),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
            _resetScan();
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const frameSize = 260.0;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Kamera ──────────────────────────────────────────────────────────
          MobileScanner(
            controller: _ctrl,
            onDetect: _onDetect,
          ),

          // ── Overlay gelap di sisi luar frame ──────────────────────────────
          ColorFiltered(
            colorFilter: ColorFilter.mode(Colors.black.withValues(alpha: 0.55), BlendMode.srcOut),
            child: Stack(
              children: [
                Container(decoration: const BoxDecoration(color: Colors.black, backgroundBlendMode: BlendMode.dstOut)),
                Center(
                  child: Container(
                    width: frameSize,
                    height: frameSize,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Header ──────────────────────────────────────────────────────────
          Positioned(
            top: 0, left: 0, right: 0,
            child: Container(
              padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 8, bottom: 12, left: 8, right: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.black, Colors.black.withValues(alpha: 0)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _yellowDk,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Scan Servis', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('Arahkan ke QR Code pada nota servis', style: TextStyle(color: Colors.white60, fontSize: 11)),
                      ],
                    ),
                  ),
                  // Torch
                  GestureDetector(
                    onTap: () {
                      _ctrl.toggleTorch();
                      setState(() => _torchOn = !_torchOn);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _torchOn ? _yellow : Colors.white24,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _torchOn ? Icons.flash_on : Icons.flash_off,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Flip camera
                  GestureDetector(
                    onTap: () {
                      _ctrl.switchCamera();
                      setState(() => _frontCamera = !_frontCamera);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.flip_camera_ios, color: Colors.white, size: 18),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),

          // ── Frame animasi scan ───────────────────────────────────────────────
          Center(
            child: ScaleTransition(
              scale: _scanned ? const AlwaysStoppedAnimation(1.0) : _pulseAnim,
              child: SizedBox(
                width: frameSize,
                height: frameSize,
                child: CustomPaint(
                  painter: _ScanFramePainter(
                    color: _scanned ? Colors.green : _yellow,
                    cornerLen: 28,
                    strokeWidth: 4,
                  ),
                ),
              ),
            ),
          ),

          // ── Garis scan animasi ───────────────────────────────────────────────
          if (!_scanned)
            Center(
              child: SizedBox(
                width: frameSize,
                height: frameSize,
                child: _ScanLine(color: _yellow),
              ),
            ),

          // ── Teks bawah ──────────────────────────────────────────────────────
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom + 20,
                top: 24, left: 24, right: 24,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.black.withValues(alpha: 0), Colors.black],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _scanned
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                              SizedBox(width: 10),
                              Text('Memuat data servis...', style: TextStyle(color: Colors.white, fontSize: 14)),
                            ],
                          )
                        : const Text(
                            'QR Code ditemukan di nota servis.\nPastikan kode terlihat jelas dalam frame.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                          ),
                  ),
                  const SizedBox(height: 20),
                  // Manual input button
                  OutlinedButton.icon(
                    onPressed: _showManualInputDialog,
                    icon: const Icon(Icons.keyboard_alt_outlined, color: Colors.white60, size: 16),
                    label: const Text('Input Manual', style: TextStyle(color: Colors.white60, fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white30),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showManualInputDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Input Nomor Invoice', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            hintText: 'Contoh: INV-2024-001',
            prefixIcon: const Icon(Icons.receipt_long_outlined),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
          onSubmitted: (_) => _submitManual(ctrl.text),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () { Navigator.pop(context); _submitManual(ctrl.text); },
            style: ElevatedButton.styleFrom(
              backgroundColor: _yellowDk,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Cari'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitManual(String invoice) async {
    final trimmed = invoice.trim();
    if (trimmed.isEmpty) return;

    setState(() => _scanned = true);
    final provider = context.read<ServiceProvider>();
    final service = await provider.getByInvoice(trimmed);

    if (!mounted) return;
    if (service == null) {
      _showNotFoundDialog(trimmed);
    } else {
      _showServiceFoundSheet(service);
    }
  }
}

// ─── Bottom Sheet Hasil Scan ─────────────────────────────────────────────────

class _ServiceResultSheet extends StatelessWidget {
  final ServiceModel service;
  final Color statusBg;
  final Color statusTc;
  final IconData statusIcon;
  final VoidCallback onScanAgain;
  final VoidCallback onViewDetail;
  final VoidCallback onUpdateStatus;
  final void Function(ServiceStatus) onQuickStatus;

  static const _yellow   = Color(0xFFF59E0B);
  static const _yellowDk = Color(0xFFD97706);
  static const _yellowLt = Color(0xFFFEF3C7);

  const _ServiceResultSheet({
    required this.service,
    required this.statusBg,
    required this.statusTc,
    required this.statusIcon,
    required this.onScanAgain,
    required this.onViewDetail,
    required this.onUpdateStatus,
    required this.onQuickStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 4),
            width: 40, height: 4,
            decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2)),
          ),

          // ── Info servis ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Badge ditemukan
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(20)),
                    child: const Row(children: [
                      Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 14),
                      SizedBox(width: 4),
                      Text('Servis Ditemukan', style: TextStyle(color: Color(0xFF16A34A), fontSize: 12, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      Icon(statusIcon, size: 12, color: statusTc),
                      const SizedBox(width: 4),
                      Text(service.status.label, style: TextStyle(color: statusTc, fontSize: 11, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 16),

                // Perangkat & invoice
                Text(
                  '${service.deviceBrand} ${service.deviceType}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 4),
                Text(
                  service.invoiceNumber,
                  style: const TextStyle(fontSize: 14, color: _yellowDk, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),

                // Info grid
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(children: [
                    Expanded(child: _infoCell('Customer', service.customerName, Icons.person_outline)),
                    Container(width: 1, height: 40, color: const Color(0xFFE2E8F0)),
                    Expanded(child: _infoCell('Teknisi', service.technicianName ?? '-', Icons.engineering_outlined)),
                  ]),
                ),
                const SizedBox(height: 10),

                // Keluhan
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _yellowLt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _yellow.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 16, color: _yellowDk),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          service.complaint,
                          style: const TextStyle(fontSize: 13, color: Color(0xFF92400E)),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Quick status buttons ──────────────────────────────────
                const Text('Ubah Status Cepat:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                const SizedBox(height: 8),
                _QuickStatusRow(currentStatus: service.status, onTap: onQuickStatus),
                const SizedBox(height: 16),

                // ── Aksi utama ────────────────────────────────────────────
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onScanAgain,
                      icon: const Icon(Icons.qr_code_scanner, size: 16),
                      label: const Text('Scan Lagi'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF475569),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onUpdateStatus,
                      icon: const Icon(Icons.edit_note, size: 16),
                      label: const Text('Update'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _yellowDk,
                        side: const BorderSide(color: _yellow),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onViewDetail,
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: const Text('Detail'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _yellowDk,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
        ],
      ),
    );
  }

  Widget _infoCell(String label, String value, IconData icon) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 12, color: const Color(0xFF94A3B8)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
      ]),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)), overflow: TextOverflow.ellipsis),
    ]),
  );
}

// ─── Quick Status Row ─────────────────────────────────────────────────────────

class _QuickStatusRow extends StatelessWidget {
  final ServiceStatus currentStatus;
  final void Function(ServiceStatus) onTap;

  const _QuickStatusRow({required this.currentStatus, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final statuses = [
      (ServiceStatus.menungguPengecekan, Icons.hourglass_empty, const Color(0xFFD97706), const Color(0xFFFEF3C7)),
      (ServiceStatus.sedangDiperbaiki,   Icons.build,           const Color(0xFF2563EB), const Color(0xFFDBEAFE)),
      (ServiceStatus.menungguSparepart,  Icons.inventory,       const Color(0xFFDC2626), const Color(0xFFFEE2E2)),
      (ServiceStatus.selesai,            Icons.done_all,        const Color(0xFF16A34A), const Color(0xFFDCFCE7)),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: statuses.map((s) {
          final (status, icon, tc, bg) = s;
          final isActive = currentStatus == status;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: isActive ? null : () => onTap(status),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isActive ? tc : bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isActive ? tc : tc.withValues(alpha: 0.2), width: isActive ? 2 : 1),
                ),
                child: Row(children: [
                  Icon(icon, size: 14, color: isActive ? Colors.white : tc),
                  const SizedBox(width: 6),
                  Text(
                    status.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isActive ? Colors.white : tc,
                    ),
                  ),
                  if (isActive) ...[ const SizedBox(width: 4), const Icon(Icons.check, size: 12, color: Colors.white) ],
                ]),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Scan Frame Painter ───────────────────────────────────────────────────────

class _ScanFramePainter extends CustomPainter {
  final Color color;
  final double cornerLen;
  final double strokeWidth;

  const _ScanFramePainter({required this.color, required this.cornerLen, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;
    final l = cornerLen;

    // Top-left
    canvas.drawLine(Offset(0, l), const Offset(0, 0), paint);
    canvas.drawLine(const Offset(0, 0), Offset(l, 0), paint);
    // Top-right
    canvas.drawLine(Offset(w - l, 0), Offset(w, 0), paint);
    canvas.drawLine(Offset(w, 0), Offset(w, l), paint);
    // Bottom-left
    canvas.drawLine(Offset(0, h - l), Offset(0, h), paint);
    canvas.drawLine(Offset(0, h), Offset(l, h), paint);
    // Bottom-right
    canvas.drawLine(Offset(w, h - l), Offset(w, h), paint);
    canvas.drawLine(Offset(w, h), Offset(w - l, h), paint);
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter old) => old.color != color;
}

// ─── Scan Line Animation ──────────────────────────────────────────────────────

class _ScanLine extends StatefulWidget {
  final Color color;
  const _ScanLine({required this.color});

  @override
  State<_ScanLine> createState() => _ScanLineState();
}

class _ScanLineState extends State<_ScanLine> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
    _anim = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) => CustomPaint(
        painter: _ScanLinePainter(progress: _anim.value, color: widget.color),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _ScanLinePainter extends CustomPainter {
  final double progress;
  final Color color;
  const _ScanLinePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * progress;
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [color.withValues(alpha: 0), color, color.withValues(alpha: 0)],
        stops: const [0, 0.5, 1],
      ).createShader(Rect.fromLTWH(0, y - 1, size.width, 2))
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
  }

  @override
  bool shouldRepaint(covariant _ScanLinePainter old) => old.progress != progress;
}
