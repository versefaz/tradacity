import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/secure_storage.dart';
import '../../../core/secure_http.dart';
import '../../../core/logger.dart';
import '../models/user_model.dart';

/// Authentication state
class AuthState {
  final bool isLoading;
  final User? user;
  final String? error;

  const AuthState({
    this.isLoading = false,
    this.user,
    this.error,
  });

  AuthState copyWith({
    bool? isLoading,
    User? user,
    String? error,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      error: error,
    );
  }
}

/// Authentication provider
class AuthNotifier extends StateNotifier<AuthState> {
  final SecureStore _secureStore;

  AuthNotifier(this._secureStore) : super(const AuthState());

  /// Login with email and password
  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final dio = await SecureHttp.create();
      
      final response = await dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });

      if (response.statusCode == 200) {
        final data = response.data;
        final token = data['token'] as String;
        final refreshToken = data['refresh_token'] as String?;
        final userData = data['user'] as Map<String, dynamic>;

        // Store tokens securely
        await _secureStore.writeToken(token);
        if (refreshToken != null) {
          await _secureStore.writeRefreshToken(refreshToken);
        }
        await _secureStore.writeUserId(userData['id'].toString());

        // Update state with user data
        final user = User.fromJson(userData);
        state = state.copyWith(isLoading: false, user: user);

        SecureLogger.logAuthEvent('Login successful', userId: user.id);
        return true;
      } else {
        throw Exception('Login failed with status: ${response.statusCode}');
      }
    } catch (e) {
      SecureLogger.error('Login failed', error: e);
      state = state.copyWith(
        isLoading: false,
        error: 'Login failed. Please check your credentials.',
      );
      return false;
    }
  }

  /// Logout and clear all data
  Future<void> logout() async {
    try {
      // Call logout API if needed
      try {
        final dio = await SecureHttp.create();
        await dio.post('/auth/logout');
      } catch (e) {
        SecureLogger.warning('Logout API call failed', error: e);
        // Continue with local logout even if API call fails
      }

      // Clear secure storage
      await _secureStore.logout();
      
      // Reset state
      state = const AuthState();
      
      SecureLogger.logAuthEvent('Logout successful');
    } catch (e) {
      SecureLogger.error('Logout failed', error: e);
    }
  }

  /// Refresh authentication token
  Future<bool> refreshToken() async {
    try {
      final refreshToken = await _secureStore.readRefreshToken();
      if (refreshToken == null) {
        await logout();
        return false;
      }

      final dio = await SecureHttp.create();
      final response = await dio.post('/auth/refresh', data: {
        'refresh_token': refreshToken,
      });

      if (response.statusCode == 200) {
        final data = response.data;
        final newToken = data['token'] as String;
        final newRefreshToken = data['refresh_token'] as String?;

        await _secureStore.writeToken(newToken);
        if (newRefreshToken != null) {
          await _secureStore.writeRefreshToken(newRefreshToken);
        }

        SecureLogger.logAuthEvent('Token refresh successful');
        return true;
      } else {
        await logout();
        return false;
      }
    } catch (e) {
      SecureLogger.error('Token refresh failed', error: e);
      await logout();
      return false;
    }
  }

  /// Check if user is authenticated
  Future<bool> checkAuthStatus() async {
    try {
      final isAuthenticated = await _secureStore.isAuthenticated();
      if (isAuthenticated) {
        final userId = await _secureStore.readUserId();
        if (userId != null) {
          // Load user data if available
          // In a real app, you might want to fetch fresh user data from API
          state = state.copyWith(
            user: User(id: userId, email: '', name: 'User'),
          );
        }
      }
      return isAuthenticated;
    } catch (e) {
      SecureLogger.error('Auth status check failed', error: e);
      return false;
    }
  }
}

/// Auth provider
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(SecureStore());
});
