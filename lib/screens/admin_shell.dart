import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'tracking_screen.dart';
import 'customers_screen.dart';
import 'parts_screen.dart';
import 'reports_screen.dart';
import 'history_screen.dart';
import 'add_service_screen.dart';
import 'scan_qr_screen.dart';
import 'technician_mgmt_screen.dart';
import 'timezone_settings_screen.dart';
import 'warranty_screen.dart';
import 'login_screen.dart';
import '../services/session_service.dart';
import '../services/wib_time_helper.dart';

/// Shell Admin — Tema Biru
/// Bottom Nav: Home, Repair, Parts, Laporan, Lainnya
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _currentIndex = 0;
  String _userName = 'Admin';

  static const _blue   = Color(0xFF1D4ED8);
  static const _blueLt = Color(0xFFDBEAFE);

  // Hanya 4 halaman utama yang di-cache lewat IndexedStack
  final List<Widget> _pages = const [
    DashboardScreen(),
    TrackingScreen(),
    PartsScreen(),
    ReportsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final name = await SessionService.getName();
    if (mounted) setState(() => _userName = name);
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text('Anda akan keluar dari aplikasi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await SessionService.clearSession();
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    }
  }

  // ── Menu Lainnya — Bottom Sheet ───────────────────────────────
  void _showMoreMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Handle bar
          const SizedBox(height: 12),
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Title
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Icon(Icons.apps_rounded, color: _blue, size: 22),
              SizedBox(width: 10),
              Text('Menu Lainnya',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
            ]),
          ),
          const SizedBox(height: 16),

          // Menu items
          _moreMenuItem(
            icon: Icons.people_rounded,
            label: 'Data Pelanggan',
            subtitle: 'Lihat riwayat servis pelanggan',
            color: const Color(0xFF7C3AED),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomersScreen()));
            },
          ),
          _moreMenuItem(
            icon: Icons.history_rounded,
            label: 'Riwayat Servis',
            subtitle: 'Semua servis yang pernah masuk',
            color: const Color(0xFF0891B2),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()));
            },
          ),
          _moreMenuItem(
            icon: Icons.engineering_rounded,
            label: 'Kelola Teknisi',
            subtitle: 'Tambah, edit, atau hapus teknisi',
            color: const Color(0xFFD97706),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const TechnicianMgmtScreen()));
            },
          ),
          _moreMenuItem(
            icon: Icons.verified_user_rounded,
            label: 'Cek Garansi',
            subtitle: 'Cek status garansi via invoice',
            color: const Color(0xFF16A34A),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const WarrantyScreen()));
            },
          ),
          _moreMenuItem(
            icon: Icons.schedule_rounded,
            label: 'Zona Waktu',
            subtitle: 'Saat ini: ${WibTimeHelper.current.shortLabel} (UTC${WibTimeHelper.current.offsetString})',
            color: const Color(0xFF2563EB),
            onTap: () async {
              Navigator.pop(context);
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const TimezoneSettingsScreen()),
              );
              if (changed == true && mounted) setState(() {});
            },
          ),

          // Logout
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(height: 24),
          ),
          _moreMenuItem(
            icon: Icons.logout_rounded,
            label: 'Keluar',
            subtitle: 'Logout dari akun $_userName',
            color: const Color(0xFFDC2626),
            onTap: () {
              Navigator.pop(context);
              _logout();
            },
          ),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }

  Widget _moreMenuItem({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
      trailing: const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1)),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: _blue), useMaterial3: true),
      child: Scaffold(
        body: IndexedStack(index: _currentIndex, children: _pages),
        floatingActionButton: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingActionButton.small(
              heroTag: 'scanQr',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanQrScreen())),
              backgroundColor: Colors.white,
              tooltip: 'Scan QR Nota',
              elevation: 2,
              child: const Icon(Icons.qr_code_scanner, color: _blue),
            ),
            const SizedBox(height: 8),
            FloatingActionButton(
              heroTag: 'addService',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddServiceScreen())),
              backgroundColor: _blue,
              tooltip: 'Tambah Servis Baru',
              child: const Icon(Icons.add, color: Colors.white),
            ),
          ],
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // User bar — selalu terlihat
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: const Color(0xFFF8FAFC),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: _blueLt, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.admin_panel_settings, color: _blue, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text('Login: $_userName', style: const TextStyle(fontSize: 12, color: Color(0xFF475569), fontWeight: FontWeight.w500))),
                TextButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout, size: 14, color: Colors.red),
                  label: const Text('Keluar', style: TextStyle(color: Colors.red, fontSize: 12)),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(60, 28)),
                ),
              ]),
            ),
            NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (i) {
                if (i == 4) {
                  // Tab "Lainnya" → buka bottom sheet
                  _showMoreMenu();
                } else {
                  setState(() => _currentIndex = i);
                }
              },
              backgroundColor: Colors.white,
              indicatorColor: _blueLt,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: _blue), label: 'Home'),
                NavigationDestination(icon: Icon(Icons.build_outlined), selectedIcon: Icon(Icons.build, color: _blue), label: 'Repair'),
                NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2, color: _blue), label: 'Parts'),
                NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart, color: _blue), label: 'Laporan'),
                NavigationDestination(icon: Icon(Icons.menu_rounded), selectedIcon: Icon(Icons.menu_rounded, color: _blue), label: 'Lainnya'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
