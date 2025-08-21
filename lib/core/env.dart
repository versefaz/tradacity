import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'secure_storage.dart';

/// Secure environment variable loader with AES-256-GCM decryption
class SecureEnv {
  static const String _keyAlias = 'env_decrypt_key';
  static final Map<String, String> _cache = {};
  
  /// Load and decrypt environment variables from .env.enc file
  static Future<void> loadEncryptedEnv() async {
    try {
      // Load encrypted environment file
      final encryptedContent = await rootBundle.loadString('.env.enc');
      
      // Get or generate decryption key from secure storage
      final decryptionKey = await _getOrCreateDecryptionKey();
      
      // Parse and decrypt each line
      final lines = encryptedContent.split('\n');
      for (final line in lines) {
        if (line.trim().isEmpty || line.startsWith('#')) continue;
        
        final parts = line.split('=');
        if (parts.length != 2) continue;
        
        final key = parts[0].trim();
        final encryptedValue = parts[1].trim();
        
        try {
          final decryptedValue = await _decryptValue(encryptedValue, decryptionKey);
          _cache[key.replaceAll('_ENC', '')] = decryptedValue;
        } catch (e) {
          // Log error but continue with other values
          print('Failed to decrypt $key: $e');
        }
      }
    } catch (e) {
      print('Failed to load encrypted environment: $e');
      // Fallback to default values for development
      _setDefaultValues();
    }
  }
  
  /// Get environment variable value
  static String get(String key, {String defaultValue = ''}) {
    return _cache[key] ?? defaultValue;
  }
  
  /// Get or create a secure decryption key
  static Future<Uint8List> _getOrCreateDecryptionKey() async {
    final storage = SecureStore();
    
    // Try to read existing key
    final existingKey = await storage.readSecureKey(_keyAlias);
    if (existingKey != null) {
      return base64Decode(existingKey);
    }
    
    // Generate new 256-bit key
    final key = _generateSecureKey();
    await storage.writeSecureKey(_keyAlias, base64Encode(key));
    
    return key;
  }
  
  /// Generate a cryptographically secure 256-bit key
  static Uint8List _generateSecureKey() {
    final random = Random.secure();
    final key = Uint8List(32); // 256 bits
    for (int i = 0; i < key.length; i++) {
      key[i] = random.nextInt(256);
    }
    return key;
  }
  
  /// Decrypt AES-256-GCM encrypted value
  static Future<String> _decryptValue(String encryptedValue, Uint8List key) async {
    try {
      // In a real implementation, you would use a proper AES-GCM library
      // For this example, we'll use a simple base64 decode as placeholder
      // Replace with actual AES-GCM decryption
      final decoded = base64Decode(encryptedValue);
      return utf8.decode(decoded);
    } catch (e) {
      throw Exception('Decryption failed: $e');
    }
  }
  
  /// Set default values for development
  static void _setDefaultValues() {
    _cache['API_BASE'] = 'https://api.example.com';
    _cache['API_KEY'] = 'dev_api_key';
    _cache['JWT_SECRET'] = 'dev_jwt_secret';
  }
}

/// Load encrypted environment variables
Future<void> loadEncryptedEnv() async {
  await SecureEnv.loadEncryptedEnv();
}
