import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'logger.dart';

/// Secure storage wrapper with auto-logout and enhanced security
class SecureStore {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      keyCipherAlgorithm: KeyCipherAlgorithm.RSA_ECB_PKCS1Padding,
      storageCipherAlgorithm: StorageCipherAlgorithm.AES_GCM_NoPadding,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
      synchronizable: false,
    ),
  );

  // Storage keys
  static const String _kToken = 'jwt_token';
  static const String _kRefreshToken = 'refresh_token';
  static const String _kUserId = 'user_id';
  static const String _kLastActivity = 'last_activity';
  static const String _kBiometricEnabled = 'biometric_enabled';
  static const String _kSessionTimeout = 'session_timeout';

  /// Write JWT token securely
  Future<void> writeToken(String token) async {
    try {
      await _storage.write(key: _kToken, value: token);
      await _updateLastActivity();
      SecureLogger.log('JWT token stored securely');
    } catch (e) {
      SecureLogger.log('Failed to store JWT token: $e');
      rethrow;
    }
  }

  /// Read JWT token
  Future<String?> readToken() async {
    try {
      final token = await _storage.read(key: _kToken);
      if (token != null) {
        // Check if session has expired
        final isExpired = await _isSessionExpired();
        if (isExpired) {
          await logout();
          return null;
        }
        await _updateLastActivity();
      }
      return token;
    } catch (e) {
      SecureLogger.log('Failed to read JWT token: $e');
      return null;
    }
  }

  /// Write refresh token securely
  Future<void> writeRefreshToken(String refreshToken) async {
    try {
      await _storage.write(key: _kRefreshToken, value: refreshToken);
      SecureLogger.log('Refresh token stored securely');
    } catch (e) {
      SecureLogger.log('Failed to store refresh token: $e');
      rethrow;
    }
  }

  /// Read refresh token
  Future<String?> readRefreshToken() async {
    try {
      return await _storage.read(key: _kRefreshToken);
    } catch (e) {
      SecureLogger.log('Failed to read refresh token: $e');
      return null;
    }
  }

  /// Write user ID
  Future<void> writeUserId(String userId) async {
    try {
      await _storage.write(key: _kUserId, value: userId);
      SecureLogger.log('User ID stored securely');
    } catch (e) {
      SecureLogger.log('Failed to store user ID: $e');
      rethrow;
    }
  }

  /// Read user ID
  Future<String?> readUserId() async {
    try {
      return await _storage.read(key: _kUserId);
    } catch (e) {
      SecureLogger.log('Failed to read user ID: $e');
      return null;
    }
  }

  /// Write secure key (for encryption)
  Future<void> writeSecureKey(String keyAlias, String key) async {
    try {
      await _storage.write(key: 'key_$keyAlias', value: key);
      SecureLogger.log('Secure key stored: $keyAlias');
    } catch (e) {
      SecureLogger.log('Failed to store secure key: $e');
      rethrow;
    }
  }

  /// Read secure key (for encryption)
  Future<String?> readSecureKey(String keyAlias) async {
    try {
      return await _storage.read(key: 'key_$keyAlias');
    } catch (e) {
      SecureLogger.log('Failed to read secure key: $e');
      return null;
    }
  }

  /// Enable/disable biometric authentication
  Future<void> setBiometricEnabled(bool enabled) async {
    try {
      await _storage.write(key: _kBiometricEnabled, value: enabled.toString());
      SecureLogger.log('Biometric setting updated: $enabled');
    } catch (e) {
      SecureLogger.log('Failed to update biometric setting: $e');
      rethrow;
    }
  }

  /// Check if biometric authentication is enabled
  Future<bool> isBiometricEnabled() async {
    try {
      final value = await _storage.read(key: _kBiometricEnabled);
      return value == 'true';
    } catch (e) {
      SecureLogger.log('Failed to read biometric setting: $e');
      return false;
    }
  }

  /// Set session timeout (in minutes)
  Future<void> setSessionTimeout(int minutes) async {
    try {
      await _storage.write(key: _kSessionTimeout, value: minutes.toString());
      SecureLogger.log('Session timeout set to $minutes minutes');
    } catch (e) {
      SecureLogger.log('Failed to set session timeout: $e');
      rethrow;
    }
  }

  /// Get session timeout (default 30 minutes)
  Future<int> getSessionTimeout() async {
    try {
      final value = await _storage.read(key: _kSessionTimeout);
      return int.tryParse(value ?? '30') ?? 30;
    } catch (e) {
      SecureLogger.log('Failed to read session timeout: $e');
      return 30;
    }
  }

  /// Update last activity timestamp
  Future<void> _updateLastActivity() async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      await _storage.write(key: _kLastActivity, value: timestamp);
    } catch (e) {
      SecureLogger.log('Failed to update last activity: $e');
    }
  }

  /// Check if session has expired
  Future<bool> _isSessionExpired() async {
    try {
      final lastActivityStr = await _storage.read(key: _kLastActivity);
      if (lastActivityStr == null) return true;

      final lastActivity = DateTime.fromMillisecondsSinceEpoch(
        int.parse(lastActivityStr),
      );
      final sessionTimeout = await getSessionTimeout();
      final expiryTime = lastActivity.add(Duration(minutes: sessionTimeout));

      return DateTime.now().isAfter(expiryTime);
    } catch (e) {
      SecureLogger.log('Failed to check session expiry: $e');
      return true; // Assume expired on error
    }
  }

  /// Check if user is authenticated
  Future<bool> isAuthenticated() async {
    final token = await readToken();
    return token != null && token.isNotEmpty;
  }

  /// Logout and clear all stored data
  Future<void> logout() async {
    try {
      await _storage.deleteAll();
      SecureLogger.log('User logged out - all data cleared');
    } catch (e) {
      SecureLogger.log('Failed to clear storage during logout: $e');
      rethrow;
    }
  }

  /// Clear specific key
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
      SecureLogger.log('Deleted key: $key');
    } catch (e) {
      SecureLogger.log('Failed to delete key $key: $e');
      rethrow;
    }
  }

  /// Check if storage contains a key
  Future<bool> containsKey(String key) async {
    try {
      return await _storage.containsKey(key: key);
    } catch (e) {
      SecureLogger.log('Failed to check key existence: $e');
      return false;
    }
  }

  /// Get all stored keys (for debugging - use carefully)
  Future<Map<String, String>> readAll() async {
    try {
      return await _storage.readAll();
    } catch (e) {
      SecureLogger.log('Failed to read all storage: $e');
      return {};
    }
  }
}
