import '../../theme/arcade_motion.dart';
import 'package:flutter/services.dart';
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

  int _pose = 0;
  static const _poses = [
    'terbangjatuhsenang',
    'hore',
    'senang',
    'terbangjatuhfokus',
  ];
  @override
  Widget build(BuildContext context) {
    final toggle = ArcadeMotion.toggle(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: Arcade.night,
      body: Sky(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth, h = box.maxHeight;
              final landscape = w >= 540 && w > h * 1.2;
              final wide = w >= 840 || landscape;
              final short = h < 470;
              final tight = short || w < 360 || h < 660;
              final heroHeight = wide
                  ? (h * .435).clamp(104.0, w * .282).clamp(104.0, 380.0)
                  : (h * .294).clamp(112.0, (w * .61).clamp(112.0, 400.0));
              final art = Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GameLogo(
                    size: wide
                        ? (w * .061).clamp(38, 86)
                        : (w * .143).clamp(40, 78),
                  ),
                  SizedBox(height: tight ? 8 : 18),
                  Semantics(
                    button: true,
                    label: 'Ganti pose rubah',
                    child: ArcadePress(
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          key: const ValueKey('fox-hero'),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _pose = (_pose + 1) % _poses.length);
                          },
                          child: Hovering(
                            distance: tight ? 3 : 7,
                            child: FoxHero(
                              height: heroHeight,
                              pose: _poses[_pose],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
              final menu = Container(
                constraints: const BoxConstraints(maxWidth: 464),
                padding: EdgeInsets.fromLTRB(
                  tight
                      ? 14
                      : w < 440
                      ? 16
                      : 26,
                  tight ? 14 : 24,
                  tight
                      ? 14
                      : w < 440
                      ? 16
                      : 26,
                  tight ? 6 : 12,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xff363079), Color(0xff1b1649)],
                  ),
                  borderRadius: BorderRadius.circular(tight ? 23 : 32),
                  border: Border.all(color: const Color(0xff8274e3), width: 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0xff140f3b), offset: Offset(0, 7)),
                    BoxShadow(
                      color: Color(0x66100b36),
                      blurRadius: 34,
                      offset: Offset(0, 18),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (!tight)
                          const Icon(
                            Icons.auto_awesome_rounded,
                            color: Arcade.gold,
                            size: 18,
                          ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Siap adu cepat?',
                            textAlign: TextAlign.center,
                            style: Arcade.title(
                              tight
                                  ? 24
                                  : w < 440
                                  ? 27
                                  : 34,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (!tight)
                          const Icon(
                            Icons.auto_awesome_rounded,
                            color: Arcade.gold,
                            size: 18,
                          ),
                      ],
                    ),
                    if (!short) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Pilih cara bermainmu',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Arcade.ice,
                          fontSize: tight ? 14 : 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    SizedBox(height: tight ? 12 : 24),
                    _mode(
                      solo: true,
                      tight: tight,
                      title: 'Latihan solo · 3 soal',
                      caption: '15 detik per soal • Tanpa login',
                      onTap: () => openPractice(context),
                    ),
                    SizedBox(height: tight ? 13 : 19),
                    _mode(
                      solo: false,
                      tight: tight,
                      title: _loading
                          ? 'Membuka Google…'
                          : 'Masuk dengan Google',
                      caption: 'Chat, duel, dan turnamen',
                      onTap: _loading ? null : _signIn,
                    ),
                    SizedBox(height: tight ? 6 : 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: Arcade.ice,
                          ),
                          onPressed: () => _guide(context),
                          icon: const Icon(
                            Icons.help_outline_rounded,
                            size: 19,
                          ),
                          label: const Text('Cara bermain'),
                        ),
                        if (toggle != null)
                          IconButton(
                            tooltip: still
                                ? 'Aktifkan animasi'
                                : 'Kurangi animasi',
                            onPressed: toggle,
                            color: Arcade.ice,
                            icon: Icon(
                              still
                                  ? Icons.motion_photos_off_outlined
                                  : Icons.motion_photos_on_outlined,
                              size: 22,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
              return Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: tight ? 12 : 22,
                    vertical: tight ? 12 : 24,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1130),
                    child: wide
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(flex: short ? 4 : 6, child: art),
                              SizedBox(width: short ? 12 : 38),
                              Flexible(flex: 5, child: menu),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              art,
                              SizedBox(
                                height: tight
                                    ? 14
                                    : w < 440
                                    ? 16
                                    : 26,
                              ),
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
    required bool tight,
    required String title,
    required String caption,
    required VoidCallback? onTap,
  }) {
    final fg = solo ? Arcade.ink : Colors.white;
    return ArcadePress(
      enabled: onTap != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: solo ? const Color(0xffcb7025) : const Color(0xff3826a2),
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: solo
                    ? const [Color(0xffffe779), Color(0xffffbf36)]
                    : const [Color(0xff926cff), Color(0xff6249eb)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white38, width: 1.4),
            ),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: tight ? 9 : 14,
                  vertical: tight ? 10 : 16,
                ),
                child: Row(
                  children: [
                    Container(
                      width: tight ? 32 : 44,
                      height: tight ? 32 : 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: solo ? const Color(0xfffff5bd) : Colors.white24,
                      ),
                      child: !solo && _loading
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              solo ? Icons.bolt_rounded : Icons.groups_rounded,
                              color: solo
                                  ? const Color(0xffb64c11)
                                  : Colors.white,
                              size: tight ? 24 : 31,
                            ),
                    ),
                    SizedBox(width: tight ? 7 : 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Arcade.title(
                              tight
                                  ? 16
                                  : MediaQuery.sizeOf(context).width < 440
                                  ? 17
                                  : 19,
                              fg,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            caption,
                            style: TextStyle(
                              color: solo
                                  ? const Color(0xff593300)
                                  : Colors.white,
                              height: 1.21,
                              fontWeight: FontWeight.w600,
                              fontSize: tight ? 12 : 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: fg,
                      size: tight ? 18 : 26,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _guide(BuildContext context) {
    const rules = [
      (
        'Latihan solo',
        'Selesaikan tiga soal. Kamu punya 15 detik per soal dan mendapat 100 poin untuk setiap jawaban benar. Tekan A, B, C, atau D jika memakai keyboard.',
        Icons.bolt_rounded,
        Arcade.gold,
      ),
      (
        'Kuis bersama',
        'Masuk dengan Google lalu buat ruang atau masukkan kode teman. Host memilih soal. Pemain bisa meminta kuis lewat chat. Duel punya dua kursi pemain.',
        Icons.forum_rounded,
        Arcade.mint,
      ),
      (
        'Turnamen',
        'Tekan Saya siap. Setelah minimal dua pemain siap dan semua peserta setuju, host bisa memulai. Kumpulkan poin terbanyak untuk merebut podium.',
        Icons.emoji_events_rounded,
        Color(0xffff9ec5),
      ),
      (
        'Menonton',
        'Pilih mode penonton saat masuk ke ruang yang mengizinkannya. Kamu bisa mengobrol tanpa ikut menjawab atau mendapat poin.',
        Icons.visibility_rounded,
        Arcade.ice,
      ),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Arcade.plum,
      constraints: BoxConstraints(
        maxWidth: 520,
        maxHeight: MediaQuery.sizeOf(context).height * .9,
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Cara bermain', style: Arcade.title(28)),
              for (final r in rules)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(r.$3, color: r.$4, size: 27),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.$1, style: Arcade.title(19, r.$4)),
                            const SizedBox(height: 4),
                            Text(
                              r.$2,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Arcade.gold,
                  foregroundColor: Arcade.ink,
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
