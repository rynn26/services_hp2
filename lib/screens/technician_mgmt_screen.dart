import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/technician_model.dart';
import '../services/database_service.dart';

class TechnicianMgmtScreen extends StatefulWidget {
  const TechnicianMgmtScreen({super.key});

  @override
  State<TechnicianMgmtScreen> createState() => _TechnicianMgmtScreenState();
}

class _TechnicianMgmtScreenState extends State<TechnicianMgmtScreen> {
  List<TechnicianModel> _technicians = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    _technicians = await DatabaseService.instance.getAllTechnicians();
    setState(() => _isLoading = false);
  }

  void _showAddDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final specCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah Teknisi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Teknisi *', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Nomor WhatsApp', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: specCtrl, decoration: const InputDecoration(labelText: 'Spesialisasi (contoh: Android, Apple)', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty) return;
              final tech = TechnicianModel(
                id: const Uuid().v4(),
                name: nameCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
                specialization: specCtrl.text.trim(),
                isActive: true,
              );
              await DatabaseService.instance.addTechnician(tech);
              if (mounted) {
                Navigator.pop(context);
                await _load();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('✅ Teknisi ${tech.name} ditambahkan'), backgroundColor: const Color(0xFF16A34A)),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), foregroundColor: Colors.white),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _deactivate(TechnicianModel tech) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Nonaktifkan Teknisi?'),
        content: Text('Teknisi "${tech.name}" tidak akan muncul lagi untuk tugas baru.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: const Text('Nonaktifkan')),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseService.instance.deactivateTechnician(tech.id);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)), onPressed: () => Navigator.pop(context)),
        title: const Text('Manajemen Teknisi', style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.person_add, color: Color(0xFF1E293B)), onPressed: _showAddDialog),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _technicians.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.engineering_outlined, size: 64, color: Color(0xFFCBD5E1)),
                      const SizedBox(height: 16),
                      const Text('Belum ada teknisi', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16)),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _showAddDialog,
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah Teknisi'),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), foregroundColor: Colors.white),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _technicians.length,
                    itemBuilder: (_, i) {
                      final tech = _technicians[i];
                      final colors = [
                        const Color(0xFF2563EB),
                        const Color(0xFF16A34A),
                        const Color(0xFFD97706),
                        const Color(0xFFDC2626),
                        const Color(0xFF7C3AED),
                      ];
                      final avatarColor = colors[i % colors.length];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: avatarColor.withValues(alpha: 0.1),
                              child: Text(tech.name[0], style: TextStyle(color: avatarColor, fontSize: 24, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(tech.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  if (tech.specialization.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: avatarColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                                      child: Text(tech.specialization, style: TextStyle(color: avatarColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                  if (tech.phone.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Row(children: [
                                      const Icon(Icons.phone_outlined, size: 12, color: Color(0xFF94A3B8)),
                                      const SizedBox(width: 4),
                                      Text(tech.phone, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                                    ]),
                                  ],
                                ],
                              ),
                            ),
                            PopupMenuButton(
                              icon: const Icon(Icons.more_vert, color: Color(0xFF94A3B8)),
                              itemBuilder: (_) => [
                                const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.person_off_outlined, color: Colors.red), SizedBox(width: 8), Text('Nonaktifkan', style: TextStyle(color: Colors.red))])),
                              ],
                              onSelected: (v) { if (v == 'delete') _deactivate(tech); },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        backgroundColor: const Color(0xFF0F172A),
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
    );
  }
}
