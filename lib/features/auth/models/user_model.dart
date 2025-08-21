import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

/// User model with secure data handling
@freezed
class User with _$User {
  const factory User({
    required String id,
    required String email,
    required String name,
    String? profileImage,
    @Default(false) bool isPremium,
    @Default(false) bool isEmailVerified,
    DateTime? createdAt,
    DateTime? lastLoginAt,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
}

/// User preferences model
@freezed
class UserPreferences with _$UserPreferences {
  const factory UserPreferences({
    @Default(true) bool biometricEnabled,
    @Default(30) int sessionTimeoutMinutes,
    @Default(true) bool pushNotificationsEnabled,
    @Default(true) bool priceAlertsEnabled,
    @Default('system') String themeMode, // 'light', 'dark', 'system'
    @Default('USD') String baseCurrency,
    @Default(['AAPL', 'GOOGL', 'MSFT']) List<String> watchlist,
  }) = _UserPreferences;

  factory UserPreferences.fromJson(Map<String, dynamic> json) => 
      _$UserPreferencesFromJson(json);
}
