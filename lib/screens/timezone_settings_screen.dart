import 'package:flutter/material.dart';
import '../services/wib_time_helper.dart';

/// Halaman pengaturan zona waktu Indonesia.
/// Admin bisa memilih WIB, WITA, atau WIT secara manual.
class TimezoneSettingsScreen extends StatefulWidget {
  const TimezoneSettingsScreen({super.key});
  @override
  State<TimezoneSettingsScreen> createState() => _TimezoneSettingsScreenState();
}

class _TimezoneSettingsScreenState extends State<TimezoneSettingsScreen> {
  late IndonesiaTimezone _selected;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selected = WibTimeHelper.current;
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    await WibTimeHelper.setTimezone(_selected);
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ Zona waktu diubah ke ${_selected.shortLabel}'),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
      Navigator.pop(context, true); // return true agar parent bisa refresh
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentTime = WibTimeHelper.now();
    final previewTime = DateTime.now().toUtc().add(_selected.offset);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Pengaturan Zona Waktu',
            style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          // ─── Header Info ───────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1D4ED8), Color(0xFF1E40AF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1D4ED8).withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.schedule, color: Colors.white, size: 32),
              ),
              const SizedBox(height: 14),
              const Text('Zona Waktu Aktif',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 4),
              Text(WibTimeHelper.current.label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                WibTimeHelper.format(currentTime),
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ]),
          ),
          const SizedBox(height: 24),

          // ─── Info Card ─────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline, color: Color(0xFF2563EB), size: 20),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Pilih zona waktu sesuai lokasi toko Anda. '
                  'Semua jam di aplikasi (invoice, laporan, nota) '
                  'akan mengikuti zona waktu yang dipilih.',
                  style: TextStyle(color: Color(0xFF1E40AF), fontSize: 12, height: 1.5),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),

          // ─── Pilihan Timezone ───────────────────────────────────────
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Pilih Zona Waktu',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B))),
          ),
          const SizedBox(height: 12),

          ...IndonesiaTimezone.values.map((tz) => _timezoneCard(tz, previewTime)),

          const SizedBox(height: 24),

          // ─── Preview Waktu ─────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.preview, color: Color(0xFF64748B), size: 18),
                SizedBox(width: 8),
                Text('Preview Waktu',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF1E293B))),
              ]),
              const SizedBox(height: 12),
              _previewRow('Zona dipilih', _selected.shortLabel),
              _previewRow('Offset', _selected.offsetString),
              _previewRow(
                'Jam sekarang',
                '${previewTime.hour.toString().padLeft(2, '0')}:'
                '${previewTime.minute.toString().padLeft(2, '0')}:'
                '${previewTime.second.toString().padLeft(2, '0')} '
                '${_selected.shortLabel}',
              ),
            ]),
          ),
          const SizedBox(height: 32),

          // ─── Tombol Simpan ─────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_rounded),
              label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Pengaturan'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 3,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }

  Widget _timezoneCard(IndonesiaTimezone tz, DateTime preview) {
    final isSelected = _selected == tz;
    final isCurrent = WibTimeHelper.current == tz;
    final time = DateTime.now().toUtc().add(tz.offset);

    return GestureDetector(
      onTap: () => setState(() => _selected = tz),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF2563EB)
                : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.1),
                  blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Row(children: [
          // Radio indicator
          Container(
            width: 24, height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected
                  ? const Color(0xFF2563EB)
                  : Colors.white,
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF2563EB)
                    : const Color(0xFFCBD5E1),
                width: 2,
              ),
            ),
            child: isSelected
                ? const Icon(Icons.check, color: Colors.white, size: 14)
                : null,
          ),
          const SizedBox(width: 14),
          // Info
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Row(children: [
                Text(tz.shortLabel,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isSelected
                            ? const Color(0xFF1E40AF)
                            : const Color(0xFF0F172A))),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFDBEAFE)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('UTC${tz.offsetString}',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? const Color(0xFF2563EB)
                              : const Color(0xFF64748B))),
                ),
                if (isCurrent) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Aktif',
                        style: TextStyle(
                            color: Color(0xFF16A34A),
                            fontSize: 9,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ]),
              const SizedBox(height: 4),
              Text(tz.description,
                  style: const TextStyle(
                      color: Color(0xFF64748B), fontSize: 11)),
            ]),
          ),
          // Preview time
          Text(
            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: isSelected
                  ? const Color(0xFF2563EB)
                  : const Color(0xFF94A3B8),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _previewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
        Text(label,
            style: const TextStyle(
                color: Color(0xFF64748B), fontSize: 13)),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: Color(0xFF0F172A))),
      ]),
    );
  }
}
