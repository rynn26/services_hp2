import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'config/supabase_config.dart';
import 'screens/splash_screen.dart';
import 'providers/service_provider.dart';
import 'providers/parts_provider.dart';
import 'services/wib_time_helper.dart';

void main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  // Pertahankan native splash sampai app siap
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Inisialisasi locale Indonesia untuk DateFormat('id')
  await initializeDateFormatting('id', null);

  // Inisialisasi timezone setting (WIB/WITA/WIT)
  await WibTimeHelper.init();

  // Cek apakah Supabase sudah dikonfigurasi
  if (!SupabaseConfig.isConfigured) {
    runApp(const _UnconfiguredApp());
    return;
  }

  // Inisialisasi Supabase
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ServiceProvider()..loadAll()),
        ChangeNotifierProvider(create: (_) => PartsProvider()..load()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Barokah Cell',
      debugShowCheckedModeBanner: false,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1D4ED8),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      home: const SplashScreen(),
    );
  }
}

/// Tampilan saat Supabase belum dikonfigurasi — lebih baik dari crash
class _UnconfiguredApp extends StatelessWidget {
  const _UnconfiguredApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Barokah Cell',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.settings_outlined, color: Colors.amber, size: 80),
                const SizedBox(height: 24),
                const Text(
                  'Barokah Cell',
                  style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text('Konfigurasi Dibutuhkan', style: TextStyle(color: Colors.amber, fontSize: 16)),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('⚙️ Langkah Konfigurasi:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                      SizedBox(height: 16),
                      Text('1. Buka file:\n   lib/config/supabase_config.dart', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, height: 1.6)),
                      SizedBox(height: 8),
                      Text('2. Isi url dengan URL project Supabase Anda\n   (format: https://xxx.supabase.co)', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, height: 1.6)),
                      SizedBox(height: 8),
                      Text('3. Isi anonKey dengan Anon Key dari:\n   Project Settings → API', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, height: 1.6)),
                      SizedBox(height: 8),
                      Text('4. Jalankan SQL schema di Supabase SQL Editor', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, height: 1.6)),
                      SizedBox(height: 8),
                      Text('5. Restart aplikasi', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, height: 1.6)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
