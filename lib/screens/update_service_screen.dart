import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:uuid/uuid.dart';
import '../models/service_model.dart';
import '../models/spare_part_model.dart';
import '../models/service_spare_part_model.dart';
import '../providers/service_provider.dart';
import '../providers/parts_provider.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../services/wib_time_helper.dart';

class UpdateServiceScreen extends StatefulWidget {
  final ServiceModel service;
  const UpdateServiceScreen({super.key, required this.service});

  @override
  State<UpdateServiceScreen> createState() => _UpdateServiceScreenState();
}

class _UpdateServiceScreenState extends State<UpdateServiceScreen> {
  late ServiceStatus _selectedStatus;
  final _notesCtrl = TextEditingController();
  final _finalCostCtrl = TextEditingController();
  String? _progressPhotoPath;
  List<ServiceSparePartModel> _usedParts = [];
  bool _isSaving = false;
  bool _isLoadingParts = true;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.service.status;
    _notesCtrl.text = widget.service.notes ?? '';
    _finalCostCtrl.text = widget.service.finalCost?.toStringAsFixed(0) ?? '';
    // Gunakan addPostFrameCallback agar context.read aman dipanggil
    // setelah widget selesai di-render pertama kali
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadParts());
  }

  Future<void> _loadParts() async {
    if (!mounted) return;
    final parts = await context.read<ServiceProvider>().getUsedParts(widget.service.id);
    if (mounted) {
      setState(() {
        _usedParts = parts;
        _isLoadingParts = false;
      });
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _finalCostCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickProgressPhoto() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 75,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (img != null) setState(() => _progressPhotoPath = img.path);
  }

  void _showAddPartDialog(List<SparePartModel> stockParts) {
    showDialog(
      context: context,
      builder: (_) => DefaultTabController(
        length: 2,
        child: AlertDialog(
          title: const Text('Tambah Sparepart'),
          contentPadding: EdgeInsets.zero,
          content: SizedBox(
            width: double.maxFinite,
            height: 320,
            child: Column(
              children: [
                const TabBar(
                  labelColor: Color(0xFF2563EB),
                  unselectedLabelColor: Color(0xFF64748B),
                  indicatorColor: Color(0xFF2563EB),
                  tabs: [
                    Tab(text: 'Sperpart Dalam'),
                    Tab(text: 'Sperpart Luar'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _InternalPartForm(
                        serviceId: widget.service.id, // BUG FIX #1
                        stockParts: stockParts,
                        onAdd: (part) => _addPart(part),
                      ),
                      _ExternalPartForm(
                        serviceId: widget.service.id, // BUG FIX #1
                        onAdd: (part) => _addPart(part),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _addPart(ServiceSparePartModel part) {
    setState(() {
      _usedParts.add(part);
    });
    Navigator.pop(context);
  }

  Future<void> _removePart(ServiceSparePartModel part) async {
    // Tampilkan konfirmasi sebelum hapus
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Sparepart?'),
        content: Text('Hapus "${part.partName}" dari daftar?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      setState(() {
        _usedParts.remove(part);
      });
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final svcProvider = context.read<ServiceProvider>();
      final partsProvider = context.read<PartsProvider>();

      // 1. Upload foto progress ke Supabase Storage jika ada
      String? photoUrl;
      if (_progressPhotoPath != null) {
        photoUrl = await StorageService.uploadPhoto(_progressPhotoPath!, folder: 'after');
      }

      // 2. Update status servis
      await svcProvider.updateStatus(widget.service.id, _selectedStatus, actor: 'teknisi');

      // 3. Update data servis (catatan, biaya final, foto)
      final updated = widget.service.copyWith(
        notes: _notesCtrl.text.isNotEmpty ? _notesCtrl.text : null,
        finalCost: _finalCostCtrl.text.isNotEmpty ? double.tryParse(_finalCostCtrl.text) : null,
        photoAfter: photoUrl ?? widget.service.photoAfter,   // URL cloud jika upload sukses
        status: _selectedStatus,
        updatedAt: WibTimeHelper.nowIso8601(),
      );
      await svcProvider.updateServiceData(updated);

      // 4. Catat log foto jika ada
      if (photoUrl != null) {
        await DatabaseService.instance.addLog(widget.service.id, 'teknisi', 'Upload foto progress', photoPath: photoUrl);
      }

      // 4. Sinkronisasi Sparepart
      // Ambil parts yang sudah ada di DB
      final existingParts = await svcProvider.getUsedParts(widget.service.id);
      
      // Part yang baru (belum ada id di DB)
      final newParts = _usedParts.where((p) => !existingParts.any((e) => e.id == p.id)).toList();
      
      // Part yang dihapus (ada di DB tapi tidak ada di UI)
      final deletedParts = existingParts.where((e) => !_usedParts.any((p) => p.id == e.id)).toList();

      for (final part in newParts) {
        await svcProvider.addUsedPart(part);
        await DatabaseService.instance.addLog(widget.service.id, 'teknisi', 'Sparepart (${part.type}) dipakai: ${part.partName} x${part.qty}');
      }

      for (final part in deletedParts) {
        await svcProvider.removeUsedPart(part);
        await DatabaseService.instance.addLog(widget.service.id, 'teknisi', 'Sparepart dihapus: ${part.partName}');
      }

      // Refresh stock provider
      await partsProvider.load();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Servis berhasil diupdate'), backgroundColor: Color(0xFF16A34A)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
        );
      }
    }
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final parts = context.watch<PartsProvider>().parts;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)), onPressed: () => Navigator.pop(context)),
        title: const Text('Update Servis', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info singkat
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.smartphone, color: Colors.white)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${widget.service.deviceBrand} ${widget.service.deviceType}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(widget.service.invoiceNumber, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                      Text('Customer: ${widget.service.customerName}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                    ]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Update Status
            const Text('Update Status', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...ServiceStatus.values.map((s) {
              final isSelected = _selectedStatus == s;
              Color ic, tc;
              switch (s) {
                case ServiceStatus.menungguPengecekan: ic = const Color(0xFFFEF3C7); tc = const Color(0xFFD97706); break;
                case ServiceStatus.sedangDiperbaiki:   ic = const Color(0xFFDBEAFE); tc = const Color(0xFF2563EB); break;
                case ServiceStatus.menungguSparepart:  ic = const Color(0xFFFEE2E2); tc = const Color(0xFFDC2626); break;
                case ServiceStatus.selesai:            ic = const Color(0xFFDCFCE7); tc = const Color(0xFF16A34A); break;
                case ServiceStatus.sudahDiambil:       ic = const Color(0xFFF1F5F9); tc = const Color(0xFF475569); break;
                case ServiceStatus.dibatalkan:         ic = const Color(0xFFFEE2E2); tc = const Color(0xFF991B1B); break;
              }
              return GestureDetector(
                onTap: () => setState(() => _selectedStatus = s),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected ? ic : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isSelected ? tc : const Color(0xFFE2E8F0), width: isSelected ? 2 : 1),
                  ),
                  child: Row(
                    children: [
                      Icon(isSelected ? Icons.radio_button_checked : Icons.radio_button_off, color: isSelected ? tc : const Color(0xFFCBD5E1)),
                      const SizedBox(width: 12),
                      Text(s.label, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? tc : const Color(0xFF1E293B))),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 24),

            // Catatan Teknisi
            const Text('Catatan Teknisi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Container(
              color: Colors.white,
              child: TextField(
                controller: _notesCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Tambahkan catatan pengerjaan, temuan, atau instruksi...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Biaya Final
            const Text('Biaya Final (Rp)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: _finalCostCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: '0',
                prefixText: 'Rp ',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              ),
            ),
            const SizedBox(height: 24),

            // Foto Progress
            const Text('Foto Progress', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _pickProgressPhoto,
                    child: Container(
                      height: 100,
                      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE2E8F0))),
                      child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt, color: Color(0xFF94A3B8)), SizedBox(height: 8), Text('Ambil Foto', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12))]),
                    ),
                  ),
                ),
                if (_progressPhotoPath != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Stack(
                      children: [
                        ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.file(File(_progressPhotoPath!), height: 100, width: double.infinity, fit: BoxFit.cover)),
                        Positioned(top: 4, right: 4, child: GestureDetector(onTap: () => setState(() => _progressPhotoPath = null), child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: const Icon(Icons.close, color: Colors.white, size: 14)))),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),

            // Sparepart Digunakan
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Sparepart Digunakan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: () => _showAddPartDialog(parts),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_isLoadingParts)
              const Center(child: CircularProgressIndicator())
            else if (_usedParts.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
                child: const Center(child: Text('Belum ada sparepart ditambahkan', style: TextStyle(color: Color(0xFF94A3B8)))),
              )
            else
              ...(_usedParts.map((item) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: item.type == 'dalam' ? const Color(0xFFDBEAFE) : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          item.type == 'dalam' ? Icons.inventory_2 : Icons.shopping_cart,
                          size: 16,
                          color: item.type == 'dalam' ? const Color(0xFF2563EB) : const Color(0xFFD97706),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.partName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text(
                              '${item.qty}x • Rp ${(item.unitPrice * item.qty).toStringAsFixed(0)} (${item.type})',
                              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                        onPressed: () => _removePart(item),
                      ),
                    ],
                  ),
                );
              })),
            const SizedBox(height: 40),

            // Tombol Simpan
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save),
                label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Update'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _InternalPartForm extends StatefulWidget {
  final String serviceId; // BUG FIX #1
  final List<SparePartModel> stockParts;
  final Function(ServiceSparePartModel) onAdd;

  const _InternalPartForm({
    required this.serviceId,
    required this.stockParts,
    required this.onAdd,
  });

  @override
  State<_InternalPartForm> createState() => _InternalPartFormState();
}

class _InternalPartFormState extends State<_InternalPartForm> {
  SparePartModel? selected;
  int qty = 1;

  @override
  Widget build(BuildContext context) {
    // BUG FIX #3: hitung max qty dari stok yang tersedia
    final maxQty = selected?.stock ?? 99;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          DropdownButtonFormField<SparePartModel>(
            hint: const Text('Pilih dari stok'),
            value: selected,
            items: widget.stockParts.map((p) => DropdownMenuItem(
              value: p,
              child: Text(
                '${p.name} (Stok: ${p.stock})',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.stock == 0 ? Colors.red : null,
                ),
              ),
            )).toList(),
            onChanged: (v) => setState(() {
              selected = v;
              qty = 1; // reset qty tiap ganti part
            }),
          ),
          const SizedBox(height: 16),
          // BUG FIX #3: tampilkan warning jika stok 0
          if (selected != null && selected!.stock == 0)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                '⚠️ Stok habis! Part ini tidak bisa dipilih.',
                style: TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: qty > 1 ? () => setState(() => qty--) : null,
                icon: const Icon(Icons.remove),
              ),
              Text('$qty', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(
                // BUG FIX #3: tidak bisa tambah qty melebihi stok
                onPressed: qty < maxQty ? () => setState(() => qty++) : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton(
            // BUG FIX #3: disable jika stok 0 atau tidak ada yg dipilih
            onPressed: (selected == null || selected!.stock == 0) ? null : () {
              final model = ServiceSparePartModel(
                id: const Uuid().v4(),
                serviceId: widget.serviceId, // BUG FIX #1: gunakan serviceId dari parent
                type: 'dalam',
                sparePartId: selected!.id,
                partName: selected!.name,
                qty: qty,
                unitPrice: selected!.sellPrice,
                createdAt: WibTimeHelper.nowIso8601(),
              );
              widget.onAdd(model);
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
            child: const Text('Tambah ke Daftar'),
          ),
        ],
      ),
    );
  }
}

class _ExternalPartForm extends StatefulWidget {
  final String serviceId; // BUG FIX #1
  final Function(ServiceSparePartModel) onAdd;

  const _ExternalPartForm({
    required this.serviceId,
    required this.onAdd,
  });

  @override
  State<_ExternalPartForm> createState() => _ExternalPartFormState();
}

class _ExternalPartFormState extends State<_ExternalPartForm> {
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  int qty = 1;

  // BUG FIX #2: dispose controllers agar tidak memory leak
  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Sparepart',
                hintText: 'Contoh: LCD KW Super',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Harga Satuan (Rp)',
                hintText: '0',
                prefixText: 'Rp ',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: qty > 1 ? () => setState(() => qty--) : null,
                  icon: const Icon(Icons.remove),
                ),
                Text('$qty', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                  onPressed: () => setState(() => qty++),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                if (_nameCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Nama sparepart wajib diisi')),
                  );
                  return;
                }
                final model = ServiceSparePartModel(
                  id: const Uuid().v4(),
                  serviceId: widget.serviceId, // BUG FIX #1: gunakan serviceId dari parent
                  type: 'luar',
                  partName: _nameCtrl.text.trim(),
                  qty: qty,
                  unitPrice: double.tryParse(_priceCtrl.text.replaceAll(',', '')) ?? 0,
                  createdAt: WibTimeHelper.nowIso8601(),
                );
                widget.onAdd(model);
              },
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
              child: const Text('Tambah Manual'),
            ),
          ],
        ),
      ),
    );
  }
}
