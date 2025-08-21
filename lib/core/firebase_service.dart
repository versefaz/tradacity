import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'logger.dart';

/// Firebase service initialization and configuration
class FirebaseService {
  static bool _initialized = false;
  
  /// Initialize Firebase services
  static Future<void> initialize() async {
    if (_initialized) return;
    
    try {
      // Initialize Firebase Core
      await Firebase.initializeApp();
      
      // Initialize Firebase App Check for security
      await FirebaseAppCheck.instance.activate(
        // Use Play Integrity provider for Android
        androidProvider: AndroidProvider.playIntegrity,
        // Use App Attest provider for iOS
        appleProvider: AppleProvider.appAttest,
      );
      
      // Initialize Firebase Analytics
      FirebaseAnalytics analytics = FirebaseAnalytics.instance;
      await analytics.setAnalyticsCollectionEnabled(true);
      
      // Initialize Firebase Crashlytics
      FlutterError.onError = (errorDetails) {
        FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
      };
      
      // Pass all uncaught asynchronous errors to Crashlytics
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      
      // Initialize Firebase Performance
      FirebasePerformance performance = FirebasePerformance.instance;
      await performance.setPerformanceCollectionEnabled(true);
      
      // Set user properties for analytics
      await _setUserProperties();
      
      _initialized = true;
      SecureLogger.info('Firebase services initialized successfully');
      
    } catch (e) {
      SecureLogger.error('Failed to initialize Firebase services', error: e);
      rethrow;
    }
  }
  
  /// Set user properties for analytics
  static Future<void> _setUserProperties() async {
    try {
      final analytics = FirebaseAnalytics.instance;
      
      // Set app version
      await analytics.setUserProperty(
        name: 'app_version',
        value: '1.0.0',
      );
      
      // Set platform
      await analytics.setUserProperty(
        name: 'platform',
        value: defaultTargetPlatform.name,
      );
      
      // Set debug mode
      await analytics.setUserProperty(
        name: 'debug_mode',
        value: kDebugMode.toString(),
      );
      
    } catch (e) {
      SecureLogger.error('Failed to set user properties', error: e);
    }
  }
  
  /// Log custom analytics event
  static Future<void> logEvent(String name, Map<String, Object>? parameters) async {
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (e) {
      SecureLogger.error('Failed to log analytics event', error: e);
    }
  }
  
  /// Set user ID for analytics and crashlytics
  static Future<void> setUserId(String userId) async {
    try {
      // Set user ID for Analytics
      await FirebaseAnalytics.instance.setUserId(id: userId);
      
      // Set user ID for Crashlytics
      await FirebaseCrashlytics.instance.setUserIdentifier(userId);
      
      SecureLogger.info('User ID set for Firebase services');
    } catch (e) {
      SecureLogger.error('Failed to set user ID', error: e);
    }
  }
  
  /// Clear user data
  static Future<void> clearUserData() async {
    try {
      // Clear Analytics user ID
      await FirebaseAnalytics.instance.setUserId(id: null);
      
      // Clear Crashlytics user ID
      await FirebaseCrashlytics.instance.setUserIdentifier('');
      
      SecureLogger.info('User data cleared from Firebase services');
    } catch (e) {
      SecureLogger.error('Failed to clear user data', error: e);
    }
  }
  
  /// Log authentication events
  static Future<void> logAuthEvent(String event, {String? method}) async {
    await logEvent('auth_event', {
      'event_type': event,
      if (method != null) 'auth_method': method,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }
  
  /// Log subscription events
  static Future<void> logSubscriptionEvent(String event, {String? productId}) async {
    await logEvent('subscription_event', {
      'event_type': event,
      if (productId != null) 'product_id': productId,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }
  
  /// Log market data events
  static Future<void> logMarketEvent(String event, {String? symbol}) async {
    await logEvent('market_event', {
      'event_type': event,
      if (symbol != null) 'symbol': symbol,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });
  }
  
  /// Record custom error
  static Future<void> recordError(
    dynamic exception,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {
    try {
      await FirebaseCrashlytics.instance.recordError(
        exception,
        stackTrace,
        reason: reason,
        fatal: fatal,
      );
    } catch (e) {
      SecureLogger.error('Failed to record error to Crashlytics', error: e);
    }
  }
  
  /// Set custom crash keys
  static Future<void> setCrashKey(String key, String value) async {
    try {
      await FirebaseCrashlytics.instance.setCustomKey(key, value);
    } catch (e) {
      SecureLogger.error('Failed to set crash key', error: e);
    }
  }
  
  /// Check if Firebase is initialized
  static bool get isInitialized => _initialized;
}
