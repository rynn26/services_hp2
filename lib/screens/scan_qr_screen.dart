import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../providers/service_provider.dart';
import 'service_detail_screen.dart';

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});
  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  bool _scanned = false;
  final _ctrl = MobileScannerController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_scanned || !mounted) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    setState(() => _scanned = true);
    final invoice = barcode!.rawValue!;

    // ignore: use_build_context_synchronously
    final service = await context.read<ServiceProvider>().getByInvoice(invoice);

    if (!mounted) return;

    if (service == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invoice "$invoice" tidak ditemukan.'), backgroundColor: Colors.red),
      );
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _scanned = false);
      });
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ServiceDetailScreen(service: service)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Scan QR Nota', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on, color: Colors.white),
            onPressed: () => _ctrl.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.flip_camera_ios, color: Colors.white),
            onPressed: () => _ctrl.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _ctrl, onDetect: _onDetect),
          // Overlay scan guide
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.amber, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          // Corner decorators
          ..._buildCorners(),
          Positioned(
            bottom: 80,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Icon(Icons.qr_code_scanner, color: _scanned ? Colors.green : Colors.white54, size: 32),
                const SizedBox(height: 12),
                Text(
                  _scanned ? 'Memuat data...' : 'Arahkan kamera ke QR Code pada nota servis',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _scanned ? Colors.green : Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCorners() {
    const size = 260.0;
    const len  = 24.0;
    const thick = 4.0;
    const color = Colors.amber;
    final cx = (1.0 - size / MediaQuery.of(context).size.width) / 2 * MediaQuery.of(context).size.width;
    final cy = (MediaQuery.of(context).size.height - size) / 2;
    final corners = <Widget>[];
    for (final (dx, dy) in [(0.0, 0.0), (size - len, 0.0), (0.0, size - len), (size - len, size - len)]) {
      corners.add(Positioned(
        left: cx + dx,
        top: cy + dy,
        child: SizedBox(
          width: len, height: len,
          child: CustomPaint(painter: _CornerPainter(dx == 0, dy == 0, color, thick)),
        ),
      ));
    }
    return corners;
  }
}

class _CornerPainter extends CustomPainter {
  final bool isLeft, isTop;
  final Color color;
  final double thick;
  const _CornerPainter(this.isLeft, this.isTop, this.color, this.thick);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..strokeWidth = thick..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final x = isLeft ? 0.0 : size.width;
    final y = isTop ? 0.0 : size.height;
    final dx = isLeft ? size.width : -size.width;
    final dy = isTop ? size.height : -size.height;
    canvas.drawLine(Offset(x, y), Offset(x + dx, y), paint);
    canvas.drawLine(Offset(x, y), Offset(x, y + dy), paint);
  }

  @override
  bool shouldRepaint(_) => false;
}
