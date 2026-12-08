
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'services/firebase_service.dart';
import 'pages/login_page.dart';
import 'pages/dashboard_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ThineLockApp());
}

class ThineLockApp extends StatelessWidget {
  const ThineLockApp({super.key});

  static const Color navy = Color(0xFF14233F);
  static const Color blue = Color(0xFF1769AA);
  static const Color red = Color(0xFFD62828);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'THINE LOCK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: blue,
          primary: blue,
          secondary: red,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: blue,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool loading = true;
  bool loggedIn = false;

  @override
  void initState() {
    super.initState();
    restoreLogin();
  }

  Future<void> restoreLogin() async {
    final result = await FirebaseService.restoreSession();

    if (!mounted) return;

    setState(() {
      loggedIn = result;
      loading = false;
    });
  }

  void onLoginSuccess() {
    setState(() {
      loggedIn = true;
    });
  }

  Future<void> onLogout() async {
    await FirebaseService.logout();

    if (!mounted) return;

    setState(() {
      loggedIn = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (loggedIn) {
      return DashboardPage(onLogout: onLogout);
    }

    return LoginPage(onLoginSuccess: onLoginSuccess);
  }
}
