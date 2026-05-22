import 'dart:typed_data';
import 'package:flutter/services.dart';

/// Native Android Bluetooth Print Service
/// Menggunakan MethodChannel langsung ke Kotlin — lebih reliable dari plugin pihak ketiga
/// Support: semua printer thermal Bluetooth (Secure & Insecure RFCOMM)
class NativeBtPrint {
  static const _ch = MethodChannel('com.fixitpro.servis/bt_print');

  /// Koneksikan ke printer via MAC address
  /// Return: true jika berhasil terhubung
  static Future<bool> connect(String macAddress) async {
    try {
      final result = await _ch.invokeMethod<bool>('connect', {'address': macAddress});
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Kirim raw ESC/POS bytes ke printer yang sudah terhubung
  /// Chunking & flush dilakukan di sisi Kotlin untuk keandalan maksimal
  /// Return: true jika semua data terkirim
  static Future<bool> printBytes(List<int> bytes) async {
    try {
      final result = await _ch.invokeMethod<bool>('print', {
        'bytes': Uint8List.fromList(bytes),
      });
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Putuskan koneksi Bluetooth
  static Future<void> disconnect() async {
    try {
      await _ch.invokeMethod('disconnect');
    } catch (_) {}
  }
}
