// lib/screens/auth/login_screen.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../practice.dart';
import '../../theme/arcade.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _loading = false;

  /// Alamat aplikasi saat ini tanpa query/hash, mis.
  /// https://nama.github.io/guessinchat/ . Harus terdaftar di
  /// Supabase -> Authentication -> URL Configuration -> Redirect URLs.
  String? _redirectUrl() {
    if (!kIsWeb) return null;
    final b = Uri.base;
    return Uri(
      scheme: b.scheme,
      host: b.host,
      port: b.hasPort ? b.port : null,
      path: b.path.isEmpty ? '/' : b.path,
    ).toString();
  }

  Future<void> _signIn() async {
    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: _redirectUrl(),
      );
      // Di web halaman berpindah ke Google, lalu kembali dan AuthGate
      // otomatis menampilkan aplikasi.
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal masuk dengan Google. Coba lagi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Arcade.night,
      body: Sky(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 840;
              final compact = box.maxHeight < 680;
              final art = Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GameLogo(size: wide ? 68 : 48),
                  const SizedBox(height: 16),
                  FoxHero(
                    height: wide
                        ? (box.maxHeight * .38).clamp(170, 340)
                        : compact
                        ? 130
                        : 199,
                  ),
                ],
              );
              final menu = Container(
                constraints: const BoxConstraints(maxWidth: 425),
                padding: EdgeInsets.all(
                  wide
                      ? 30
                      : compact
                      ? 16
                      : 22,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xf51e1b4c),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: const Color(0x559e98ff), width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x48100a29),
                      blurRadius: 32,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Siap adu cepat?',
                      textAlign: TextAlign.center,
                      style: Arcade.title(wide ? 36 : 28),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Kejar skor tertinggi sebelum waktu habis!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Arcade.ice,
                      ),
                    ),
                    SizedBox(height: compact ? 16 : 24),
                    _mode(
                      solo: true,
                      title: 'Latihan solo · 3 soal',
                      caption: '15 detik per soal • Tanpa login',
                      onTap: () => openPractice(context),
                    ),
                    const SizedBox(height: 16),
                    _mode(
                      solo: false,
                      title: _loading
                          ? 'Membuka Google…'
                          : 'Masuk dengan Google',
                      caption: 'Buat ruang atau gabung dengan teman',
                      onTap: _loading ? null : _signIn,
                    ),
                  ],
                ),
              );
              return Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: box.maxWidth < 360 ? 12 : 22,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1020),
                    child: wide
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(child: art),
                              const SizedBox(width: 44),
                              Flexible(child: menu),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              art,
                              SizedBox(height: compact ? 16 : 26),
                              menu,
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _mode({
    required bool solo,
    required String title,
    required String caption,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: solo ? Arcade.gold : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          child: Row(
            children: [
              if (!solo && _loading)
                const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 3),
                )
              else
                Icon(
                  solo ? Icons.bolt_rounded : Icons.groups_rounded,
                  color: solo ? Arcade.ink : Arcade.violet,
                  size: 30,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Arcade.title(18, Arcade.ink)),
                    const SizedBox(height: 4),
                    Text(
                      caption,
                      style: const TextStyle(
                        color: Color(0xff494166),
                        height: 1.22,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Arcade.ink),
            ],
          ),
        ),
      ),
    );
  }
}
