import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'admin_shell.dart';
import 'technician_shell.dart';
import 'customer_tracking_screen.dart';
import '../services/session_service.dart';
import '../services/database_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // 0 = pilih role, 1 = form admin, 2 = form teknisi
  int _step = 0;
  bool _obscure = true;
  bool _isLoading = false;
  String? _errorMsg;

  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();

  // ─── Warna Tema ──────────────────────────────────────────────────────────────
  static const _adminBlue    = Color(0xFF1D4ED8);
  static const _adminBlueLt  = Color(0xFFEFF6FF);
  static const _adminBlueMd  = Color(0xFF2563EB);
  static const _techYellow   = Color(0xFFF59E0B);
  static const _techYellowLt = Color(0xFFFFFBEB);
  static const _techYellowDk = Color(0xFFD97706);

  @override
  void initState() {
    super.initState();
    _animCtrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectRole(int role) async {
    setState(() { _step = role; _errorMsg = null; });
    _animCtrl.reset();
    _animCtrl.forward();
  }

  void _back() {
    setState(() {
      _step = 0;
      _emailCtrl.clear();
      _passCtrl.clear();
      _errorMsg = null;
    });
    _animCtrl.reset();
    _animCtrl.forward();
  }

  // ─── LOGIN via Supabase Auth ─────────────────────────────────────────────────
  Future<void> _login() async {
    if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      setState(() => _errorMsg = 'Email dan password tidak boleh kosong');
      return;
    }

    setState(() { _isLoading = true; _errorMsg = null; });

    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );

      final user = response.user;
      if (user == null) {
        setState(() { _errorMsg = 'Login gagal. Periksa email dan password.'; _isLoading = false; });
        return;
      }


      // ── Baca role dari tabel 'profiles' (lebih mudah dikelola via Table Editor) ──
      final profileData = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      final role     = (profileData?['role'] as String? ?? '').toLowerCase();
      final userName = profileData?['name'] as String?
          ?? user.userMetadata?['name'] as String?
          ?? user.email
          ?? 'User';
      final techId   = profileData?['technician_id'] as String? ?? '';

      final isAdmin      = _step == 1;
      final expectedRole = isAdmin ? 'admin' : 'teknisi';

      if (role.isEmpty) {
        // Profile belum ada — buat otomatis
        await Supabase.instance.client.from('profiles').insert({
          'id':   user.id,
          'role': expectedRole,
          'name': userName,
        });
      } else if (role != expectedRole) {
        // Role tidak sesuai — logout dan tampilkan error
        await Supabase.instance.client.auth.signOut();
        setState(() {
          _errorMsg = 'Akun ini bukan akun ${isAdmin ? "Admin" : "Teknisi"}.\n'
              'Pastikan Anda memilih role yang benar.';
          _isLoading = false;
        });
        return;
      }

      if (isAdmin) {
        // ── Admin ──────────────────────────────────────────────────────────────
        await SessionService.saveSession(
          role:  SessionService.roleAdmin,
          name:  userName,
          email: user.email ?? '',
        );
        if (mounted) Navigator.pushReplacement(context, _pageRoute(const AdminShell()));

      } else {
        // ── Teknisi ────────────────────────────────────────────────────────────
        String techName  = userName;
        String techPhone = '';

        if (techId.isNotEmpty) {
          try {
            final techs = await DatabaseService.instance.getAllTechnicians();
            final found = techs.where((t) => t.id == techId).firstOrNull;
            if (found != null) {
              techName  = found.name;
              techPhone = found.phone;
            }
          } catch (_) {}
        }

        await SessionService.saveSession(
          role:  SessionService.roleTechnician,
          name:  techName,
          id:    techId,
          phone: techPhone,
          email: user.email ?? '',
        );
        if (mounted) Navigator.pushReplacement(context, _pageRoute(const TechnicianShell()));
      }


    } on AuthException catch (e) {
      String msg;
      final errMsg = e.message.toLowerCase();
      if (errMsg.contains('email not confirmed')) {
        msg = 'Email belum dikonfirmasi. Cek kotak masuk email Anda.';
      } else if (errMsg.contains('invalid login credentials') || errMsg.contains('invalid')) {
        msg = 'Email atau password salah.';
      } else if (errMsg.contains('too many requests')) {
        msg = 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
      } else {
        msg = 'Login gagal: ${e.message}';
      }
      setState(() { _errorMsg = msg; _isLoading = false; });
    } catch (e) {
      setState(() { _errorMsg = 'Kesalahan jaringan. Periksa koneksi internet.'; _isLoading = false; });
    }
  }

  PageRoute _pageRoute(Widget page) => PageRouteBuilder(
    pageBuilder: (context, animation, secondary) => page,
    transitionsBuilder: (context, anim, secondary, child) =>
        FadeTransition(opacity: anim, child: SlideTransition(position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(anim), child: child)),
    transitionDuration: const Duration(milliseconds: 350),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: _step == 2
                    ? [const Color(0xFFFEF3C7), const Color(0xFFFFFBEB), Colors.white]
                    : [const Color(0xFFDBEAFE), const Color(0xFFEFF6FF), Colors.white],
              ),
            ),
          ),
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: _step == 0 ? _buildRoleSelector() : _buildLoginForm(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── STEP 0: Pilih Role ─────────────────────────────────────────────────────
  Widget _buildRoleSelector() {
    return Column(
      children: [
        const SizedBox(height: 32),
        // Ikon pengganti gambar kotak-kotak catur
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF1D4ED8), Color(0xFF0EA5E9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1D4ED8).withValues(alpha: 0.3),
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.phone_android_rounded,
            color: Colors.white,
            size: 38,
          ),
        ),
        const SizedBox(height: 20),
        const Text('Barokah Cell', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        const Text('Solusi Servis HP Terpercaya', style: TextStyle(fontSize: 14, color: Color(0xFF64748B))),
        const SizedBox(height: 48),

        const Text('MASUK SEBAGAI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8), letterSpacing: 2)),
        const SizedBox(height: 16),

        _roleCard(
          onTap: () => _selectRole(1),
          icon: Icons.admin_panel_settings,
          iconBg: _adminBlueLt,
          iconColor: _adminBlue,
          borderColor: _adminBlue,
          shadowColor: _adminBlue,
          title: 'Admin',
          subtitle: 'Kelola servis, laporan & data toko',
          badges: const [('Dashboard', Color(0xFFDBEAFE), _adminBlue), ('Reports', Color(0xFFDBEAFE), _adminBlue), ('Inventory', Color(0xFFDBEAFE), _adminBlue)],
          arrowColor: _adminBlue,
        ),
        const SizedBox(height: 14),

        _roleCard(
          onTap: () => _selectRole(2),
          icon: Icons.engineering,
          iconBg: _techYellowLt,
          iconColor: _techYellowDk,
          borderColor: _techYellow,
          shadowColor: _techYellow,
          title: 'Teknisi',
          subtitle: 'Update status & progress perbaikan',
          badges: const [('Servis Aktif', Color(0xFFFEF3C7), _techYellowDk), ('Parts', Color(0xFFFEF3C7), _techYellowDk)],
          arrowColor: _techYellowDk,
        ),
        const SizedBox(height: 36),

        OutlinedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomerTrackingScreen())),
          icon: const Icon(Icons.track_changes, size: 16),
          label: const Text('Lacak Status HP (untuk pelanggan)'),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF64748B),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
        const SizedBox(height: 32),
        const Text('Barokah Cell v1.0.0', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 11)),
      ],
    );
  }

  Widget _roleCard({
    required VoidCallback onTap,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required Color borderColor,
    required Color shadowColor,
    required String title,
    required String subtitle,
    required List<(String, Color, Color)> badges,
    required Color arrowColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor.withValues(alpha: 0.25), width: 1.5),
          boxShadow: [BoxShadow(color: shadowColor.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, 6))],
        ),
        child: Row(
          children: [
            Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: iconColor, size: 32)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                const SizedBox(height: 10),
                Wrap(spacing: 6, children: badges.map((b) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: b.$2, borderRadius: BorderRadius.circular(20)), child: Text(b.$1, style: TextStyle(color: b.$3, fontSize: 10, fontWeight: FontWeight.bold)))).toList()),
              ]),
            ),
            Icon(Icons.arrow_forward_ios, color: arrowColor, size: 18),
          ],
        ),
      ),
    );
  }

  // ─── STEP 1/2: Form Login ───────────────────────────────────────────────────
  Widget _buildLoginForm() {
    final isAdmin    = _step == 1;
    final mainColor  = isAdmin ? _adminBlue    : _techYellow;
    final darkColor  = isAdmin ? _adminBlueMd  : _techYellowDk;
    final lightColor = isAdmin ? _adminBlueLt  : _techYellowLt;
    final icon       = isAdmin ? Icons.admin_panel_settings : Icons.engineering;
    final roleLabel  = isAdmin ? 'Admin' : 'Teknisi';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _back,
          child: Row(children: [Icon(Icons.arrow_back_ios_new, size: 16, color: darkColor), const SizedBox(width: 4), Text('Pilih Role Lain', style: TextStyle(color: darkColor, fontWeight: FontWeight.w600))]),
        ),
        const SizedBox(height: 28),

        // Header card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [mainColor, darkColor], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: mainColor.withValues(alpha: 0.35), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: Row(
            children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: Colors.white, size: 28)),
              const SizedBox(width: 14),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Login $roleLabel', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                Text(isAdmin ? 'Panel Administrasi Barokah Cell' : 'Panel Teknisi Barokah Cell', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // Form Card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 8))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Error banner
              if (_errorMsg != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(10)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_errorMsg!, style: const TextStyle(color: Colors.red, fontSize: 13))),
                  ]),
                ),
                const SizedBox(height: 16),
              ],

              // Email
              Text('Email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey[700])),
              const SizedBox(height: 8),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: isAdmin ? 'admin@barokahcell.com' : 'teknisi@barokahcell.com',
                  prefixIcon: Icon(Icons.email_outlined, color: mainColor),
                  filled: true, fillColor: lightColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: mainColor, width: 2)),
                ),
              ),
              const SizedBox(height: 18),

              // Password
              Text('Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey[700])),
              const SizedBox(height: 8),
              TextField(
                controller: _passCtrl,
                obscureText: _obscure,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _login(),
                decoration: InputDecoration(
                  hintText: '••••••••',
                  prefixIcon: Icon(Icons.lock_outline, color: mainColor),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Colors.grey),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  filled: true, fillColor: lightColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: mainColor, width: 2)),
                ),
              ),
              const SizedBox(height: 24),

              // Tombol Login
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: mainColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text('Masuk sebagai $roleLabel', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 8),
                          const Icon(Icons.login, size: 20),
                        ]),
                ),
              ),

              // Info Supabase
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.info_outline, size: 15, color: Colors.grey[500]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gunakan akun yang sudah didaftarkan di Supabase.\nHubungi admin jika lupa password.',
                      style: TextStyle(color: Colors.grey[500], fontSize: 11, height: 1.5),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}
