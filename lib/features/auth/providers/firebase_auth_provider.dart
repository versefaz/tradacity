import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/secure_storage.dart';
import '../../../core/logger.dart';
import '../models/user_model.dart' as app_user;

/// Firebase Authentication service with secure token management
class FirebaseAuthService {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final SecureStore _secureStore;

  FirebaseAuthService({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
    SecureStore? secureStore,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn(),
        _secureStore = secureStore ?? SecureStore();

  /// Sign in with email and password
  Future<app_user.User?> signInWithEmailPassword(String email, String password) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user != null) {
        await _handleSuccessfulAuth(credential.user!);
        return _mapFirebaseUserToAppUser(credential.user!);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      SecureLogger.logAuthEvent('Email sign-in failed', userId: email);
      throw _mapFirebaseException(e);
    } catch (e) {
      SecureLogger.error('Sign-in error', error: e);
      rethrow;
    }
  }

  /// Sign in with Google
  Future<app_user.User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // User canceled the sign-in
        return null;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(credential);
      
      if (userCredential.user != null) {
        await _handleSuccessfulAuth(userCredential.user!);
        return _mapFirebaseUserToAppUser(userCredential.user!);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      SecureLogger.logAuthEvent('Google sign-in failed');
      throw _mapFirebaseException(e);
    } catch (e) {
      SecureLogger.error('Google sign-in error', error: e);
      rethrow;
    }
  }

  /// Create account with email and password
  Future<app_user.User?> createUserWithEmailPassword(
    String email, 
    String password, 
    String displayName,
  ) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user != null) {
        // Update display name
        await credential.user!.updateDisplayName(displayName);
        await credential.user!.reload();
        
        await _handleSuccessfulAuth(credential.user!);
        return _mapFirebaseUserToAppUser(credential.user!);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      SecureLogger.logAuthEvent('Account creation failed', userId: email);
      throw _mapFirebaseException(e);
    } catch (e) {
      SecureLogger.error('Account creation error', error: e);
      rethrow;
    }
  }

  /// Handle successful authentication
  Future<void> _handleSuccessfulAuth(User firebaseUser) async {
    try {
      // Get Firebase ID token (JWT)
      final idToken = await firebaseUser.getIdToken();
      
      // Store tokens securely
      await _secureStore.writeToken(idToken);
      await _secureStore.writeUserId(firebaseUser.uid);
      
      // Get refresh token if available
      final refreshToken = firebaseUser.refreshToken;
      if (refreshToken != null) {
        await _secureStore.writeRefreshToken(refreshToken);
      }

      SecureLogger.logAuthEvent('Authentication successful', userId: firebaseUser.uid);
    } catch (e) {
      SecureLogger.error('Failed to handle successful auth', error: e);
      rethrow;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      // Sign out from Firebase
      await _firebaseAuth.signOut();
      
      // Sign out from Google
      await _googleSignIn.signOut();
      
      // Clear secure storage
      await _secureStore.logout();
      
      SecureLogger.logAuthEvent('Sign out successful');
    } catch (e) {
      SecureLogger.error('Sign out error', error: e);
      rethrow;
    }
  }

  /// Check if user is currently signed in
  bool get isSignedIn => _firebaseAuth.currentUser != null;

  /// Get current user
  app_user.User? get currentUser {
    final firebaseUser = _firebaseAuth.currentUser;
    return firebaseUser != null ? _mapFirebaseUserToAppUser(firebaseUser) : null;
  }

  /// Listen to auth state changes
  Stream<app_user.User?> get authStateChanges {
    return _firebaseAuth.authStateChanges().map((firebaseUser) {
      return firebaseUser != null ? _mapFirebaseUserToAppUser(firebaseUser) : null;
    });
  }

  /// Refresh ID token
  Future<String?> refreshIdToken() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null) {
        final idToken = await user.getIdToken(true); // Force refresh
        await _secureStore.writeToken(idToken);
        return idToken;
      }
      return null;
    } catch (e) {
      SecureLogger.error('Failed to refresh ID token', error: e);
      return null;
    }
  }

  /// Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
      SecureLogger.logAuthEvent('Password reset email sent', userId: email);
    } on FirebaseAuthException catch (e) {
      throw _mapFirebaseException(e);
    } catch (e) {
      SecureLogger.error('Password reset error', error: e);
      rethrow;
    }
  }

  /// Send email verification
  Future<void> sendEmailVerification() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
        SecureLogger.logAuthEvent('Email verification sent', userId: user.uid);
      }
    } catch (e) {
      SecureLogger.error('Email verification error', error: e);
      rethrow;
    }
  }

  /// Map Firebase user to app user model
  app_user.User _mapFirebaseUserToAppUser(User firebaseUser) {
    return app_user.User(
      id: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      name: firebaseUser.displayName ?? '',
      profileImage: firebaseUser.photoURL,
      isEmailVerified: firebaseUser.emailVerified,
      createdAt: firebaseUser.metadata.creationTime,
      lastLoginAt: firebaseUser.metadata.lastSignInTime,
    );
  }

  /// Map Firebase exceptions to user-friendly messages
  String _mapFirebaseException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found with this email address.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'weak-password':
        return 'Password is too weak. Please choose a stronger password.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please try again later.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
}

/// Firebase Auth service provider
final firebaseAuthServiceProvider = Provider<FirebaseAuthService>((ref) {
  return FirebaseAuthService();
});

/// Auth state provider that listens to Firebase auth changes
final authStateProvider = StreamProvider<app_user.User?>((ref) {
  final authService = ref.read(firebaseAuthServiceProvider);
  return authService.authStateChanges;
});
