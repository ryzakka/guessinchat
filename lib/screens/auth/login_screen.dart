// lib/screens/auth/login_screen.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../practice.dart';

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
    const ink = Color(0xff232c61);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xfffff3d8),
          image: DecorationImage(
            image: AssetImage('assets/latar/latarbg1.webp'),
            fit: BoxFit.cover,
          ),
        ),
        child: SizedBox.expand(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 444),
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
                  decoration: BoxDecoration(
                    color: const Color(0xfffffbef),
                    border: Border.all(color: ink, width: 3),
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: const [
                      BoxShadow(color: ink, offset: Offset(0, 7)),
                    ],
                  ),
                  child: Column(
                    children: [
                      const FittedBox(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: 'Guess'),
                              TextSpan(
                                text: 'In',
                                style: TextStyle(color: Color(0xffdf562d)),
                              ),
                              TextSpan(text: 'Chat'),
                            ],
                          ),
                          style: TextStyle(
                            fontFamily: 'Barlow',
                            fontSize: 54,
                            letterSpacing: -2,
                            fontWeight: FontWeight.w900,
                            color: ink,
                          ),
                        ),
                      ),
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height < 620
                            ? 115
                            : 194,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const Positioned.fill(
                              child: Center(
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xffffdf77),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.82, end: 1),
                              duration: const Duration(milliseconds: 550),
                              curve: Curves.easeOutBack,
                              builder: (_, value, child) =>
                                  Transform.scale(scale: value, child: child),
                              child: Image.asset(
                                'assets/char/fox-terbangjatuhsenang.webp',
                                excludeFromSemantics: true,
                              ),
                            ),
                            for (final side in [-1, 1])
                              Align(
                                alignment: Alignment(side * 0.87, side * 0.45),
                                child: Image.asset(
                                  'assets/icon-ui/bintang.webp',
                                  width: 36,
                                  excludeFromSemantics: true,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Siap adu cepat?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Barlow',
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Main sendiri atau masuk dengan Google untuk menantang teman di arena.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Barlow',
                          fontSize: 16,
                          height: 1.35,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 22),
                      for (final solo in [true, false])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(double.infinity, 54),
                              backgroundColor: solo ? ink : Colors.white,
                              foregroundColor: solo ? Colors.white : ink,
                              side: const BorderSide(color: ink, width: 2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'Barlow',
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            onPressed: solo
                                ? () => openPractice(context)
                                : _loading
                                ? null
                                : _signIn,
                            icon: Icon(
                              solo ? Icons.bolt_rounded : Icons.login_rounded,
                              color: solo ? const Color(0xffffdb57) : ink,
                            ),
                            label: Text(
                              solo
                                  ? 'Latihan solo · 3 soal'
                                  : _loading
                                  ? 'Membuka Google…'
                                  : 'Masuk dengan Google',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
