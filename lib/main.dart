import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'screens/auth/role_selection_screen.dart';
import 'screens/auth/sign_up_screen.dart';
import 'screens/auth/verify_account_screen.dart';
import 'screens/root_shell.dart';
import 'theme/optimal_theme.dart';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (kIsWeb && kDebugMode) {
    await FirebaseAppCheck.instance.activate(providerWeb: WebDebugProvider());
  }
  final preferences = SharedPreferencesAsync();
  final savedTheme = await preferences.getString('optimal_theme_mode');
  final initialThemeMode = switch (savedTheme) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
  runApp(OptimalApp(initialThemeMode: initialThemeMode));
}

class OptimalApp extends StatefulWidget {
  const OptimalApp({super.key, required this.initialThemeMode});

  final ThemeMode initialThemeMode;

  @override
  State<OptimalApp> createState() => _OptimalAppState();
}

class _OptimalAppState extends State<OptimalApp> {
  late ThemeMode _themeMode = widget.initialThemeMode;

  Future<void> _setThemeMode(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    await SharedPreferencesAsync().setString(
      'optimal_theme_mode',
      switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OPTIMAL',
      debugShowCheckedModeBanner: false,
      theme: OptimalTheme.light(),
      darkTheme: OptimalTheme.dark(),
      themeMode: _themeMode,
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingScreen();
          }

          final user = snapshot.data;
          if (user == null) return const SignUpScreen();
          if (!user.emailVerified) {
            return VerifyAccountScreen(
              name: user.displayName ?? '',
              email: user.email ?? '',
              phone: user.phoneNumber ?? '',
            );
          }

          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots(),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const _LoadingScreen();
              }
              if (profileSnapshot.hasError) {
                return _MessageScreen(
                  message:
                      'Could not load your profile. Firestore says: ${profileSnapshot.error}',
                );
              }

              final profile = profileSnapshot.data?.data();
              final role = profile?['role'];
              if (role is String && (role == 'Student' || role == 'Teacher')) {
                return RootShell(
                  role: role,
                  themeMode: _themeMode,
                  onThemeModeChanged: _setThemeMode,
                );
              }

              return RoleSelectionScreen(
                name: user.displayName ?? '',
                email: user.email ?? '',
                phone: user.phoneNumber ?? '',
              );
            },
          );
        },
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _MessageScreen extends StatelessWidget {
  final String message;

  const _MessageScreen({required this.message});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    ),
  );
}
