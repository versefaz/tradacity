import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/secure_storage.dart';
import '../../../core/logger.dart';
import '../../market/presentation/market_screen.dart';
import 'login_screen.dart';

/// Auth gate that checks authentication status and routes accordingly
class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  bool _isLoading = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    try {
      final secureStore = SecureStore();
      final isAuthenticated = await secureStore.isAuthenticated();
      
      SecureLogger.logAuthEvent('Auth status check', 
          userId: isAuthenticated ? 'authenticated_user' : null);
      
      if (mounted) {
        setState(() {
          _isAuthenticated = isAuthenticated;
          _isLoading = false;
        });
      }
    } catch (e) {
      SecureLogger.error('Failed to check auth status', error: e);
      if (mounted) {
        setState(() {
          _isAuthenticated = false;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Checking authentication...'),
            ],
          ),
        ),
      );
    }

    return _isAuthenticated ? const MarketScreen() : const LoginScreen();
  }
}
