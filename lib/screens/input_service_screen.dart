import 'package:flutter/material.dart';

class InputServiceScreen extends StatefulWidget {
  const InputServiceScreen({super.key});

  @override
  State<InputServiceScreen> createState() => _InputServiceScreenState();
}

class _InputServiceScreenState extends State<InputServiceScreen> {
  String selectedBrand = 'Samsung';
  final List<String> brands = ['Samsung', 'Apple', 'Xiaomi', 'Oppo', 'Vivo', 'Realme'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1E293B)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Input Servis',
          style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Color(0xFF1E293B)),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Informasi Pelanggan
            _buildSectionTitle(Icons.person, 'Informasi Pelanggan'),
            const SizedBox(height: 12),
            _buildCard([
              _buildTextField('Nama Pelanggan', 'Contoh: Budi Santoso'),
              const SizedBox(height: 16),
              _buildTextField('WhatsApp', '+62 8123456789'),
            ]),
            const SizedBox(height: 24),

            // Informasi Perangkat
            _buildSectionTitle(Icons.smartphone, 'Informasi Perangkat'),
            const SizedBox(height: 12),
            _buildCard([
              Row(
                children: [
                  Expanded(
                    child: _buildDropdownField('Merek', selectedBrand, brands, (val) {
                      setState(() => selectedBrand = val!);
                    }),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTextField('Tipe', 'Galaxy S23'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildTextField('Nomor IMEI / Serial', '15 Digit IMEI'),
            ]),
            const SizedBox(height: 24),

            // Detail Perbaikan
            _buildSectionTitle(Icons.description, 'Detail Perbaikan'),
            const SizedBox(height: 12),
            _buildCard([
              _buildTextField('Deskripsi Masalah', 'Layar retak, mati total setelah jatuh', maxLines: 3),
              const SizedBox(height: 16),
              _buildTextField('Kondisi Fisik', 'Lecet pemakaian, backdoor mengelupas', maxLines: 3),
              const SizedBox(height: 16),
              _buildTextField('Estimasi Biaya (Rp)', '1.500.000'),
            ]),
            const SizedBox(height: 24),

            // Foto Sebelum
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSectionTitle(Icons.camera_alt, 'Foto Sebelum'),
                const Text('Opsional', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildPhotoPicker(),
                const SizedBox(width: 12),
                _buildPhotoPreview(),
              ],
            ),
            const SizedBox(height: 40),

            // Bottom Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDBEAFE),
                      foregroundColor: const Color(0xFF1E40AF),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.print_outlined),
                    label: const Text('Simpan & Print'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF2563EB), size: 20),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
      ],
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildTextField(String label, String hint, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
        const SizedBox(height: 8),
        TextField(
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFCBD5E1)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField(String label, String value, List<String> items, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              items: items.map((String item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(item),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoPicker() {
    return Expanded(
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0), style: BorderStyle.solid),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_upload_outlined, color: Color(0xFF94A3B8)),
            SizedBox(height: 8),
            Text('Pilih Foto', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoPreview() {
    return Expanded(
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              'https://images.unsplash.com/photo-1596209067630-6fd51149b010?q=80&w=1000&auto=format&fit=crop',
              height: 120,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
              child: const Icon(Icons.close, color: Colors.white, size: 14),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(16), bottomRight: Radius.circular(16)),
              ),
              child: const Column(
                children: [
                  Icon(Icons.assignment_outlined, color: Colors.white, size: 14),
                  Text('Preview Nota', style: TextStyle(color: Colors.white, fontSize: 8)),
                  Text('#SRV-2024-001', style: TextStyle(color: Colors.white, fontSize: 6)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
