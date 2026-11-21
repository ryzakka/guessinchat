// lib/main.dart  ← ganti file ini
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

// Ganti HomeScreen → MainShell
import 'screens/main/main_shell.dart';
import 'package:guessinchat/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://ipdmcaaqktqfidnquxkc.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlwZG1jYWFxa3RxZmlkbnF1eGtjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIxNDkwMDEsImV4cCI6MjA4NzcyNTAwMX0.dfXLvHC3nxYRJ7O5IKBzrXPA76CgkfWiPiA8ZL0kb98',
  );

  final supabase = Supabase.instance.client;

  // Supabase Flutter SDK menyimpan session ke SharedPreferences,
  // tapi saat app cold-start, restore session berjalan async.
  // Kita tunggu sebentar agar SDK sempat me-restore session lama
  // sebelum memutuskan perlu signInAnonymously() atau tidak.
  // Tanpa ini, hot-restart / cold-start bisa membuat UUID baru
  // setiap kali, sehingga host_id tidak cocok dengan RLS policy.
  if (supabase.auth.currentUser == null) {
    // Tunggu hingga 2 detik untuk restore session dari storage
    for (int i = 0; i < 20; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (supabase.auth.currentUser != null) break;
    }
  }

  if (supabase.auth.currentUser == null) {
    try {
      await supabase.auth.signInAnonymously();
      debugPrint('[Auth] signInAnonymously — new user: ${supabase.auth.currentUser?.id}');
    } catch (e) {
      debugPrint('[Auth] signInAnonymously gagal: $e');
    }
  } else {
    debugPrint('[Auth] session restored — uid: ${supabase.auth.currentUser?.id}');
  }

  runApp(const GuessInChatApp());
}

class GuessInChatApp extends StatelessWidget {
  const GuessInChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GuessInChat',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          primary: const Color(0xFF6750A4),
          secondary: const Color(0xFF03DAC6),
          surface: const Color(0xFFF9F9F9),
        ),
        useMaterial3: true,
        textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
          backgroundColor: Color(0xFF6750A4),
          foregroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(16),
            ),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppTheme.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide:
            const BorderSide(color: Color(0xFF6750A4), width: 2),
          ),
        ),
      ),
      // ← Satu-satunya perubahan: HomeScreen → MainShell
      home: const MainShell(),
      debugShowCheckedModeBanner: false,
    );
  }
}