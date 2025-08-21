import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/env.dart';
import 'core/logger.dart';
import 'core/firebase_service.dart';

/// Bootstrap the application with error isolation and secure environment loading
Future<void> bootstrap({
  required Widget child,
  required Function(Object, StackTrace) onError,
}) async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Set up global error handling to prevent sensitive data leakage
  FlutterError.onError = (FlutterErrorDetails details) {
    // Filter PII before logging
    final filteredError = SecureLogger.filterPII(details.toString());
    developer.log(
      'Flutter Error: $filteredError',
      name: 'SecureStockApp',
      level: 1000, // Error level
    );
    onError(details.exception, details.stack ?? StackTrace.current);
  };

  // Handle async errors
  PlatformDispatcher.instance.onError = (error, stack) {
    final filteredError = SecureLogger.filterPII(error.toString());
    developer.log(
      'Async Error: $filteredError',
      name: 'SecureStockApp',
      level: 1000,
    );
    onError(error, stack);
    return true;
  };

  try {
    // Load and decrypt environment variables from secure storage
    await loadEncryptedEnv();
    
    // Initialize secure logger
    SecureLogger.initialize();
    
    // Initialize Firebase services
    await FirebaseService.initialize();
    
    developer.log(
      'Bootstrap completed successfully',
      name: 'SecureStockApp',
      level: 800, // Info level
    );
  } catch (e, stack) {
    developer.log(
      'Bootstrap failed: ${SecureLogger.filterPII(e.toString())}',
      name: 'SecureStockApp',
      level: 1000,
    );
    onError(e, stack);
  }

  runApp(child);
}
