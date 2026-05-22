import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/service_model.dart';
import '../services/bluetooth_print_service.dart';
import '../services/native_bt_print.dart';

/// Dialog pilih printer Bluetooth + ukuran kertas → cetak nota servis
Future<void> showBluetoothPrinterDialog(
  BuildContext context,
  ServiceModel service,
) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BluetoothPrinterSheet(service: service),
  );
}

// ─── Enum State ─────────────────────────────────────────────────────────────

enum _PrintState { idle, scanning, connecting, printing, success, error }

// ─── Sheet Widget ────────────────────────────────────────────────────────────

class _BluetoothPrinterSheet extends StatefulWidget {
  final ServiceModel service;
  const _BluetoothPrinterSheet({required this.service});

  @override
  State<_BluetoothPrinterSheet> createState() => _BluetoothPrinterSheetState();
}

class _BluetoothPrinterSheetState extends State<_BluetoothPrinterSheet>
    with TickerProviderStateMixin {
  static const _prefKeyDevice = 'bt_printer_address';
  static const _prefKeyPaper  = 'bt_printer_paper_mm';

  List<BluetoothInfo> _devices = [];
  BluetoothInfo? _selected;
  int _paperMm = 58;
  _PrintState _state = _PrintState.idle;
  String? _errorMsg;
  String _statusMsg = '';

  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _init();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  // ─── Init ─────────────────────────────────────────────────────────────────

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedAddress = prefs.getString(_prefKeyDevice);
    _paperMm = prefs.getInt(_prefKeyPaper) ?? 58;
    if (mounted) setState(() {});

    final ok = await _requestPermissions();
    if (!ok) return;

    // Cek Bluetooth ON/OFF
    final btEnabled = await PrintBluetoothThermal.bluetoothEnabled;
    if (!btEnabled) {
      if (mounted) {
        setState(() {
          _errorMsg = 'Bluetooth mati.\nAktifkan Bluetooth di HP Anda lalu tekan Refresh.';
        });
      }
      return;
    }
    // Pastikan tidak ada koneksi native yang tertinggal
    await NativeBtPrint.disconnect();

    await _scan(savedAddress: savedAddress);
  }

  Future<bool> _requestPermissions() async {
    if (!Platform.isAndroid) return true;
    final statuses = await [
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
    ].request();

    final denied = statuses.values.any((s) => s.isDenied || s.isPermanentlyDenied);
    if (denied && mounted) {
      setState(() {
        _errorMsg = 'Izin Bluetooth diperlukan.\nBuka Pengaturan → Izin Aplikasi.';
      });
      return false;
    }
    return true;
  }

  // ─── Scan ─────────────────────────────────────────────────────────────────

  Future<void> _scan({String? savedAddress}) async {
    setState(() {
      _state = _PrintState.scanning;
      _errorMsg = null;
      _statusMsg = 'Mencari printer...';
    });

    try {
      // Cek BT aktif
      final btEnabled = await PrintBluetoothThermal.bluetoothEnabled;
      if (!btEnabled) {
        setState(() {
          _state = _PrintState.idle;
          _errorMsg = 'Bluetooth mati.\nAktifkan Bluetooth lalu tekan Refresh.';
          _statusMsg = '';
        });
        return;
      }

      final paired = await PrintBluetoothThermal.pairedBluetooths;
      if (mounted) {
        setState(() {
          _devices = paired;
          _state = _PrintState.idle;
          _statusMsg = paired.isEmpty
              ? 'Tidak ada printer ditemukan'
              : '${paired.length} perangkat ditemukan';

          // Auto-pilih printer terakhir jika masih ada
          if (savedAddress != null) {
            _selected = paired.cast<BluetoothInfo?>().firstWhere(
              (d) => d?.macAdress == savedAddress,
              orElse: () => null,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _state = _PrintState.idle;
          _errorMsg = 'Gagal scan Bluetooth: $e';
          _statusMsg = '';
        });
      }
    }
  }

  // ─── Test Koneksi ─────────────────────────────────────────────────────────

  Future<void> _testConnection() async {
    if (_selected == null) return;
    setState(() {
      _state = _PrintState.connecting;
      _errorMsg = null;
      _statusMsg = 'Menghubungkan ke ${_selected!.name}...';
    });

    try {
      await NativeBtPrint.disconnect();
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) setState(() => _statusMsg = 'Membuka koneksi...');
      final connected = await NativeBtPrint.connect(_selected!.macAdress);
      await NativeBtPrint.disconnect();

      if (mounted) {
        setState(() {
          _state = _PrintState.idle;
          if (connected) {
            _statusMsg = '✅ Printer terkoneksi! Siap cetak.';
            _errorMsg = null;
          } else {
            _errorMsg = 'Koneksi gagal.\nPastikan printer MENYALA & sudah di-PAIR\ndi Pengaturan HP → Bluetooth.';
            _statusMsg = '';
          }
        });
      }
    } catch (e) {
      await NativeBtPrint.disconnect();
      if (mounted) {
        setState(() {
          _state = _PrintState.idle;
          _errorMsg = 'Error: $e';
          _statusMsg = '';
        });
      }
    }
  }

  // ─── Print ────────────────────────────────────────────────────────────────

  Future<void> _print() async {
    if (_selected == null) return;
    setState(() {
      _state = _PrintState.printing;
      _errorMsg = null;
      _statusMsg = 'Menyiapkan data nota...';
    });

    try {
      // Simpan preferensi
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyDevice, _selected!.macAdress);
      await prefs.setInt(_prefKeyPaper, _paperMm);

      // STEP 1: Build ESC/POS bytes DULU (sebelum buka socket BT)
      final bytes = await BluetoothPrintService.buildNotaBytes(
        widget.service,
        paperMm: _paperMm,
      );

      // STEP 2: Pastikan tidak ada koneksi lama
      if (mounted) setState(() => _statusMsg = 'Memutus koneksi lama...');
      await NativeBtPrint.disconnect();
      await Future.delayed(const Duration(milliseconds: 800));

      // STEP 3: Koneksi via native Android channel (Insecure RFCOMM)
      bool connected = false;
      for (int attempt = 1; attempt <= 3; attempt++) {
        if (mounted) setState(() => _statusMsg = 'Menghubungkan... ($attempt/3)');
        connected = await NativeBtPrint.connect(_selected!.macAdress);
        if (connected) break;
        await Future.delayed(Duration(milliseconds: 1000 * attempt));
      }

      if (!connected) {
        throw Exception(
          'Printer tidak merespons setelah 3x percobaan.\n'
          'Pastikan printer MENYALA & sudah di-PAIR\n'
          'di Pengaturan HP → Bluetooth.',
        );
      }

      // STEP 4: Kirim semua bytes sekaligus via native channel
      // Chunking & flush dilakukan di Kotlin — lebih reliable dari Dart
      if (mounted) setState(() => _statusMsg = 'Mengirim data cetak...');
      await Future.delayed(const Duration(milliseconds: 500)); // warmup singkat

      final ok = await NativeBtPrint.printBytes(bytes);
      if (!ok) {
        throw Exception(
          'Gagal mengirim data ke printer.\n'
          'Coba matikan & nyalakan ulang printer,\n'
          'lalu cetak ulang.',
        );
      }

      // STEP 5: Tunggu printer selesai cetak, lalu putus koneksi
      if (mounted) setState(() => _statusMsg = 'Mencetak...');
      await Future.delayed(const Duration(milliseconds: 3000));
      await NativeBtPrint.disconnect();

      if (mounted) {
        setState(() {
          _state = _PrintState.success;
          _statusMsg = 'Nota berhasil dicetak!';
        });
        await Future.delayed(const Duration(milliseconds: 1500));
        if (mounted) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Nota berhasil dicetak!'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      await NativeBtPrint.disconnect();
      if (mounted) {
        setState(() {
          _state = _PrintState.error;
          _errorMsg = e.toString().replaceAll('Exception: ', '');
          _statusMsg = '';
        });
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) setState(() => _state = _PrintState.idle);
      }
    }
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  bool get _isBusy =>
      _state == _PrintState.scanning ||
      _state == _PrintState.connecting ||
      _state == _PrintState.printing;

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20, 12, 20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),

            // ── Title ──
            _buildTitle(),
            const SizedBox(height: 20),

            // ── Status Bar ──
            if (_isBusy || _statusMsg.isNotEmpty) ...[
              _buildStatusBar(),
              const SizedBox(height: 12),
            ],

            // ── Error ──
            if (_errorMsg != null) ...[
              _buildErrorBox(),
              const SizedBox(height: 12),
            ],

            // ── Ukuran Kertas ──
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Ukuran Kertas',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xFF374151),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              _paperCard(58),
              const SizedBox(width: 12),
              _paperCard(80),
            ]),
            const SizedBox(height: 16),

            // ── Daftar Printer ──
            _buildPrinterHeader(),
            const SizedBox(height: 8),
            _buildPrinterList(),
            const SizedBox(height: 16),

            // ── Tombol Aksi ──
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildTitle() {
    return Row(children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1E293B), Color(0xFF334155)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.print_rounded, color: Colors.white, size: 22),
      ),
      const SizedBox(width: 12),
      const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          'Cetak Nota Thermal',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        Text(
          'Semua printer thermal Bluetooth (SPP)',
          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
      ]),
    ]);
  }

  Widget _buildStatusBar() {
    final Color bgColor;
    final Color textColor;
    final Widget icon;

    if (_state == _PrintState.success) {
      bgColor   = const Color(0xFFDCFCE7);
      textColor = const Color(0xFF16A34A);
      icon = const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 16);
    } else {
      bgColor   = const Color(0xFFEFF6FF);
      textColor = const Color(0xFF2563EB);
      icon = SizedBox(
        width: 16, height: 16,
        child: AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (_, __) => Opacity(
            opacity: 0.5 + _pulseCtrl.value * 0.5,
            child: const CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2563EB)),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        icon,
        const SizedBox(width: 10),
        Expanded(child: Text(_statusMsg, style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w600))),
      ]),
    );
  }

  Widget _buildErrorBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.error_rounded, color: Color(0xFFDC2626), size: 18),
          const SizedBox(width: 8),
          const Text('Gagal', style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold, fontSize: 13)),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => _errorMsg = null),
            child: const Icon(Icons.close, size: 18, color: Color(0xFFDC2626)),
          ),
        ]),
        const SizedBox(height: 6),
        Text(_errorMsg!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12), maxLines: 5),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: openAppSettings,
              icon: const Icon(Icons.settings, size: 14),
              label: const Text('Izin Bluetooth', style: TextStyle(fontSize: 11)),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                side: const BorderSide(color: Color(0xFFDC2626)),
                padding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _isBusy ? null : () => _scan(),
              icon: const Icon(Icons.refresh, size: 14),
              label: const Text('Coba Lagi', style: TextStyle(fontSize: 11)),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF2563EB),
                side: const BorderSide(color: Color(0xFF2563EB)),
                padding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _buildPrinterHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Pilih Printer Bluetooth',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF374151)),
        ),
        TextButton.icon(
          onPressed: _isBusy ? null : () => _scan(),
          icon: _state == _PrintState.scanning
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.refresh_rounded, size: 16),
          label: Text(_state == _PrintState.scanning ? 'Mencari...' : 'Refresh'),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF2563EB),
            textStyle: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildPrinterList() {
    if (_state == _PrintState.scanning) {
      return _shimmerList();
    }
    if (_devices.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Column(children: [
          Icon(Icons.bluetooth_disabled_rounded, color: Color(0xFF94A3B8), size: 36),
          SizedBox(height: 10),
          Text(
            'Tidak ada printer ditemukan',
            style: TextStyle(color: Color(0xFF475569), fontWeight: FontWeight.w600, fontSize: 14),
          ),
          SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'Pastikan printer sudah di-PAIR di:\nPengaturan HP → Bluetooth → Pair Device',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
            ),
          ),
        ]),
      );
    }
    return Column(
      children: _devices.map(_printerTile).toList(),
    );
  }

  Widget _shimmerList() {
    return Column(
      children: List.generate(2, (i) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        height: 64,
        decoration: BoxDecoration(
          color: const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(12),
        ),
      )),
    );
  }

  Widget _buildActionButtons() {
    final bool canPrint = _selected != null && !_isBusy;
    final bool canTest  = _selected != null && !_isBusy;

    return Column(children: [
      // Tombol Test Koneksi (tampil hanya jika ada printer dipilih)
      if (_selected != null) ...[
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: canTest ? _testConnection : null,
            icon: _state == _PrintState.connecting
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.bluetooth_searching_rounded, size: 18),
            label: Text(
              _state == _PrintState.connecting ? 'Menghubungkan...' : 'Test Koneksi Printer',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF2563EB),
              side: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        const SizedBox(height: 10),
      ],

      // Tombol Cetak
      SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          onPressed: canPrint ? _print : null,
          icon: _state == _PrintState.printing
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.print_rounded),
          label: Text(
            _state == _PrintState.printing
                ? _statusMsg.isNotEmpty ? _statusMsg : 'Mencetak...'
                : _selected == null
                    ? 'Pilih Printer Terlebih Dahulu'
                    : 'Cetak Nota ${_paperMm}mm',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F172A),
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFFCBD5E1),
            disabledForegroundColor: const Color(0xFF94A3B8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 2,
          ),
        ),
      ),
    ]);
  }

  Widget _paperCard(int mm) {
    final isSelected = _paperMm == mm;
    return Expanded(
      child: GestureDetector(
        onTap: _isBusy ? null : () => setState(() => _paperMm = mm),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF0F172A) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
              width: 2,
            ),
            boxShadow: isSelected
                ? [const BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2))]
                : [],
          ),
          child: Column(children: [
            Icon(Icons.receipt_long_rounded, color: isSelected ? Colors.white : const Color(0xFF64748B), size: 24),
            const SizedBox(height: 4),
            Text('${mm}mm', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isSelected ? Colors.white : const Color(0xFF1E293B))),
            Text(mm == 58 ? 'Standar' : 'Lebar', style: TextStyle(fontSize: 10, color: isSelected ? Colors.white70 : const Color(0xFF94A3B8))),
          ]),
        ),
      ),
    );
  }

  Widget _printerTile(BluetoothInfo device) {
    final isSelected = _selected?.macAdress == device.macAdress;
    return GestureDetector(
      onTap: _isBusy ? null : () => setState(() {
        _selected = device;
        _errorMsg = null;
        if (_statusMsg.startsWith('✅')) _statusMsg = '';
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected ? const Color(0x1A2563EB) : const Color(0x0A000000),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.bluetooth_rounded,
              color: isSelected ? Colors.white : const Color(0xFF94A3B8),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              device.name.isEmpty ? 'Unknown Device' : device.name,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFF0F172A),
              ),
            ),
            Text(
              device.macAdress,
              style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontFamily: 'monospace'),
            ),
          ])),
          if (isSelected)
            const Icon(Icons.check_circle_rounded, color: Color(0xFF2563EB), size: 22),
        ]),
      ),
    );
  }
}
