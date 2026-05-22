import 'package:url_launcher/url_launcher.dart';

/// Layanan WhatsApp Notification via deep link
class WhatsappService {
  /// Format nomor WA (hapus 0 di depan, tambah 62)
  static String _formatPhone(String phone) {
    String p = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (p.startsWith('0')) p = '62${p.substring(1)}';
    if (!p.startsWith('62')) p = '62$p';
    return p;
  }

  /// Buka WhatsApp dengan pesan yang sudah diformulasi
  static Future<void> sendMessage(String phone, String message) async {
    final encoded = Uri.encodeComponent(message);
    final formatted = _formatPhone(phone);
    final uri = Uri.parse('https://wa.me/$formatted?text=$encoded');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // ─── Template Pesan ──────────────────────────────────────────────────────────

  static Future<void> notifikasiDiterima({
    required String phone,
    required String customerName,
    required String deviceBrand,
    required String deviceType,
    required String invoiceNumber,
    required String estimatedCost,
  }) => sendMessage(phone, '''
Halo *$customerName*! 👋

Perangkat Anda telah kami terima:

📱 *${deviceBrand} ${deviceType}*
📋 No. Invoice: *$invoiceNumber*
💰 Estimasi biaya: *Rp $estimatedCost*

Kami akan segera melakukan pengecekan dan menginformasikan hasilnya kepada Anda.

_Barokah Cell - Solusi Servis HP Terpercaya_
''');

  static Future<void> notifikasiSelesai({
    required String phone,
    required String customerName,
    required String deviceBrand,
    required String deviceType,
    required String invoiceNumber,
    required String finalCost,
  }) => sendMessage(phone, '''
Halo *$customerName*! ✅

Kabar gembira! Perangkat Anda telah selesai diperbaiki:

📱 *${deviceBrand} ${deviceType}*
📋 No. Invoice: *$invoiceNumber*
💰 Biaya: *Rp $finalCost*

Perangkat sudah bisa diambil. Silakan datang ke toko kami. 🙏

_Barokah Cell - Solusi Servis HP Terpercaya_
''');

  static Future<void> notifikasiSiapDiambil({
    required String phone,
    required String customerName,
    required String deviceBrand,
    required String deviceType,
    required String invoiceNumber,
  }) => sendMessage(phone, '''
Halo *$customerName*! 🔔

Peringatan: HP Anda sudah selesai diperbaiki namun belum diambil:

📱 *${deviceBrand} ${deviceType}*
📋 No. Invoice: *$invoiceNumber*

Mohon segera diambil. Jika ada pertanyaan, hubungi kami. 😊

_Barokah Cell - Solusi Servis HP Terpercaya_
''');
}
