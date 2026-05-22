/// ============================================================
/// KONFIGURASI SUPABASE — Barokah Cell
/// ============================================================

class SupabaseConfig {
  static const String url = 'https://duxadatvzxjoaruhevmf.supabase.co';

  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImR1eGFkYXR2enhqb2FydWhldm1mIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzg4Mjg4NDAsImV4cCI6MjA5NDQwNDg0MH0.2BnADArlq-2sG95eHqsAjMmH6KwWNUi6Bp344WKlOGE';

  static bool get isConfigured =>
      url.startsWith('https://') && url.contains('.supabase.co');
}
