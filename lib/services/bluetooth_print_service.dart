import 'dart:convert';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart';
import '../models/service_model.dart';
import 'reports_service.dart';
import 'wib_time_helper.dart';

/// ESC/POS Bluetooth Thermal Print Service
/// Support: kertas 58mm & 80mm, semua printer thermal Bluetooth (SPP)
class BluetoothPrintService {
  static final _currency = NumberFormat.currency(locale: 'id', symbol: 'Rp', decimalDigits: 0);
  static final _dateFmt  = DateFormat('dd/MM/yyyy HH:mm', 'id');

  static Future<List<int>> buildNotaBytes(ServiceModel service, {int paperMm = 58}) async {
    // CapabilityProfile.load() sudah default ke 'default' profile
    final profile = await CapabilityProfile.load();

    final generator = Generator(paperMm <= 58 ? PaperSize.mm58 : PaperSize.mm80, profile);
    var bytes = <int>[];

    final maxChar = paperMm <= 58 ? 32 : 48;
    final divider = '=' * maxChar;
    final line    = '-' * maxChar;

    // TIDAK pakai reset() — ESC @ sering crash/freeze printer murah China
    // Cukup pastikan byte pertama adalah inisialisasi ESC/POS minimal

    // ── Header Toko ──
    bytes += generator.text(
      _sanitize(TokoConfig.nama.toUpperCase()),
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.text(
      _sanitize(TokoConfig.tagline),
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.text(
      _sanitize(_wrapText(TokoConfig.alamat, maxChar)),
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.text(
      'Telp: ${TokoConfig.telp}',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.text(divider);

    // ── Identitas Nota ──
    bytes += generator.text('NOTA SERVIS', styles: const PosStyles(align: PosAlign.center, bold: true));
    bytes += generator.text(_dateFmt.format(WibTimeHelper.now()), styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text(line);
    bytes += generator.text('Invoice: ${service.invoiceNumber}', styles: const PosStyles(bold: true));
    bytes += generator.text(line);

    // ── Data Customer ──
    bytes += generator.text('DATA CUSTOMER', styles: const PosStyles(bold: true));
    bytes += generator.text('Nama  : ${_sanitize(_clip(service.customerName, maxChar - 8))}');
    bytes += generator.text('No.WA : ${service.customerPhone}');
    bytes += generator.text(line);

    // ── Data Perangkat ──
    bytes += generator.text('DATA PERANGKAT', styles: const PosStyles(bold: true));
    bytes += generator.text('Merk    : ${_sanitize(_clip(service.deviceBrand, maxChar - 10))}');
    bytes += generator.text('Tipe    : ${_sanitize(_clip(service.deviceType, maxChar - 10))}');
    bytes += generator.text('Teknisi : ${_sanitize(_clip(service.technicianName ?? '-', maxChar - 10))}');
    bytes += generator.text(line);
    bytes += generator.text('Keluhan:');
    bytes += generator.text(_sanitize(_clip(service.complaint, maxChar)));
    bytes += generator.text('Kondisi:');
    bytes += generator.text(_sanitize(_clip(service.physicalCondition, maxChar)));
    bytes += generator.text(line);

    // ── Biaya ──
    final estimasi = _currency.format(service.estimatedCost);
    bytes += generator.text('Estimasi Biaya:', styles: const PosStyles(bold: true));
    bytes += generator.text(estimasi, styles: const PosStyles(align: PosAlign.right, bold: true));
    if (service.finalCost != null) {
      bytes += generator.text('Biaya Final:', styles: const PosStyles(bold: true));
      bytes += generator.text(_currency.format(service.finalCost), styles: const PosStyles(align: PosAlign.right, bold: true));
    }
    bytes += generator.text('*Dapat berubah sesuai pengecekan');
    bytes += generator.text(line);

    // ── Status & Garansi ──
    bytes += generator.text('Status  : ${_sanitize(service.status.label)}');
    bytes += generator.text('Garansi : ${service.warrantyDays} Hari');
    bytes += generator.text(divider);

    // ── Footer ──
    bytes += generator.text('Terima kasih!', styles: const PosStyles(align: PosAlign.center, bold: true));
    bytes += generator.text(_sanitize(TokoConfig.nama), styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text('WA: ${TokoConfig.wa}', styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text(divider);

    // Feed 6 baris agar nota keluar sepenuhnya dari printer
    // TIDAK pakai cut() — hanya printer dengan auto-cutter yang support GS V
    // Printer tanpa cutter (RPP02N, ZJ-8000, dsb) akan freeze jika dapat GS V
    bytes += generator.feed(6);

    return bytes;
  }

  /// Sanitasi karakter: ganti karakter non-ASCII agar printer tidak bingung
  /// Huruf berdiakritik umum Bahasa Indonesia dikonversi ke ASCII terdekat
  static String _sanitize(String s) {
    // Mapping karakter umum Indonesia ke ASCII
    const map = {
      'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a',
      'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
      'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
      'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o',
      'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
      'Á': 'A', 'É': 'E', 'Í': 'I', 'Ó': 'O', 'Ú': 'U',
      '\u2019': "'",  // curly apostrophe → straight
      '\u201c': '"', '\u201d': '"',  // curly quotes
      '\u2013': '-', '\u2014': '-',  // en-dash, em-dash
    };
    String result = s;
    map.forEach((k, v) => result = result.replaceAll(k, v));

    // Buang karakter yang benar-benar tidak bisa di-encode
    final encoded = latin1.encode(result.replaceAll(RegExp(r'[^\x00-\xFF]'), '?'));
    return latin1.decode(encoded);
  }

  /// Potong string agar tidak overflow lebar kertas
  static String _clip(String s, int max) =>
      s.length > max ? s.substring(0, max) : s;

  /// Wrap teks panjang ke multiple baris
  static String _wrapText(String text, int width) {
    if (text.length <= width) return text;
    final words = text.split(' ');
    final lines = <String>[];
    var current = '';
    for (final word in words) {
      if (current.isEmpty) {
        current = word;
      } else if ('$current $word'.length <= width) {
        current += ' $word';
      } else {
        lines.add(current);
        current = word;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines.join('\n');
  }
}
