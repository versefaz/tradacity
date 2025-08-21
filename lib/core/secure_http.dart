import 'dart:io';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:crypto/crypto.dart';
import 'env.dart';
import 'logger.dart';

/// Secure HTTP client with SSL pinning and certificate validation
class SecureHttp {
  static Dio? _instance;
  
  /// Create a secure Dio instance with SSL pinning
  static Future<Dio> create() async {
    if (_instance != null) return _instance!;
    
    final dio = Dio(
      BaseOptions(
        baseUrl: SecureEnv.get('API_BASE', defaultValue: 'https://api.example.com'),
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'User-Agent': 'SecureStockApp/1.0.0',
        },
      ),
    );
    
    // Add logging interceptor with PII filtering
    dio.interceptors.add(
      LogInterceptor(
        requestBody: false, // Don't log request body for security
        responseBody: false, // Don't log response body for security
        logPrint: (object) {
          SecureLogger.log('HTTP: ${SecureLogger.filterPII(object.toString())}');
        },
      ),
    );
    
    // Add authentication interceptor
    dio.interceptors.add(_AuthInterceptor());
    
    // Configure SSL pinning
    await _configureSslPinning(dio);
    
    _instance = dio;
    return dio;
  }
  
  /// Configure SSL certificate pinning
  static Future<void> _configureSslPinning(Dio dio) async {
    try {
      // Load server certificate and calculate SHA-256 fingerprint
      final sslCert = await rootBundle.load('assets/certs/api.pem');
      final bytes = sslCert.buffer.asUint8List();
      final expectedFingerprint = sha256.convert(bytes).toString();
      
      // Configure HTTP client with certificate validation
      (dio.httpClientAdapter as DefaultHttpClientAdapter).onHttpClientCreate = (client) {
        client.badCertificateCallback = (cert, host, port) {
          // Calculate server certificate fingerprint
          final serverFingerprint = sha256.convert(cert.der).toString();
          
          // Compare fingerprints
          final isValid = serverFingerprint == expectedFingerprint;
          
          if (!isValid) {
            SecureLogger.log('SSL Certificate validation failed for $host:$port');
            SecureLogger.log('Expected: $expectedFingerprint');
            SecureLogger.log('Received: $serverFingerprint');
          }
          
          return isValid;
        };
        
        // Additional security configurations
        client.connectionTimeout = const Duration(seconds: 5);
        client.idleTimeout = const Duration(seconds: 30);
        
        return client;
      };
      
      SecureLogger.log('SSL pinning configured successfully');
    } catch (e) {
      SecureLogger.log('Failed to configure SSL pinning: $e');
      // In development, allow connections without pinning
      // In production, this should fail hard
      if (const bool.fromEnvironment('dart.vm.product')) {
        throw Exception('SSL pinning configuration failed in production');
      }
    }
  }
  
  /// Reset the instance (useful for testing)
  static void reset() {
    _instance?.close();
    _instance = null;
  }
}

/// Authentication interceptor for adding JWT tokens
class _AuthInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      // Add API key if available
      final apiKey = SecureEnv.get('API_KEY');
      if (apiKey.isNotEmpty) {
        options.headers['X-API-Key'] = apiKey;
      }
      
      // Add JWT token from secure storage if available
      // This will be implemented when we create the secure storage
      // final token = await SecureStore().readToken();
      // if (token != null) {
      //   options.headers['Authorization'] = 'Bearer $token';
      // }
      
    } catch (e) {
      SecureLogger.log('Failed to add authentication headers: $e');
    }
    
    handler.next(options);
  }
  
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // Handle 401 Unauthorized - trigger logout
    if (err.response?.statusCode == 401) {
      SecureLogger.log('Received 401 Unauthorized - triggering logout');
      // Trigger logout logic here
      // This will be implemented when we create the auth system
    }
    
    // Filter sensitive information from error messages
    final filteredError = DioException(
      requestOptions: err.requestOptions,
      response: err.response,
      type: err.type,
      error: SecureLogger.filterPII(err.error?.toString() ?? ''),
      message: SecureLogger.filterPII(err.message ?? ''),
    );
    
    handler.next(filteredError);
  }
}
