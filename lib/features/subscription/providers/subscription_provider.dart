import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../../../core/secure_http.dart';
import '../../../core/logger.dart';
import '../../../core/secure_storage.dart';

/// Subscription product model
class SubscriptionProduct {
  final String id;
  final String title;
  final String description;
  final String price;
  final ProductDetails? productDetails;

  SubscriptionProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    this.productDetails,
  });
}

/// Subscription state
class SubscriptionState {
  final bool isLoading;
  final List<SubscriptionProduct> products;
  final bool isPremium;
  final String? error;
  final DateTime? subscriptionExpiry;

  const SubscriptionState({
    this.isLoading = false,
    this.products = const [],
    this.isPremium = false,
    this.error,
    this.subscriptionExpiry,
  });

  SubscriptionState copyWith({
    bool? isLoading,
    List<SubscriptionProduct>? products,
    bool? isPremium,
    String? error,
    DateTime? subscriptionExpiry,
  }) {
    return SubscriptionState(
      isLoading: isLoading ?? this.isLoading,
      products: products ?? this.products,
      isPremium: isPremium ?? this.isPremium,
      error: error,
      subscriptionExpiry: subscriptionExpiry ?? this.subscriptionExpiry,
    );
  }
}

/// Subscription provider with secure IAP integration
class SubscriptionNotifier extends StateNotifier<SubscriptionState> {
  final InAppPurchase _iap;
  final SecureStore _secureStore;

  SubscriptionNotifier(this._iap, this._secureStore) : super(const SubscriptionState()) {
    _initializeIAP();
  }

  /// Initialize IAP and listen to purchase stream
  Future<void> _initializeIAP() async {
    try {
      final available = await _iap.isAvailable();
      if (!available) {
        state = state.copyWith(error: 'In-app purchases not available');
        return;
      }

      // Listen to purchase stream for secure verification
      _iap.purchaseStream.listen(
        _handlePurchaseUpdate,
        onError: (error) {
          SecureLogger.error('Purchase stream error', error: error);
          state = state.copyWith(error: error.toString());
        },
      );

      SecureLogger.info('IAP initialized successfully');
    } catch (e) {
      SecureLogger.error('Failed to initialize IAP', error: e);
      state = state.copyWith(error: 'Failed to initialize payments');
    }
  }

  /// Load available subscription products
  Future<void> loadProducts() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      const productIds = {'premium_month', 'premium_year'};
      final response = await _iap.queryProductDetails(productIds);

      if (response.error != null) {
        throw Exception('Failed to load products: ${response.error}');
      }

      final products = response.productDetails.map((product) {
        return SubscriptionProduct(
          id: product.id,
          title: _getProductTitle(product.id),
          description: _getProductDescription(product.id),
          price: product.price,
          productDetails: product,
        );
      }).toList();

      // Add products that might not be available in store (for demo)
      if (products.isEmpty) {
        products.addAll([
          SubscriptionProduct(
            id: 'premium_month',
            title: 'Premium Monthly',
            description: 'Monthly subscription with all premium features',
            price: '\$9.99/month',
          ),
          SubscriptionProduct(
            id: 'premium_year',
            title: 'Premium Yearly',
            description: 'Yearly subscription with 2 months free',
            price: '\$99.99/year',
          ),
        ]);
      }

      state = state.copyWith(
        isLoading: false,
        products: products,
      );

      SecureLogger.info('Loaded ${products.length} subscription products');
    } catch (e) {
      SecureLogger.error('Failed to load products', error: e);
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Purchase a subscription product
  Future<bool> purchase(String productId) async {
    try {
      final product = state.products.firstWhere((p) => p.id == productId);
      
      if (product.productDetails == null) {
        // Demo mode - simulate purchase
        await _simulatePurchase(productId);
        return true;
      }

      final purchaseParam = PurchaseParam(productDetails: product.productDetails!);
      final success = await _iap.buyNonConsumable(purchaseParam: purchaseParam);

      SecureLogger.info('Purchase initiated for $productId: $success');
      return success;
    } catch (e) {
      SecureLogger.error('Purchase failed for $productId', error: e);
      state = state.copyWith(error: 'Purchase failed: ${e.toString()}');
      return false;
    }
  }

  /// Handle purchase updates from the stream
  Future<void> _handlePurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      await _processPurchase(purchase);
    }
  }

  /// Process individual purchase with backend verification
  Future<void> _processPurchase(PurchaseDetails purchase) async {
    try {
      SecureLogger.info('Processing purchase: ${purchase.productID}');

      if (purchase.status == PurchaseStatus.purchased) {
        // Verify purchase with backend for security
        final verified = await _verifyPurchaseWithBackend(purchase);
        
        if (verified) {
          // Update local state
          await _updatePremiumStatus(true, purchase.productID);
          
          // Complete the purchase
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          
          SecureLogger.logSecurityEvent('Purchase verified and completed', 
              details: purchase.productID);
        } else {
          SecureLogger.logSecurityEvent('Purchase verification failed', 
              details: purchase.productID);
          state = state.copyWith(error: 'Purchase verification failed');
        }
      } else if (purchase.status == PurchaseStatus.error) {
        SecureLogger.error('Purchase error', error: purchase.error);
        state = state.copyWith(error: purchase.error?.message ?? 'Purchase failed');
      } else if (purchase.status == PurchaseStatus.canceled) {
        SecureLogger.info('Purchase canceled by user');
      }
    } catch (e) {
      SecureLogger.error('Failed to process purchase', error: e);
      state = state.copyWith(error: 'Failed to process purchase');
    }
  }

  /// Verify purchase with backend server
  Future<bool> _verifyPurchaseWithBackend(PurchaseDetails purchase) async {
    try {
      final dio = await SecureHttp.create();
      
      final response = await dio.post('/subscription/verify', data: {
        'product_id': purchase.productID,
        'purchase_token': purchase.verificationData.serverVerificationData,
        'platform': 'android', // or 'ios'
      });

      if (response.statusCode == 200) {
        final data = response.data;
        return data['verified'] == true;
      }
      
      return false;
    } catch (e) {
      SecureLogger.error('Backend verification failed', error: e);
      return false; // Fail secure - don't grant access if verification fails
    }
  }

  /// Update premium status in secure storage
  Future<void> _updatePremiumStatus(bool isPremium, String productId) async {
    try {
      await _secureStore.writeSecureKey('is_premium', isPremium.toString());
      
      if (isPremium) {
        final expiryDate = _calculateExpiryDate(productId);
        await _secureStore.writeSecureKey('premium_expiry', expiryDate.toIso8601String());
        
        state = state.copyWith(
          isPremium: true,
          subscriptionExpiry: expiryDate,
        );
      } else {
        await _secureStore.delete('premium_expiry');
        state = state.copyWith(
          isPremium: false,
          subscriptionExpiry: null,
        );
      }
      
      SecureLogger.info('Premium status updated: $isPremium');
    } catch (e) {
      SecureLogger.error('Failed to update premium status', error: e);
    }
  }

  /// Calculate subscription expiry date
  DateTime _calculateExpiryDate(String productId) {
    final now = DateTime.now();
    switch (productId) {
      case 'premium_month':
        return now.add(const Duration(days: 30));
      case 'premium_year':
        return now.add(const Duration(days: 365));
      default:
        return now.add(const Duration(days: 30));
    }
  }

  /// Simulate purchase for demo mode
  Future<void> _simulatePurchase(String productId) async {
    await Future.delayed(const Duration(seconds: 2));
    await _updatePremiumStatus(true, productId);
    SecureLogger.info('Demo purchase completed for $productId');
  }

  /// Check current premium status
  Future<void> checkPremiumStatus() async {
    try {
      final isPremiumStr = await _secureStore.readSecureKey('is_premium');
      final expiryStr = await _secureStore.readSecureKey('premium_expiry');
      
      final isPremium = isPremiumStr == 'true';
      DateTime? expiry;
      
      if (expiryStr != null) {
        expiry = DateTime.tryParse(expiryStr);
        
        // Check if subscription has expired
        if (expiry != null && expiry.isBefore(DateTime.now())) {
          await _updatePremiumStatus(false, '');
          return;
        }
      }
      
      state = state.copyWith(
        isPremium: isPremium,
        subscriptionExpiry: expiry,
      );
    } catch (e) {
      SecureLogger.error('Failed to check premium status', error: e);
    }
  }

  /// Restore purchases
  Future<void> restorePurchases() async {
    try {
      await _iap.restorePurchases();
      SecureLogger.info('Purchase restoration initiated');
    } catch (e) {
      SecureLogger.error('Failed to restore purchases', error: e);
      state = state.copyWith(error: 'Failed to restore purchases');
    }
  }

  String _getProductTitle(String productId) {
    switch (productId) {
      case 'premium_month':
        return 'Premium Monthly';
      case 'premium_year':
        return 'Premium Yearly';
      default:
        return 'Premium Subscription';
    }
  }

  String _getProductDescription(String productId) {
    switch (productId) {
      case 'premium_month':
        return 'Monthly subscription with all premium features';
      case 'premium_year':
        return 'Yearly subscription with 2 months free';
      default:
        return 'Premium subscription with advanced features';
    }
  }
}

/// Subscription provider
final subscriptionProvider = StateNotifierProvider<SubscriptionNotifier, SubscriptionState>((ref) {
  return SubscriptionNotifier(InAppPurchase.instance, SecureStore());
});
