import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/service_spare_part_model.dart';
import '../models/spare_part_model.dart';
import '../providers/parts_provider.dart';
import '../services/wib_time_helper.dart';

// ─── Model sementara (belum disimpan ke DB) ───────────────────────────────────

class _SparePartEntry {
  final String tempId;
  String type;           // 'dalam' | 'luar'
  SparePartModel? part;  // untuk tipe 'dalam'
  String partName;       // untuk tipe 'luar'
  int qty;
  double unitPrice;

  _SparePartEntry({
    required this.tempId,
    required this.type,
    this.part,
    this.partName = '',
    this.qty = 1,
    this.unitPrice = 0,
  });

  double get total => unitPrice * qty;

  String get displayName =>
      type == 'dalam' ? (part?.name ?? '') : partName;
}

// ─── Widget Utama ─────────────────────────────────────────────────────────────

/// Widget manajemen sparepart di dalam form tambah servis.
/// Panggil [SparePartFormWidget] di dalam form, dan gunakan [SparePartFormController]
/// untuk mendapatkan list item yang sudah diisi sebelum menyimpan.
class SparePartFormController {
  final _entries = <_SparePartEntry>[];
  List<_SparePartEntry> get entries => List.unmodifiable(_entries);

  /// Konversi ke list siap simpan ke DB (butuh serviceId dari luar)
  List<ServiceSparePartModel> toModels(String serviceId) {
    return _entries.map((e) => ServiceSparePartModel(
      id:          const Uuid().v4(),
      serviceId:   serviceId,
      type:        e.type,
      sparePartId: e.part?.id,
      partName:    e.displayName,
      qty:         e.qty,
      unitPrice:   e.unitPrice,
      createdAt:   WibTimeHelper.nowIso8601(),
    )).toList();
  }

  double get totalBiaya =>
      _entries.fold(0, (sum, e) => sum + e.total);
}

class SparePartFormWidget extends StatefulWidget {
  final SparePartFormController controller;

  const SparePartFormWidget({super.key, required this.controller});

  @override
  State<SparePartFormWidget> createState() => _SparePartFormWidgetState();
}

class _SparePartFormWidgetState extends State<SparePartFormWidget> {
  final _uuid = const Uuid();

  List<_SparePartEntry> get _entries => widget.controller._entries;

  void _addDalam() {
    _showDalamSheet();
  }

  void _addLuar() {
    _showLuarDialog();
  }

  void _remove(String tempId) {
    setState(() => _entries.removeWhere((e) => e.tempId == tempId));
  }

  // ── Sheet: pilih dari stok ─────────────────────────────────────────────────

  void _showDalamSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DalamSheet(
        onSelected: (part, qty) {
          setState(() {
            _entries.add(_SparePartEntry(
              tempId:    _uuid.v4(),
              type:      'dalam',
              part:      part,
              partName:  part.name,
              qty:       qty,
              unitPrice: part.sellPrice,
            ));
          });
        },
      ),
    );
  }

  // ── Dialog: input manual ───────────────────────────────────────────────────

  void _showLuarDialog({_SparePartEntry? editing}) {
    final nameCtrl  = TextEditingController(text: editing?.partName ?? '');
    final priceCtrl = TextEditingController(
      text: editing != null ? editing.unitPrice.toStringAsFixed(0) : '',
    );
    int qty = editing?.qty ?? 1;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.shopping_bag_rounded, color: Color(0xFFF97316), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    editing != null ? 'Edit Sperpart Luar' : 'Tambah Sperpart Luar',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                ]),
                const SizedBox(height: 4),
                const Padding(
                  padding: EdgeInsets.only(left: 44),
                  child: Text('Beli / pengadaan di luar stok', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                ),
                const SizedBox(height: 20),

                // Nama Part
                _dialogLabel('Nama Sperpart *'),
                const SizedBox(height: 6),
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: _dialogInputDec('Contoh: LCD Samsung A52'),
                ),
                const SizedBox(height: 14),

                // Harga
                _dialogLabel('Harga Satuan (Rp) *'),
                const SizedBox(height: 6),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _dialogInputDec('0'),
                ),
                const SizedBox(height: 14),

                // Qty
                _dialogLabel('Jumlah'),
                const SizedBox(height: 6),
                Row(children: [
                  _qtyButton(Icons.remove, () {
                    if (qty > 1) setDialogState(() => qty--);
                  }),
                  Expanded(
                    child: Center(
                      child: Text('$qty', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  _qtyButton(Icons.add, () => setDialogState(() => qty++)),
                ]),
                const SizedBox(height: 24),

                // Tombol
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        final price = double.tryParse(priceCtrl.text) ?? 0;
                        if (name.isEmpty || price <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Nama dan harga wajib diisi'), backgroundColor: Colors.red),
                          );
                          return;
                        }
                        setState(() {
                          if (editing != null) {
                            editing.partName  = name;
                            editing.unitPrice = price;
                            editing.qty       = qty;
                          } else {
                            _entries.add(_SparePartEntry(
                              tempId:    _uuid.v4(),
                              type:      'luar',
                              partName:  name,
                              qty:       qty,
                              unitPrice: price,
                            ));
                          }
                        });
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF97316),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(editing != null ? 'Simpan' : 'Tambah'),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final totalBiaya = widget.controller.totalBiaya;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Tombol Tambah ──
        Row(children: [
          Expanded(child: _addButton(
            icon: Icons.inventory_2_rounded,
            label: 'Sperpart Dalam',
            sublabel: 'Dari stok',
            color: const Color(0xFF2563EB),
            bgColor: const Color(0xFFEFF6FF),
            onTap: _addDalam,
          )),
          const SizedBox(width: 10),
          Expanded(child: _addButton(
            icon: Icons.shopping_bag_rounded,
            label: 'Sperpart Luar',
            sublabel: 'Input manual',
            color: const Color(0xFFF97316),
            bgColor: const Color(0xFFFFF7ED),
            onTap: _addLuar,
          )),
        ]),

        // ── List Item ──
        if (_entries.isNotEmpty) ...[
          const SizedBox(height: 14),
          ..._entries.map((e) => _entryTile(e)),

          // ── Total ──
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              const Icon(Icons.receipt_long_rounded, color: Colors.white70, size: 18),
              const SizedBox(width: 10),
              const Text('Total Sperpart', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const Spacer(),
              Text(
                _formatCurrency(totalBiaya),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ]),
          ),
        ] else ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Column(children: [
              Icon(Icons.build_circle_outlined, color: Color(0xFFCBD5E1), size: 32),
              SizedBox(height: 6),
              Text('Belum ada sperpart', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13)),
            ]),
          ),
        ],
      ],
    );
  }

  Widget _addButton({
    required IconData icon,
    required String label,
    required String sublabel,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: color)),
            Text(sublabel, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
          ]),
        ]),
      ),
    );
  }

  Widget _entryTile(_SparePartEntry e) {
    final isDalam = e.type == 'dalam';
    final color   = isDalam ? const Color(0xFF2563EB) : const Color(0xFFF97316);
    final bgColor = isDalam ? const Color(0xFFEFF6FF) : const Color(0xFFFFF7ED);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.06), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(children: [
        // Badge type
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8)),
          child: Text(
            isDalam ? 'Dalam' : 'Luar',
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 10),

        // Info
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A))),
          const SizedBox(height: 2),
          Text(
            '${e.qty}x ${_formatCurrency(e.unitPrice)} = ${_formatCurrency(e.total)}',
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
        ])),

        // Actions
        if (!isDalam)
          IconButton(
            onPressed: () => _showLuarDialog(editing: e),
            icon: const Icon(Icons.edit_rounded, size: 18, color: Color(0xFF94A3B8)),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        IconButton(
          onPressed: () => _remove(e.tempId),
          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFDC2626)),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
      ]),
    );
  }

  Widget _dialogLabel(String text) => Text(
    text,
    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
  );

  InputDecoration _dialogInputDec(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFFCBD5E1)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB))),
  );

  Widget _qtyButton(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Icon(icon, size: 18, color: const Color(0xFF475569)),
    ),
  );

  String _formatCurrency(double v) {
    final n = v.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp$n';
  }
}

// ─── Sheet: Pilih dari Stok Dalam ────────────────────────────────────────────

class _DalamSheet extends StatefulWidget {
  final void Function(SparePartModel part, int qty) onSelected;
  const _DalamSheet({required this.onSelected});

  @override
  State<_DalamSheet> createState() => _DalamSheetState();
}

class _DalamSheetState extends State<_DalamSheet> {
  String _search = '';
  SparePartModel? _selected;
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    return Consumer<PartsProvider>(
      builder: (_, provider, __) {
        final all = provider.parts;
        final filtered = all.where((p) =>
          p.stock > 0 &&
          p.name.toLowerCase().contains(_search.toLowerCase()),
        ).toList();

        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(children: [
            // Handle
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),

            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.inventory_2_rounded, color: Color(0xFF2563EB), size: 20),
                ),
                const SizedBox(width: 12),
                const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Sperpart Dalam', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                  Text('Pilih dari stok gudang', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                ]),
              ]),
            ),
            const SizedBox(height: 16),

            // Search
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: InputDecoration(
                  hintText: 'Cari nama sperpart...',
                  hintStyle: const TextStyle(color: Color(0xFFCBD5E1)),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8), size: 20),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF2563EB))),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // List
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.inventory_2_outlined, color: Color(0xFFCBD5E1), size: 40),
                        SizedBox(height: 8),
                        Text('Tidak ada stok tersedia', style: TextStyle(color: Color(0xFF94A3B8))),
                      ]),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (_, i) {
                        final part = filtered[i];
                        final isSelected = _selected?.id == part.id;
                        return GestureDetector(
                          onTap: () => setState(() => _selected = isSelected ? null : part),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFEFF6FF) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Row(children: [
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(part.name, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFF0F172A))),
                                const SizedBox(height: 2),
                                Row(children: [
                                  _badge('Stok: ${part.stock}', part.isLowStock ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7), part.isLowStock ? const Color(0xFFD97706) : const Color(0xFF16A34A)),
                                  const SizedBox(width: 6),
                                  _badge(_formatCurrency(part.sellPrice), const Color(0xFFF1F5F9), const Color(0xFF475569)),
                                ]),
                              ])),
                              if (isSelected)
                                const Icon(Icons.check_circle_rounded, color: Color(0xFF2563EB), size: 22),
                            ]),
                          ),
                        );
                      },
                    ),
            ),

            // Qty + Confirm
            if (_selected != null)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  // Selected info
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      const Icon(Icons.check_circle_rounded, color: Color(0xFF2563EB), size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_selected!.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E40AF)))),
                      Text('Stok: ${_selected!.stock}', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                    ]),
                  ),
                  const SizedBox(height: 12),

                  // Qty
                  Row(children: [
                    const Text('Jumlah:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF374151))),
                    const Spacer(),
                    _qtyBtn(Icons.remove, () { if (_qty > 1) setState(() => _qty--); }),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text('$_qty', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                    _qtyBtn(Icons.add, () {
                      if (_qty < _selected!.stock) setState(() => _qty++);
                    }),
                  ]),
                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        widget.onSelected(_selected!, _qty);
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.add_circle_outline),
                      label: Text('Tambah — ${_formatCurrency(_selected!.sellPrice * _qty)}'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ]),
              ),
          ]),
        );
      },
    );
  }

  Widget _badge(String text, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
    child: Text(text, style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w600)),
  );

  Widget _qtyBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 18, color: const Color(0xFF475569)),
    ),
  );

  String _formatCurrency(double v) {
    final n = v.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return 'Rp$n';
  }
}
