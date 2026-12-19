// lib/main.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/widgets/game_art.dart';
import 'screens/auth/auth_gate.dart';
import 'theme/arcade_motion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AssetResolver.init(); // pilih .webp/.png otomatis sesuai yang tersedia

  // Supabase.initialize sudah memulihkan sesi tersimpan (dan menukar kode
  // OAuth di URL saat kembali dari Google), jadi tidak perlu menunggu manual.
  // Login anonim dihapus: AuthGate yang menentukan layar login atau aplikasi.
  await Supabase.initialize(
    url: 'https://ipdmcaaqktqfidnquxkc.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlwZG1jYWFxa3RxZmlkbnF1eGtjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIxNDkwMDEsImV4cCI6MjA4NzcyNTAwMX0.dfXLvHC3nxYRJ7O5IKBzrXPA76CgkfWiPiA8ZL0kb98',
  );

  runApp(const GuessInChatApp());
}

class GuessInChatApp extends StatelessWidget {
  const GuessInChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GuessInChat',
      theme: AppTheme.createTheme(ThemeData.light().textTheme),
      builder: (context, child) => ArcadeMotion(child: child!),
      home: const AuthGate(),
      debugShowCheckedModeBanner: false,
    );
  }
}
