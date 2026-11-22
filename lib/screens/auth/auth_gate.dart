// lib/screens/auth/auth_gate.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_theme.dart';
import '../main/main_shell.dart';
import 'login_screen.dart';

/// Menampilkan LoginScreen sampai ada sesi Google yang valid.
/// Akun anonim lama dianggap belum login.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? auth.currentSession;
        if (session == null || session.user.isAnonymous) {
          return const LoginScreen();
        }
        return _ProfileBootstrap(
          key: ValueKey(session.user.id),
          user: session.user,
          child: const MainShell(),
        );
      },
    );
  }
}

/// Saat pertama kali login, buat profil dari nama akun Google
/// supaya pemain tidak memulai sebagai "Pemain Baru".
class _ProfileBootstrap extends StatefulWidget {
  const _ProfileBootstrap({super.key, required this.user, required this.child});
  final User user;
  final Widget child;

  @override
  State<_ProfileBootstrap> createState() => _ProfileBootstrapState();
}

class _ProfileBootstrapState extends State<_ProfileBootstrap> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _ensureProfile();
  }

  String _googleName() {
    final meta = widget.user.userMetadata ?? const <String, dynamic>{};
    final raw =
        (meta['full_name'] ?? meta['name'] ?? widget.user.email?.split('@').first)
            ?.toString()
            .trim() ??
            '';
    final name = raw.isEmpty ? 'Pemain Baru' : raw;
    return name.length > 24 ? name.substring(0, 24) : name;
  }

  Future<void> _ensureProfile() async {
    final db = Supabase.instance.client;
    try {
      final existing = await db
          .from('profiles')
          .select('id')
          .eq('id', widget.user.id)
          .maybeSingle();
      if (existing == null) {
        await db.rpc(
          'upsert_profile',
          params: {
            'p_user_id': widget.user.id,
            'p_display_name': _googleName(),
            'p_avatar_emoji': '😎',
            'p_avatar_color': '#6750A4',
          },
        );
      }
    } catch (e) {
      debugPrint('[Auth] gagal menyiapkan profil: $e');
    }
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return widget.child;
    return const Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(child: CircularProgressIndicator()),
    );
  }
}