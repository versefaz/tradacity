import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'bootstrap.dart';
import 'features/auth/presentation/auth_gate.dart';

Future<void> main() async {
  await bootstrap(
    onError: (error, stack) {
      // Send crash report without storing personal data
      // In production, integrate with Firebase Crashlytics or similar
      // with PII filtering enabled
      debugPrint('App Error: ${error.toString()}');
    },
    child: const ProviderScope(child: SecureStockApp()),
  );
}

class SecureStockApp extends StatelessWidget {
  const SecureStockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Secure Stock',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1976D2),
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
        ),
      ),
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1976D2),
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
        ),
      ),
      themeMode: ThemeMode.system,
      home: const AuthGate(), // Check token in secure storage
    );
  }
}
