import 'dart:developer' as developer;

/// Secure logger that filters PII before logging
class SecureLogger {
  static bool _initialized = false;
  static const String _loggerName = 'SecureStockApp';
  
  // PII patterns to filter out
  static final List<RegExp> _piiPatterns = [
    RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b'), // Email
    RegExp(r'\b\d{4}[\s-]?\d{4}[\s-]?\d{4}[\s-]?\d{4}\b'), // Credit card
    RegExp(r'\b\d{3}-\d{2}-\d{4}\b'), // SSN
    RegExp(r'\b\d{10,15}\b'), // Phone numbers
    RegExp(r'\b(?:Bearer\s+)?[A-Za-z0-9\-_]+\.[A-Za-z0-9\-_]+\.[A-Za-z0-9\-_]+\b'), // JWT tokens
    RegExp(r'\b[A-Za-z0-9]{32,}\b'), // API keys and long tokens
    RegExp(r'"password"\s*:\s*"[^"]*"', caseSensitive: false), // Password in JSON
    RegExp(r'"token"\s*:\s*"[^"]*"', caseSensitive: false), // Token in JSON
    RegExp(r'"secret"\s*:\s*"[^"]*"', caseSensitive: false), // Secret in JSON
    RegExp(r'"key"\s*:\s*"[^"]*"', caseSensitive: false), // Key in JSON
  ];
  
  /// Initialize the secure logger
  static void initialize() {
    if (_initialized) return;
    
    _initialized = true;
    log('SecureLogger initialized');
  }
  
  /// Log a message with PII filtering
  static void log(String message, {LogLevel level = LogLevel.info}) {
    final filteredMessage = filterPII(message);
    final logLevel = _getLogLevel(level);
    
    developer.log(
      filteredMessage,
      name: _loggerName,
      level: logLevel,
      time: DateTime.now(),
    );
  }
  
  /// Log debug information (only in debug mode)
  static void debug(String message) {
    assert(() {
      log(message, level: LogLevel.debug);
      return true;
    }());
  }
  
  /// Log info message
  static void info(String message) {
    log(message, level: LogLevel.info);
  }
  
  /// Log warning message
  static void warning(String message) {
    log(message, level: LogLevel.warning);
  }
  
  /// Log error message
  static void error(String message, {Object? error, StackTrace? stackTrace}) {
    final errorMessage = error != null 
        ? '$message - Error: ${filterPII(error.toString())}'
        : message;
    
    log(errorMessage, level: LogLevel.error);
    
    if (stackTrace != null) {
      log('Stack trace: ${filterPII(stackTrace.toString())}', level: LogLevel.error);
    }
  }
  
  /// Filter PII from a string
  static String filterPII(String input) {
    String filtered = input;
    
    for (final pattern in _piiPatterns) {
      filtered = filtered.replaceAll(pattern, '[FILTERED]');
    }
    
    return filtered;
  }
  
  /// Get numeric log level for developer.log
  static int _getLogLevel(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return 500;
      case LogLevel.info:
        return 800;
      case LogLevel.warning:
        return 900;
      case LogLevel.error:
        return 1000;
    }
  }
  
  /// Log HTTP request (with sensitive data filtering)
  static void logHttpRequest(String method, String url, Map<String, dynamic>? headers) {
    final filteredHeaders = headers?.map((key, value) => 
        MapEntry(key, _isSensitiveHeader(key) ? '[FILTERED]' : value.toString()));
    
    log('HTTP Request: $method $url', level: LogLevel.debug);
    if (filteredHeaders != null && filteredHeaders.isNotEmpty) {
      log('Headers: $filteredHeaders', level: LogLevel.debug);
    }
  }
  
  /// Log HTTP response (with sensitive data filtering)
  static void logHttpResponse(int statusCode, String url, Map<String, dynamic>? headers) {
    final filteredHeaders = headers?.map((key, value) => 
        MapEntry(key, _isSensitiveHeader(key) ? '[FILTERED]' : value.toString()));
    
    log('HTTP Response: $statusCode from $url', level: LogLevel.debug);
    if (filteredHeaders != null && filteredHeaders.isNotEmpty) {
      log('Response Headers: $filteredHeaders', level: LogLevel.debug);
    }
  }
  
  /// Check if header contains sensitive information
  static bool _isSensitiveHeader(String headerName) {
    final sensitiveHeaders = [
      'authorization',
      'cookie',
      'set-cookie',
      'x-api-key',
      'x-auth-token',
      'bearer',
    ];
    
    return sensitiveHeaders.any((sensitive) => 
        headerName.toLowerCase().contains(sensitive));
  }
  
  /// Log authentication events
  static void logAuthEvent(String event, {String? userId}) {
    final userInfo = userId != null ? ' for user ${filterPII(userId)}' : '';
    log('Auth Event: $event$userInfo', level: LogLevel.info);
  }
  
  /// Log security events
  static void logSecurityEvent(String event, {String? details}) {
    final eventDetails = details != null ? ' - ${filterPII(details)}' : '';
    log('Security Event: $event$eventDetails', level: LogLevel.warning);
  }
  
  /// Log performance metrics
  static void logPerformance(String operation, Duration duration) {
    log('Performance: $operation took ${duration.inMilliseconds}ms', level: LogLevel.debug);
  }
}

/// Log levels for the secure logger
enum LogLevel {
  debug,
  info,
  warning,
  error,
}
