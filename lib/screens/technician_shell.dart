import 'package:flutter/material.dart';
import 'technician_dashboard_screen.dart';
import 'technician_scan_screen.dart';
import 'tracking_screen.dart';
import 'parts_screen.dart';
import 'add_service_screen.dart';
import 'login_screen.dart';
import '../services/session_service.dart';

/// Shell Teknisi — Tema Kuning/Amber
class TechnicianShell extends StatefulWidget {
  const TechnicianShell({super.key});
  @override
  State<TechnicianShell> createState() => _TechnicianShellState();
}

class _TechnicianShellState extends State<TechnicianShell> {
  int _currentIndex = 0;
  String _userName = 'Teknisi';

  static const _yellow   = Color(0xFFF59E0B);
  static const _yellowDk = Color(0xFFD97706);
  static const _yellowLt = Color(0xFFFEF3C7);

  final List<Widget> _pages = const [
    TechnicianDashboardScreen(),
    TechnicianScanScreen(),
    TrackingScreen(),
    PartsScreen(),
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
        content: Text('Anda akan keluar dari akun $_userName.'),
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
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    }
  }

  Widget _buildNavItem(int index, IconData outlineIcon, IconData solidIcon, String label) {
    final isSelected = _currentIndex == index;
    final color = isSelected ? _yellowDk : const Color(0xFF64748B);
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _currentIndex = index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 44,
              child: Icon(
                isSelected ? solidIcon : outlineIcon,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanNavItem(int index) {
    final isSelected = _currentIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _currentIndex = index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 44,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected ? _yellowDk : const Color(0xFFFFF7ED),
                    shape: BoxShape.circle,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: _yellowDk.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            )
                          ]
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            )
                          ],
                    border: Border.all(
                      color: isSelected ? _yellowDk : const Color(0xFFFFEDD5),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    color: isSelected ? Colors.white : _yellowDk,
                    size: 20,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Scan QR',
              style: TextStyle(
                color: isSelected ? _yellowDk : const Color(0xFF64748B),
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: _yellow), useMaterial3: true),
      child: Scaffold(
        body: IndexedStack(index: _currentIndex, children: _pages),
        floatingActionButton: _currentIndex != 1
            ? FloatingActionButton(
                heroTag: 'addServiceTech',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddServiceScreen()),
                ),
                backgroundColor: _yellowDk,
                tooltip: 'Tambah Servis',
                child: const Icon(Icons.add, color: Colors.white),
              )
            : null,
        bottomNavigationBar: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // User bar - Elegant & Floating
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: _yellowLt, borderRadius: BorderRadius.circular(6)),
                      child: const Icon(Icons.engineering, color: _yellowDk, size: 14),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Teknisi: $_userName',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF475569), fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: _logout,
                      borderRadius: BorderRadius.circular(4),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.logout_rounded, size: 12, color: Colors.red),
                            SizedBox(width: 4),
                            Text(
                              'Keluar',
                              style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Floating Bottom Nav Bar
              Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(0, Icons.home_outlined, Icons.home_rounded, 'Dashboard'),
                    _buildScanNavItem(1),
                    _buildNavItem(2, Icons.build_outlined, Icons.build_rounded, 'Servis'),
                    _buildNavItem(3, Icons.inventory_2_outlined, Icons.inventory_2_rounded, 'Parts'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
