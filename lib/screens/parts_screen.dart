import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../providers/parts_provider.dart';
import '../models/spare_part_model.dart';

class PartsScreen extends StatefulWidget {
  const PartsScreen({super.key});

  @override
  State<PartsScreen> createState() => _PartsScreenState();
}

class _PartsScreenState extends State<PartsScreen> {
  int _activeFilterIndex = 0;
  String _searchQuery = '';
  final List<String> _filters = ['Semua', 'Screen', 'Battery', 'IC', 'Aksesoris'];

  void _showAddStockDialog(SparePartModel part) {
    int amount = 1;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Tambah Stok: ${part.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Stok saat ini: ${part.stock}', style: const TextStyle(color: Color(0xFF64748B))),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(onPressed: () { if (amount > 1) setS(() => amount--); }, icon: const Icon(Icons.remove_circle_outline)),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text('$amount', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
                  IconButton(onPressed: () => setS(() => amount++), icon: const Icon(Icons.add_circle_outline, color: Color(0xFF2563EB))),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await context.read<PartsProvider>().addStock(part.id, amount);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('✅ Stok ${part.name} bertambah $amount'), backgroundColor: const Color(0xFF16A34A)),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), foregroundColor: Colors.white),
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddPartDialog() {
    final nameCtrl     = TextEditingController();
    final buyCtrl      = TextEditingController();
    final sellCtrl     = TextEditingController();
    final stockCtrl    = TextEditingController();
    String category    = 'Screen';
    const categories   = ['Screen', 'Battery', 'IC', 'Aksesoris', 'Lainnya'];

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Tambah Sparepart Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Sparepart *', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
                  items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setS(() => category = v!),
                ),
                const SizedBox(height: 12),
                TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stok Awal', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: buyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Modal (Rp)', border: OutlineInputBorder(), prefixText: 'Rp ')),
                const SizedBox(height: 12),
                TextField(controller: sellCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Jual (Rp)', border: OutlineInputBorder(), prefixText: 'Rp ')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.isEmpty) return;
                final part = SparePartModel(
                  id: '', // Supabase akan generate UUID
                  name: nameCtrl.text.trim(),
                  category: category,
                  stock: int.tryParse(stockCtrl.text) ?? 0,
                  buyPrice: double.tryParse(buyCtrl.text) ?? 0,
                  sellPrice: double.tryParse(sellCtrl.text) ?? 0,
                );
                Navigator.pop(ctx);
                await context.read<PartsProvider>().addPart(part);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('✅ ${part.name} ditambahkan'), backgroundColor: const Color(0xFF16A34A)),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), foregroundColor: Colors.white),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PartsProvider>();
    List<SparePartModel> displayParts = _activeFilterIndex == 0
        ? provider.parts
        : provider.filterByCategory(_filters[_activeFilterIndex]);

    if (_searchQuery.isNotEmpty) {
      displayParts = displayParts.where((p) =>
        p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        p.category.toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const Padding(padding: EdgeInsets.all(8), child: CircleAvatar(backgroundColor: Color(0xFFE0F2FE), child: Icon(Icons.inventory_2, color: Color(0xFF2563EB), size: 18))),
        title: const Text('Manajemen Parts', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.qr_code_scanner, color: Color(0xFF1E293B)), tooltip: 'Scan QR Part', onPressed: _scanPartQr),
          IconButton(icon: const Icon(Icons.add_box_outlined, color: Color(0xFF1E293B)), tooltip: 'Tambah Part Baru', onPressed: _showAddPartDialog),
          IconButton(icon: const Icon(Icons.refresh, color: Color(0xFF1E293B)), onPressed: () => provider.load()),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Cari sparepart...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8)),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filters.length,
              itemBuilder: (_, i) {
                final active = _activeFilterIndex == i;
                return GestureDetector(
                  onTap: () => setState(() => _activeFilterIndex = i),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(color: active ? const Color(0xFF0F172A) : const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(20)),
                    child: Text(_filters[i], style: TextStyle(color: active ? Colors.white : const Color(0xFF1E40AF), fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _summaryCard('TOTAL PART', '${provider.totalStock}', Colors.white, const Color(0xFF0F172A)),
                const SizedBox(width: 16),
                _summaryCard('LOW STOCK', '${provider.lowStockParts.length}', const Color(0xFFFEE2E2), const Color(0xFFDC2626), hasWarning: true),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : displayParts.isEmpty
                    ? const Center(child: Text('Tidak ada data parts', style: TextStyle(color: Color(0xFF94A3B8))))
                    : RefreshIndicator(
                        onRefresh: () => provider.load(),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: displayParts.length,
                          itemBuilder: (_, i) => _partCard(displayParts[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String title, String value, Color bg, Color tc, {bool hasWarning = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(color: hasWarning ? tc.withValues(alpha: 0.7) : const Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(children: [
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: tc)),
            if (hasWarning) ...[const SizedBox(width: 8), Icon(Icons.warning_amber_rounded, color: tc, size: 24)],
          ]),
        ]),
      ),
    );
  }

  Widget _partCard(SparePartModel part) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: part.isLowStock ? Border.all(color: const Color(0xFFDC2626), width: 1.5) : null,
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _showPartQrDialog(part),
                child: Container(
                  width: 56, height: 56,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
                  child: QrImageView(data: 'PART:${part.id}', version: QrVersions.auto, size: 48),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(part.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
                    if (part.isLowStock) Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFFDC2626), borderRadius: BorderRadius.circular(20)),
                      child: const Text('LOW', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                  ]),
                  Text('Kategori: ${part.category}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Stok', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                      Text('${part.stock} pcs', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: part.isLowStock ? Colors.red : const Color(0xFF0F172A))),
                    ]),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      const Text('Jual', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                      Text('Rp ${(part.sellPrice / 1000).toStringAsFixed(0)}k', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
                    ]),
                  ]),
                ]),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Text('Modal: Rp ${(part.buyPrice / 1000).toStringAsFixed(0)}k', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              const Spacer(),
              // Tombol Hapus
              IconButton(
                onPressed: () => _showDeletePartDialog(part),
                icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFDC2626)),
                tooltip: 'Hapus',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFFEE2E2),
                  padding: const EdgeInsets.all(8),
                  minimumSize: const Size(36, 36),
                ),
              ),
              const SizedBox(width: 8),
              // Tombol Edit
              IconButton(
                onPressed: () => _showEditPartDialog(part),
                icon: const Icon(Icons.edit_outlined, size: 18, color: Color(0xFFD97706)),
                tooltip: 'Edit',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFFEF3C7),
                  padding: const EdgeInsets.all(8),
                  minimumSize: const Size(36, 36),
                ),
              ),
              const SizedBox(width: 8),
              // Tombol Tambah Stok
              ElevatedButton.icon(
                onPressed: () => _showAddStockDialog(part),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Stok'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: part.isLowStock ? const Color(0xFF2563EB) : const Color(0xFFDBEAFE),
                  foregroundColor: part.isLowStock ? Colors.white : const Color(0xFF1E40AF),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Dialog Edit Part ─────────────────────────────────────────────────────
  void _showEditPartDialog(SparePartModel part) {
    final nameCtrl  = TextEditingController(text: part.name);
    final buyCtrl   = TextEditingController(text: part.buyPrice.toStringAsFixed(0));
    final sellCtrl  = TextEditingController(text: part.sellPrice.toStringAsFixed(0));
    final stockCtrl = TextEditingController(text: part.stock.toString());
    String category = part.category;
    const categories = ['Screen', 'Battery', 'IC', 'Aksesoris', 'Lainnya'];

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Row(children: [
            Icon(Icons.edit, color: Color(0xFFD97706), size: 20),
            SizedBox(width: 8),
            Text('Edit Sparepart'),
          ]),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Sparepart *', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: categories.contains(category) ? category : 'Lainnya',
                  decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
                  items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setS(() => category = v!),
                ),
                const SizedBox(height: 12),
                TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stok', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: buyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Modal (Rp)', border: OutlineInputBorder(), prefixText: 'Rp ')),
                const SizedBox(height: 12),
                TextField(controller: sellCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Jual (Rp)', border: OutlineInputBorder(), prefixText: 'Rp ')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton.icon(
              onPressed: () async {
                if (nameCtrl.text.isEmpty) return;
                final updated = SparePartModel(
                  id: part.id,
                  name: nameCtrl.text.trim(),
                  category: category,
                  stock: int.tryParse(stockCtrl.text) ?? part.stock,
                  buyPrice: double.tryParse(buyCtrl.text) ?? part.buyPrice,
                  sellPrice: double.tryParse(sellCtrl.text) ?? part.sellPrice,
                  minStock: part.minStock,
                );
                Navigator.pop(ctx);
                await context.read<PartsProvider>().updatePart(updated);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('✅ ${updated.name} berhasil diupdate'), backgroundColor: const Color(0xFF16A34A)),
                  );
                }
              },
              icon: const Icon(Icons.save, size: 16),
              label: const Text('Simpan'),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  // ── Dialog Hapus Part ───────────────────────────────────────────────────
  void _showDeletePartDialog(SparePartModel part) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(children: [
          Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 22),
          SizedBox(width: 8),
          Text('Hapus Sparepart?'),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Yakin ingin menghapus "${part.name}"?'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(8)),
            child: const Row(children: [
              Icon(Icons.info_outline, color: Color(0xFFDC2626), size: 16),
              SizedBox(width: 8),
              Expanded(child: Text('Data yang sudah dihapus tidak bisa dikembalikan.', style: TextStyle(color: Color(0xFFDC2626), fontSize: 12))),
            ]),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<PartsProvider>().deletePart(part.id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('🗑️ ${part.name} dihapus'), backgroundColor: const Color(0xFF64748B)),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  // ── QR Dialog — Tampilkan QR besar ──────────────────────────────────
  void _showPartQrDialog(SparePartModel part) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(part.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: QrImageView(data: 'PART:${part.id}', version: QrVersions.auto, size: 200),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
            child: Column(children: [
              Text('Kategori: ${part.category}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              Text('Stok: ${part.stock} pcs', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ]),
          ),
          const SizedBox(height: 8),
          const Text('Scan QR ini untuk cari part cepat', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
      ),
    );
  }

  // ── Scan QR Part ────────────────────────────────────────────────────
  void _scanPartQr() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _ScanPartScreen(
        onFound: (part) {
          // Langsung buka dialog tambah stok
          _showAddStockDialog(part);
        },
      )),
    );
  }
}

// ── Halaman Scanner khusus Part ──────────────────────────────────────────
class _ScanPartScreen extends StatefulWidget {
  final void Function(SparePartModel part) onFound;
  const _ScanPartScreen({required this.onFound});
  @override
  State<_ScanPartScreen> createState() => _ScanPartScreenState();
}

class _ScanPartScreenState extends State<_ScanPartScreen> {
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

    final raw = barcode!.rawValue!;
    if (!raw.startsWith('PART:')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QR ini bukan QR Sparepart'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _scanned = true);
    final partId = raw.replaceFirst('PART:', '');

    final provider = context.read<PartsProvider>();
    final parts = provider.parts;
    final found = parts.where((p) => p.id == partId).toList();

    if (!mounted) return;

    if (found.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Part tidak ditemukan di database'), backgroundColor: Colors.red),
      );
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _scanned = false);
      });
    } else {
      Navigator.pop(context);
      widget.onFound(found.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.pop(context)),
        title: const Text('Scan QR Sparepart', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(icon: const Icon(Icons.flash_on, color: Colors.white), onPressed: () => _ctrl.toggleTorch()),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _ctrl, onDetect: _onDetect),
          Center(
            child: Container(
              width: 260, height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF2563EB), width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            bottom: 80, left: 0, right: 0,
            child: Column(children: [
              Icon(Icons.qr_code_scanner, color: _scanned ? Colors.green : Colors.white54, size: 32),
              const SizedBox(height: 12),
              Text(
                _scanned ? 'Part ditemukan!' : 'Arahkan kamera ke QR Code sparepart',
                textAlign: TextAlign.center,
                style: TextStyle(color: _scanned ? Colors.green : Colors.white70, fontSize: 14),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
