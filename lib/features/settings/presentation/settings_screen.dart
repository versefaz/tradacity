import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/logger.dart';
import '../../../core/secure_storage.dart';
import '../../auth/providers/auth_provider.dart';
import '../../subscription/providers/subscription_provider.dart';

/// Settings screen with security and subscription management
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _biometricEnabled = false;
  int _sessionTimeout = 30;
  bool _pushNotifications = true;
  bool _priceAlerts = true;
  String _themeMode = 'system';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final secureStore = SecureStore();
      final biometric = await secureStore.isBiometricEnabled();
      final timeout = await secureStore.getSessionTimeout();
      
      setState(() {
        _biometricEnabled = biometric;
        _sessionTimeout = timeout;
      });
    } catch (e) {
      SecureLogger.error('Failed to load settings', error: e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authProvider);
    final subscriptionState = ref.watch(subscriptionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User Profile Section
          if (authState.user != null) ...[
            _buildSectionHeader('Profile'),
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primary,
                  child: Text(
                    authState.user!.name.isNotEmpty 
                        ? authState.user!.name[0].toUpperCase()
                        : 'U',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(authState.user!.name),
                subtitle: Text(authState.user!.email),
                trailing: authState.user!.isPremium
                    ? Icon(Icons.workspace_premium, color: Colors.amber[600])
                    : null,
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Subscription Section
          _buildSectionHeader('Subscription'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    subscriptionState.isPremium 
                        ? Icons.workspace_premium 
                        : Icons.workspace_premium_outlined,
                    color: subscriptionState.isPremium ? Colors.amber[600] : null,
                  ),
                  title: Text(subscriptionState.isPremium ? 'Premium Active' : 'Free Plan'),
                  subtitle: subscriptionState.isPremium && subscriptionState.subscriptionExpiry != null
                      ? Text('Expires: ${_formatDate(subscriptionState.subscriptionExpiry!)}')
                      : const Text('Upgrade to unlock premium features'),
                  trailing: subscriptionState.isPremium 
                      ? null 
                      : const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: subscriptionState.isPremium ? null : () {
                    // Navigate to paywall
                    Navigator.of(context).pop();
                  },
                ),
                if (subscriptionState.isPremium) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.restore),
                    title: const Text('Restore Purchases'),
                    onTap: () async {
                      await ref.read(subscriptionProvider.notifier).restorePurchases();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Checking for purchases...')),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Security Section
          _buildSectionHeader('Security'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.fingerprint),
                  title: const Text('Biometric Authentication'),
                  subtitle: const Text('Use fingerprint or face unlock'),
                  value: _biometricEnabled,
                  onChanged: (value) async {
                    try {
                      final secureStore = SecureStore();
                      await secureStore.setBiometricEnabled(value);
                      setState(() => _biometricEnabled = value);
                      SecureLogger.logSecurityEvent('Biometric setting changed', 
                          details: value.toString());
                    } catch (e) {
                      SecureLogger.error('Failed to update biometric setting', error: e);
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.timer),
                  title: const Text('Session Timeout'),
                  subtitle: Text('Auto-logout after $_sessionTimeout minutes'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _showSessionTimeoutDialog(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.security),
                  title: const Text('Security Info'),
                  subtitle: const Text('View app security features'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _showSecurityInfoDialog(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Notifications Section
          _buildSectionHeader('Notifications'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications),
                  title: const Text('Push Notifications'),
                  subtitle: const Text('Receive app notifications'),
                  value: _pushNotifications,
                  onChanged: (value) {
                    setState(() => _pushNotifications = value);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.trending_up),
                  title: const Text('Price Alerts'),
                  subtitle: const Text('Get notified of price changes'),
                  value: _priceAlerts,
                  onChanged: (value) {
                    setState(() => _priceAlerts = value);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // App Section
          _buildSectionHeader('App'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.palette),
                  title: const Text('Theme'),
                  subtitle: Text(_getThemeDisplayName(_themeMode)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _showThemeDialog(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info),
                  title: const Text('About'),
                  subtitle: const Text('App version and info'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _showAboutDialog(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    // Open privacy policy
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Privacy policy will open in browser')),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Logout Section
          Card(
            child: ListTile(
              leading: Icon(Icons.logout, color: theme.colorScheme.error),
              title: Text(
                'Logout',
                style: TextStyle(color: theme.colorScheme.error),
              ),
              onTap: () => _showLogoutDialog(),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _getThemeDisplayName(String mode) {
    switch (mode) {
      case 'light':
        return 'Light';
      case 'dark':
        return 'Dark';
      case 'system':
        return 'System';
      default:
        return 'System';
    }
  }

  void _showSessionTimeoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Session Timeout'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Select auto-logout time:'),
            const SizedBox(height: 16),
            ...([15, 30, 60, 120].map((minutes) => RadioListTile<int>(
              title: Text('$minutes minutes'),
              value: minutes,
              groupValue: _sessionTimeout,
              onChanged: (value) async {
                if (value != null) {
                  try {
                    final secureStore = SecureStore();
                    await secureStore.setSessionTimeout(value);
                    setState(() => _sessionTimeout = value);
                    Navigator.of(context).pop();
                  } catch (e) {
                    SecureLogger.error('Failed to update session timeout', error: e);
                  }
                }
              },
            ))),
          ],
        ),
      ),
    );
  }

  void _showThemeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...(['system', 'light', 'dark'].map((mode) => RadioListTile<String>(
              title: Text(_getThemeDisplayName(mode)),
              value: mode,
              groupValue: _themeMode,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _themeMode = value);
                  Navigator.of(context).pop();
                }
              },
            ))),
          ],
        ),
      ),
    );
  }

  void _showSecurityInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Security Features'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('🔐 End-to-end encryption'),
            SizedBox(height: 8),
            Text('🛡️ SSL certificate pinning'),
            SizedBox(height: 8),
            Text('🔑 Secure token storage'),
            SizedBox(height: 8),
            Text('🚫 PII filtering in logs'),
            SizedBox(height: 8),
            Text('⏰ Auto-logout on inactivity'),
            SizedBox(height: 8),
            Text('📱 Biometric authentication'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'Secure Stock',
      applicationVersion: '1.0.0',
      applicationIcon: const Icon(Icons.security, size: 48),
      children: const [
        Text('A secure stock trading platform with bank-level security.'),
        SizedBox(height: 16),
        Text('Built with Flutter and zero-trust architecture.'),
      ],
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout? You will need to sign in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await ref.read(authProvider.notifier).logout();
              if (mounted) {
                Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
              }
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
