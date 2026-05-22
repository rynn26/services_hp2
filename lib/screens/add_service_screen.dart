import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../providers/service_provider.dart';
import '../providers/parts_provider.dart';
import '../models/technician_model.dart';
import '../models/service_model.dart';
import '../services/print_service.dart';
import '../services/database_service.dart';
import '../services/whatsapp_service.dart';
import '../services/storage_service.dart';
import '../services/wib_time_helper.dart';
import '../widgets/spare_part_form_widget.dart';


class AddServiceScreen extends StatefulWidget {
  const AddServiceScreen({super.key});

  @override
  State<AddServiceScreen> createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  final _formKey    = GlobalKey<FormState>();
  final _nameCtrl   = TextEditingController();
  final _phoneCtrl  = TextEditingController();
  final _typeCtrl   = TextEditingController();
  final _complaintCtrl  = TextEditingController();
  final _conditionCtrl  = TextEditingController();
  final _costCtrl   = TextEditingController();
  final _dpCtrl     = TextEditingController();

  // Spare part controller
  final _spCtrl = SparePartFormController();

  String _selectedBrand = 'Samsung';
  TechnicianModel? _selectedTech;
  String? _photoPath;
  bool _isSaving = false;
  int _warrantyDays = 30;
  DateTime? _estimatedCompletion;

  final _brands = ['Samsung', 'Apple', 'Xiaomi', 'Oppo', 'Vivo', 'Realme', 'Asus', 'Lenovo', 'Huawei', 'Lainnya'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _typeCtrl.dispose();
    _complaintCtrl.dispose();
    _conditionCtrl.dispose();
    _costCtrl.dispose();
    _dpCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto()   async {
    final img = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 75,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (img != null) setState(() => _photoPath = img.path);
  }

  Future<void> _pickGallery() async {
    final img = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (img != null) setState(() => _photoPath = img.path);
  }

  Future<void> _pickEstimatedCompletion() async {
    final now = WibTimeHelper.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _estimatedCompletion ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      locale: const Locale('id'),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF059669),
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: _estimatedCompletion != null
          ? TimeOfDay.fromDateTime(_estimatedCompletion!)
          : const TimeOfDay(hour: 17, minute: 0),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF059669),
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;

    setState(() {
      _estimatedCompletion = DateTime(
        date.year, date.month, date.day, time.hour, time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      // Upload foto ke Supabase Storage jika ada
      String? photoUrl;
      if (_photoPath != null) {
        photoUrl = await StorageService.uploadPhoto(_photoPath!, folder: 'before');
      }

      final provider = context.read<ServiceProvider>();
      final invoice  = await provider.addService(
        customerName:      _nameCtrl.text.trim(),
        customerPhone:     _phoneCtrl.text.trim(),
        deviceBrand:       _selectedBrand,
        deviceType:        _typeCtrl.text.trim(),
        complaint:         _complaintCtrl.text.trim(),
        physicalCondition: _conditionCtrl.text.trim(),
        estimatedCost:     double.tryParse(_costCtrl.text.replaceAll('.', '').replaceAll(',', '')) ?? 0,
        downPayment:       double.tryParse(_dpCtrl.text.replaceAll('.', '').replaceAll(',', '')) ?? 0,
        technicianId:      _selectedTech?.id,
        technicianName:    _selectedTech?.name,
        photoBefore:       photoUrl,   // URL cloud, bukan path lokal
        warrantyDays:      _warrantyDays,
        estimatedCompletionAt: _estimatedCompletion != null
            ? '${_estimatedCompletion!.toIso8601String()}${WibTimeHelper.current.offsetString}'
            : null,
      );

      // Simpan service spare parts
      final db = DatabaseService.instance;
      // Ambil serviceId dari invoice
      final service = await db.getServiceByInvoice(invoice);
      if (service != null && _spCtrl.entries.isNotEmpty) {
        final models = _spCtrl.toModels(service.id);
        for (final m in models) {
          await db.addServiceSparePart(m);
        }
        // Reload stok
        if (mounted) context.read<PartsProvider>().load();
      }

      if (!mounted) return;
      setState(() => _isSaving = false);
      if (mounted) _showSuccessDialog(invoice, service);
    } catch (e) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _showSuccessDialog(String invoice, ServiceModel? service) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF16A34A), Color(0xFF15803D)]),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: const Color(0xFF16A34A).withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(height: 16),
              const Text('Servis Berhasil Disimpan!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(10)),
                child: Text(invoice, style: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold, fontSize: 15)),
              ),
              const SizedBox(height: 16),
              QrImageView(data: invoice, version: QrVersions.auto, size: 140),
              const SizedBox(height: 4),
              const Text('QR untuk tracking customer', style: TextStyle(color: Color(0xFF64748B), fontSize: 11)),
              const SizedBox(height: 20),

              if (service != null) ...[
                OutlinedButton.icon(
                  onPressed: () => WhatsappService.notifikasiDiterima(
                    phone: service.customerPhone,
                    customerName: service.customerName,
                    deviceBrand: service.deviceBrand,
                    deviceType: service.deviceType,
                    invoiceNumber: invoice,
                    estimatedCost: service.estimatedCost.toStringAsFixed(0),
                  ),
                  icon: const Icon(Icons.chat, color: Color(0xFF25D366), size: 18),
                  label: const Text('Kirim WA Notifikasi', style: TextStyle(color: Color(0xFF25D366))),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF25D366)),
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 8),
              ],

              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () { Navigator.pop(context); Navigator.pop(context); },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Selesai'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: service == null ? null : () => PrintService.printNota(service),
                    icon: const Icon(Icons.print, size: 16),
                    label: const Text('Print'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ServiceProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: _buildAppBar(),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Progress indicator ──
              _progressBar(),
              const SizedBox(height: 20),

              // 1. Informasi Pelanggan
              _sectionHeader(Icons.person_rounded, 'Informasi Pelanggan', '1', const Color(0xFF2563EB)),
              const SizedBox(height: 12),
              _card([
                _textField('Nama Pelanggan *', 'Contoh: Budi Santoso', _nameCtrl, required: true),
                const SizedBox(height: 16),
                _textField('Nomor WhatsApp *', '+62 8123456789', _phoneCtrl,
                  required: true, keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))],
                ),
              ]),
              const SizedBox(height: 20),

              // 2. Informasi Perangkat
              _sectionHeader(Icons.smartphone_rounded, 'Informasi Perangkat', '2', const Color(0xFF7C3AED)),
              const SizedBox(height: 12),
              _card([
                Row(children: [
                  Expanded(child: _dropdownField('Merek *', _selectedBrand, _brands, (v) => setState(() => _selectedBrand = v!))),
                  const SizedBox(width: 12),
                  Expanded(child: _textField('Tipe *', 'Galaxy S23', _typeCtrl, required: true)),
                ]),
              ]),
              const SizedBox(height: 20),

              // 3. Detail Perbaikan
              _sectionHeader(Icons.build_rounded, 'Detail Perbaikan', '3', const Color(0xFF0891B2)),
              const SizedBox(height: 12),
              _card([
                _textField('Keluhan Customer *', 'Layar retak, tidak bisa menyala...', _complaintCtrl, required: true, maxLines: 3),
                const SizedBox(height: 16),
                _textField('Kondisi Fisik *', 'Lecet di sudut kiri, baret layar...', _conditionCtrl, required: true, maxLines: 2),
                const SizedBox(height: 16),
                _textField('Estimasi Biaya (Rp) *', '150000', _costCtrl,
                  required: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: 16),
                _textField('Uang Muka / DP (Rp)', '0', _dpCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ]),
              const SizedBox(height: 20),

              // 4. Estimasi Waktu Selesai
              _sectionHeader(Icons.event_available_rounded, 'Estimasi Selesai', '4', const Color(0xFF059669)),
              const SizedBox(height: 12),
              _card([
                const Text('Perkiraan kapan servis selesai:', style: TextStyle(fontSize: 12, color: Color(0xFF475569))),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _pickEstimatedCompletion,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _estimatedCompletion != null
                            ? const Color(0xFF059669)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(children: [
                      Icon(
                        _estimatedCompletion != null ? Icons.event_available : Icons.calendar_today_outlined,
                        color: _estimatedCompletion != null ? const Color(0xFF059669) : const Color(0xFF94A3B8),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _estimatedCompletion != null
                              ? DateFormat('EEEE, d MMMM yyyy • HH:mm', 'id').format(_estimatedCompletion!) + ' ${WibTimeHelper.current.shortLabel}'
                              : 'Tap untuk pilih tanggal & jam',
                          style: TextStyle(
                            fontSize: 14,
                            color: _estimatedCompletion != null ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
                            fontWeight: _estimatedCompletion != null ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (_estimatedCompletion != null)
                        GestureDetector(
                          onTap: () => setState(() => _estimatedCompletion = null),
                          child: const Icon(Icons.close, size: 18, color: Color(0xFF94A3B8)),
                        ),
                    ]),
                  ),
                ),
              ]),
              const SizedBox(height: 20),

              // 5. Sperpart
              _sectionHeader(Icons.inventory_2_rounded, 'Sperpart Digunakan', '5', const Color(0xFFF59E0B)),
              const SizedBox(height: 12),
              _card([
                SparePartFormWidget(controller: _spCtrl),
              ]),
              const SizedBox(height: 20),

              // 6. Garansi
              _sectionHeader(Icons.verified_user_rounded, 'Masa Garansi', '6', const Color(0xFF16A34A)),
              const SizedBox(height: 12),
              _card([
                const Text('Pilih masa garansi servis:', style: TextStyle(fontSize: 12, color: Color(0xFF475569))),
                const SizedBox(height: 12),
                Row(children: [7, 14, 30, 90].map((d) {
                  final sel = _warrantyDays == d;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _warrantyDays = d),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: sel ? const Color(0xFF16A34A) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: sel ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
                            width: sel ? 2 : 1,
                          ),
                        ),
                        child: Column(children: [
                          Text('$d', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: sel ? Colors.white : const Color(0xFF0F172A))),
                          Text('Hari', style: TextStyle(fontSize: 10, color: sel ? Colors.white70 : const Color(0xFF94A3B8))),
                        ]),
                      ),
                    ),
                  );
                }).toList()),
              ]),
              const SizedBox(height: 20),

              // 7. Teknisi
              _sectionHeader(Icons.engineering_rounded, 'Pilih Teknisi', '7', const Color(0xFFDB2777)),
              const SizedBox(height: 12),
              _card([
                if (provider.technicians.isEmpty)
                  const Text('Tidak ada teknisi aktif.', style: TextStyle(color: Color(0xFF64748B)))
                else
                  ...provider.technicians.map(_techTile),
              ]),
              const SizedBox(height: 20),

              // 8. Foto HP (opsional)
              Row(children: [
                _sectionHeader(Icons.camera_alt_rounded, 'Foto HP', '8', const Color(0xFF64748B)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
                  child: const Text('Opsional', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _photoBtn(Icons.camera_alt_rounded, 'Kamera', _pickPhoto),
                const SizedBox(width: 12),
                _photoBtn(Icons.photo_library_rounded, 'Galeri', _pickGallery),
                if (_photoPath != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Stack(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(File(_photoPath!), height: 100, width: double.infinity, fit: BoxFit.cover),
                      ),
                      Positioned(
                        top: 4, right: 4,
                        child: GestureDetector(
                          onTap: () => setState(() => _photoPath = null),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(color: Color(0xFFDC2626), shape: BoxShape.circle),
                            child: const Icon(Icons.close, color: Colors.white, size: 14),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ],
              ]),
              const SizedBox(height: 32),

              // ── Tombol Simpan ──
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _save,
                    icon: _isSaving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_rounded),
                    label: Text(_isSaving ? 'Menyimpan...' : 'Simpan & Buat Invoice'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 3,
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  AppBar _buildAppBar() => AppBar(
    backgroundColor: const Color(0xFF0F172A),
    elevation: 0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
      onPressed: () => Navigator.pop(context),
    ),
    title: const Text('Tambah Servis', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    actions: [
      Container(
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(children: [
          Icon(Icons.receipt_long_rounded, color: Colors.white70, size: 14),
          SizedBox(width: 4),
          Text('Form Servis', style: TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      ),
    ],
  );

  Widget _progressBar() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [const BoxShadow(color: Color(0x0A000000), blurRadius: 6)],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Progress Pengisian', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _formProgress(),
              minHeight: 6,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text('${(_formProgress() * 100).toInt()}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF2563EB))),
      ]),
    ]),
  );

  double _formProgress() {
    int filled = 0;
    if (_nameCtrl.text.isNotEmpty) filled++;
    if (_phoneCtrl.text.isNotEmpty) filled++;
    if (_typeCtrl.text.isNotEmpty) filled++;
    if (_complaintCtrl.text.isNotEmpty) filled++;
    if (_conditionCtrl.text.isNotEmpty) filled++;
    if (_costCtrl.text.isNotEmpty) filled++;
    return filled / 6;
  }

  Widget _sectionHeader(IconData icon, String title, String step, Color color) {
    return Row(children: [
      Container(
        width: 28, height: 28,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Center(child: Text(step, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))),
      ),
      const SizedBox(width: 10),
      Icon(icon, color: color, size: 18),
      const SizedBox(width: 6),
      Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
    ]);
  }

  Widget _card(List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [const BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );

  Widget _textField(String label, String hint, TextEditingController ctrl, {
    bool required = false,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
      const SizedBox(height: 8),
      TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        onChanged: (_) => setState(() {}), // update progress
        validator: required ? (v) => (v == null || v.isEmpty) ? 'Wajib diisi' : null : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 2)),
          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFDC2626))),
          filled: true,
          fillColor: const Color(0xFFFAFAFA),
        ),
      ),
    ]);
  }

  Widget _dropdownField(String label, String value, List<String> items, ValueChanged<String?> onChanged) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFAFA),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            items: items.map((item) => DropdownMenuItem(value: item, child: Text(item, style: const TextStyle(fontSize: 14)))).toList(),
            onChanged: onChanged,
          ),
        ),
      ),
    ]);
  }

  Widget _techTile(TechnicianModel tech) {
    final sel = _selectedTech?.id == tech.id;
    return GestureDetector(
      onTap: () => setState(() => _selectedTech = sel ? null : tech),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFDBEAFE) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: sel ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0), width: sel ? 2 : 1),
        ),
        child: Row(children: [
          CircleAvatar(
            backgroundColor: sel ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
            child: Text(tech.name[0], style: TextStyle(color: sel ? Colors.white : const Color(0xFF475569), fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tech.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(tech.specialization, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
          ])),
          if (sel) const Icon(Icons.check_circle_rounded, color: Color(0xFF2563EB)),
        ]),
      ),
    );
  }

  Widget _photoBtn(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 100,
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: const Color(0xFF94A3B8), size: 28),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}
