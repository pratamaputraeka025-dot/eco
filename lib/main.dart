// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'providers/auth_provider.dart';
import 'providers/providers.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/seller/seller_home_screen.dart';
import 'utils/app_theme.dart';
import 'utils/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Inisialisasi Supabase ──────────────────────────────────
  // Harus dipanggil sebelum runApp()
  await Supabase.initialize(
    url:     supabaseUrl,
    anonKey: supabaseAnonKey,
  );
  // ──────────────────────────────────────────────────────────

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
      ],
      child: MaterialApp(
        title:                  AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme:                  AppTheme.lightTheme,
        home:                   const AuthWrapper(),
      ),
    );
  }
}

/// Menentukan halaman awal berdasarkan status login & role user
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn) return const LoginScreen();

    // Routing berdasarkan role
    if (auth.currentUser!.isPenjual) {
      return const SellerHomeScreen();
    } else {
      return const HomeScreen();
    }
  }
}