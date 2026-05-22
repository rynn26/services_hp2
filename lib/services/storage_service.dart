import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Service untuk upload/delete foto ke Supabase Storage
/// Bucket: 'service-photos' (harus dibuat di Supabase Dashboard → Storage)
class StorageService {
  static final _client = Supabase.instance.client;
  static const _bucket = 'service-photos';

  /// Upload file gambar ke Supabase Storage.
  /// Return: public URL gambar, atau null jika gagal.
  static Future<String?> uploadPhoto(String localPath, {String folder = 'services'}) async {
    try {
      final file      = File(localPath);
      final ext       = localPath.split('.').last.toLowerCase();
      final fileName  = '${folder}/${const Uuid().v4()}.$ext';
      final mimeType  = ext == 'png' ? 'image/png' : 'image/jpeg';

      await _client.storage.from(_bucket).upload(
        fileName,
        file,
        fileOptions: FileOptions(contentType: mimeType, upsert: false),
      );

      final url = _client.storage.from(_bucket).getPublicUrl(fileName);
      return url;
    } catch (e) {
      // Upload gagal — kembalikan null, caller boleh tetap simpan tanpa foto
      return null;
    }
  }

  /// Hapus foto dari Storage berdasarkan URL-nya.
  /// Aman dipanggil meski URL null atau bukan dari bucket ini.
  static Future<void> deletePhoto(String? url) async {
    if (url == null || url.isEmpty) return;
    try {
      // Ekstrak path dari URL public
      // Format URL: https://<project>.supabase.co/storage/v1/object/public/<bucket>/<path>
      final uri  = Uri.tryParse(url);
      if (uri == null) return;
      final segments = uri.pathSegments;
      // cari index setelah bucket name
      final bucketIdx = segments.indexOf(_bucket);
      if (bucketIdx < 0 || bucketIdx + 1 >= segments.length) return;
      final filePath = segments.sublist(bucketIdx + 1).join('/');
      await _client.storage.from(_bucket).remove([filePath]);
    } catch (_) {}
  }
}
