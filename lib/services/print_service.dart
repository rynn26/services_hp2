import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:ui' as ui;
import '../models/service_model.dart';
import 'reports_service.dart'; // untuk TokoConfig
import 'wib_time_helper.dart';

class PrintService {
  static final _currency = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
  static final _dateFmt  = DateFormat('dd MMMM yyyy', 'id');
  static final _timeFmt  = DateFormat('HH:mm', 'id');

  /// Tampilkan dialog print nota
  static Future<void> printNota(ServiceModel service) async {
    final pdf = await _buildNotaPdf(service);
    await Printing.layoutPdf(
      onLayout: (_) => pdf.save(),
      name: 'Nota-${service.invoiceNumber}.pdf',
    );
  }

  /// Share nota sebagai file PDF
  static Future<void> shareNota(ServiceModel service) async {
    final pdf = await _buildNotaPdf(service);
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'Nota-${service.invoiceNumber}.pdf',
    );
  }

  static Future<pw.Document> _buildNotaPdf(ServiceModel service) async {
    final pdf = pw.Document();
    final now = WibTimeHelper.now();
    final qrBytes = await _generateQrBytes(service.invoiceNumber);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(80 * PdfPageFormat.mm, double.infinity, marginAll: 0),
        build: (ctx) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              // ── Header Toko ──
              pw.Text(TokoConfig.nama, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
              pw.Text(TokoConfig.tagline, style: const pw.TextStyle(fontSize: 10)),
              pw.Text(TokoConfig.alamat, style: const pw.TextStyle(fontSize: 9)),
              pw.Text('Telp: ${TokoConfig.telp}', style: const pw.TextStyle(fontSize: 9)),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 1, borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 4),

              // ── Info Nota ──
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('NOTA SERVIS', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                pw.Text(_dateFmt.format(now), style: const pw.TextStyle(fontSize: 9)),
              ]),
              pw.SizedBox(height: 2),
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('Invoice:', style: const pw.TextStyle(fontSize: 9)),
                pw.Text(service.invoiceNumber, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
              ]),
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('Jam:', style: const pw.TextStyle(fontSize: 9)),
                pw.Text(_timeFmt.format(now), style: const pw.TextStyle(fontSize: 9)),
              ]),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 4),

              // ── Data Customer ──
              pw.Align(alignment: pw.Alignment.centerLeft, child: pw.Text('DATA CUSTOMER', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
              pw.SizedBox(height: 4),
              _notaRow('Nama',  service.customerName),
              _notaRow('No. WA', service.customerPhone),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 4),

              // ── Data Perangkat ──
              pw.Align(alignment: pw.Alignment.centerLeft, child: pw.Text('DATA PERANGKAT', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
              pw.SizedBox(height: 4),
              _notaRow('Merk',    service.deviceBrand),
              _notaRow('Tipe',    service.deviceType),
              _notaRow('Teknisi', service.technicianName ?? '-'),
              pw.SizedBox(height: 6),
              pw.Align(alignment: pw.Alignment.centerLeft, child: pw.Text('Keluhan:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
              pw.Align(alignment: pw.Alignment.centerLeft, child: pw.Text(service.complaint, style: const pw.TextStyle(fontSize: 9))),
              pw.SizedBox(height: 4),
              pw.Align(alignment: pw.Alignment.centerLeft, child: pw.Text('Kondisi Fisik:', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
              pw.Align(alignment: pw.Alignment.centerLeft, child: pw.Text(service.physicalCondition, style: const pw.TextStyle(fontSize: 9))),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 4),

              // ── Estimasi Biaya ──
              pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('Estimasi Biaya:', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                pw.Text(_currency.format(service.estimatedCost), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
              ]),
              if (service.downPayment > 0) ...[
                pw.SizedBox(height: 2),
                pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                  pw.Text('Uang Muka / DP:', style: const pw.TextStyle(fontSize: 9)),
                  pw.Text(_currency.format(service.downPayment), style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                ]),
                pw.SizedBox(height: 2),
                pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                  pw.Text('Sisa Pembayaran:', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                  pw.Text(_currency.format((service.estimatedCost - service.downPayment).clamp(0.0, double.infinity)), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                ]),
              ],
              pw.SizedBox(height: 4),
              pw.Text('*Biaya bisa berubah sesuai kondisi setelah pengecekan', style: const pw.TextStyle(fontSize: 7)),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 1, borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 8),

              // ── QR Code ──
              pw.Text('Scan untuk tracking status servis:', style: const pw.TextStyle(fontSize: 9)),
              pw.SizedBox(height: 6),
              pw.Center(child: pw.Image(pw.MemoryImage(qrBytes), width: 80, height: 80)),
              pw.SizedBox(height: 4),
              pw.Text(service.invoiceNumber, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 12),
              pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
              pw.SizedBox(height: 4),

              // ── Footer ──
              pw.Text('Garansi Servis ${service.warrantyDays} Hari', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
              pw.Text('Terima kasih atas kepercayaan Anda!', style: const pw.TextStyle(fontSize: 9)),
              pw.SizedBox(height: 4),
              pw.Text('${TokoConfig.nama} - ${TokoConfig.tagline}', style: const pw.TextStyle(fontSize: 8)),
            ],
          ),
        ),
      ),
    );

    return pdf;
  }

  static pw.Widget _notaRow(String label, String value) => pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.SizedBox(width: 60, child: pw.Text('$label:', style: const pw.TextStyle(fontSize: 9))),
      pw.Expanded(child: pw.Text(value, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
    ],
  );

  /// Generate QR PNG bytes untuk di-embed ke PDF
  static Future<Uint8List> _generateQrBytes(String data) async {
    final qrPainter = QrPainter(
      data: data,
      version: QrVersions.auto,
      gapless: true,
      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: ui.Color(0xFF000000)),
      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: ui.Color(0xFF000000)),
    );
    final recorder = ui.PictureRecorder();
    final canvas   = ui.Canvas(recorder);
    const size = 200.0;
    qrPainter.paint(canvas, const ui.Size(size, size));
    final picture  = recorder.endRecording();
    final img      = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }
}
