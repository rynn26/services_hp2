import 'package:shared_preferences/shared_preferences.dart';

/// Zona waktu Indonesia yang didukung.
enum IndonesiaTimezone {
  wib,   // UTC+7 — Jakarta, Bandung, Surabaya
  wita,  // UTC+8 — Makassar, Bali, Pontianak
  wit,   // UTC+9 — Jayapura, Ambon, Manokwari
}

extension IndonesiaTimezoneExt on IndonesiaTimezone {
  String get label {
    switch (this) {
      case IndonesiaTimezone.wib:  return 'WIB (UTC+7)';
      case IndonesiaTimezone.wita: return 'WITA (UTC+8)';
      case IndonesiaTimezone.wit:  return 'WIT (UTC+9)';
    }
  }

  String get shortLabel {
    switch (this) {
      case IndonesiaTimezone.wib:  return 'WIB';
      case IndonesiaTimezone.wita: return 'WITA';
      case IndonesiaTimezone.wit:  return 'WIT';
    }
  }

  String get description {
    switch (this) {
      case IndonesiaTimezone.wib:  return 'Jakarta, Bandung, Surabaya, Medan';
      case IndonesiaTimezone.wita: return 'Makassar, Bali, Pontianak, Banjarmasin';
      case IndonesiaTimezone.wit:  return 'Jayapura, Ambon, Manokwari';
    }
  }

  int get offsetHours {
    switch (this) {
      case IndonesiaTimezone.wib:  return 7;
      case IndonesiaTimezone.wita: return 8;
      case IndonesiaTimezone.wit:  return 9;
    }
  }

  Duration get offset => Duration(hours: offsetHours);

  String get offsetString => '+0$offsetHours:00';

  static IndonesiaTimezone fromKey(String key) {
    switch (key) {
      case 'wita': return IndonesiaTimezone.wita;
      case 'wit':  return IndonesiaTimezone.wit;
      default:     return IndonesiaTimezone.wib;
    }
  }
}

/// Helper utilitas untuk Timezone Indonesia.
///
/// Mendukung WIB (UTC+7), WITA (UTC+8), dan WIT (UTC+9).
/// Timezone bisa diatur manual lewat [setTimezone] dan disimpan
/// secara persisten di SharedPreferences.
class WibTimeHelper {
  WibTimeHelper._();

  static const _prefKey = 'app_timezone';

  /// Timezone aktif saat ini (default: WIB)
  static IndonesiaTimezone _current = IndonesiaTimezone.wib;
  static IndonesiaTimezone get current => _current;

  /// Inisialisasi — panggil sekali di main() sebelum runApp
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_prefKey) ?? 'wib';
    _current = IndonesiaTimezoneExt.fromKey(key);
  }

  /// Ubah timezone dan simpan ke preferences
  static Future<void> setTimezone(IndonesiaTimezone tz) async {
    _current = tz;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, tz.name);
  }

  /// Offset aktif berdasarkan timezone yang dipilih
  static Duration get _offset => _current.offset;

  /// Dapatkan waktu sekarang di timezone yang dipilih.
  static DateTime now() {
    final utcNow = DateTime.now().toUtc();
    return utcNow.add(_offset);
  }

  /// Konversi DateTime apapun ke timezone yang dipilih.
  static DateTime toLocal(DateTime dt) {
    final utc = dt.toUtc();
    return utc.add(_offset);
  }

  /// ISO8601 string dengan offset timezone yang dipilih.
  /// Contoh: 2026-05-19T15:10:00+07:00
  static String nowIso8601() {
    final local = now();
    final iso = local.toIso8601String();
    final clean = iso.endsWith('Z') ? iso.substring(0, iso.length - 1) : iso;
    return '$clean${_current.offsetString}';
  }

  /// Konversi ISO8601 string dari database ke DateTime lokal untuk display.
  static DateTime parseToLocal(String iso8601) {
    final dt = DateTime.parse(iso8601);
    return toLocal(dt);
  }

  /// Format DateTime ke string human-readable.
  /// Contoh: "19 Mei 2026, 15:10 WIB"
  static String format(DateTime dt) {
    final local = toLocal(dt);
    final months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final d = local.day.toString().padLeft(2, '0');
    final m = months[local.month];
    final y = local.year;
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d $m $y, $h:$min ${_current.shortLabel}';
  }
}
