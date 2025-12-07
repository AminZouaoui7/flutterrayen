import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../config/constants.dart';

/**
 * Route Guards and Authentication Utilities
 *
 * This module provides authentication and authorization guards.
 * It handles role-based access control and blocked user redirection.
 */

class RouteGuards {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Cache for user document to avoid repeated fetches during navigation
  UserModel? _cachedUser;
  int _cacheExpiry = 0;
  static const int _cacheDuration = 30000; // 30 seconds

  /**
   * Get current authenticated user with their Firestore document
   * Uses caching to minimize database reads during navigation
   */
  Future<UserModel?> getCurrentUser() async {
    final firebaseUser = _auth.currentUser;

    if (firebaseUser == null) {
      _cachedUser = null;
      return null;
    }

    // Return cached user if still valid
    if (_cachedUser != null &&
        _cachedUser!.id == firebaseUser.uid &&
        DateTime.now().millisecondsSinceEpoch < _cacheExpiry) {
      return _cachedUser;
    }

    try {
      final userRef = _db.collection(Collections.users).doc(firebaseUser.uid);
      final userSnap = await userRef.get();

      if (!userSnap.exists) {
        return null;
      }

      _cachedUser = UserModel.fromFirestore(userSnap);
      _cacheExpiry = DateTime.now().millisecondsSinceEpoch + _cacheDuration;

      return _cachedUser;
    } catch (error) {
      print('Error fetching user document: $error');
      return null;
    }
  }

  /**
   * Clear the user cache (call on logout)
   */
  void clearUserCache() {
    _cachedUser = null;
    _cacheExpiry = 0;
  }

  /**
   * Guard that requires authentication
   * Returns null if not authenticated or user blocked
   */
  Future<GuardResult> requireAuth() async {
    final user = await getCurrentUser();

    if (user == null) {
      return GuardResult(
        success: false,
        redirectTo: '/login',
        message: 'Authentication required',
      );
    }

    // Check if user is blocked
    if (user.blocked) {
      return GuardResult(
        success: false,
        redirectTo: '/blocked',
        message: 'Account blocked',
      );
    }

    return GuardResult(
      success: true,
      user: user,
    );
  }

  /**
   * Guard that requires a specific role
   */
  Future<GuardResult> requireRole(List<UserRole> allowedRoles) async {
    final authResult = await requireAuth();

    if (!authResult.success) {
      return authResult;
    }

    if (!allowedRoles.contains(authResult.user!.role)) {
      return GuardResult(
        success: false,
        redirectTo: '/unauthorized',
        message: 'Insufficient permissions',
      );
    }

    return GuardResult(
      success: true,
      user: authResult.user,
    );
  }

  /**
   * Guard for admin routes
   */
  Future<GuardResult> requireAdmin() async {
    return requireRole([UserRole.admin]);
  }

  /**
   * Guard for teacher routes
   */
  Future<GuardResult> requireTeacher() async {
    return requireRole([UserRole.teacher, UserRole.admin]);
  }

  /**
   * Guard for student routes
   */
  Future<GuardResult> requireStudent() async {
    return requireRole([UserRole.student, UserRole.admin]);
  }

  /**
   * Guard that redirects authenticated users away from public pages
   * (e.g., login page should redirect to dashboard if already logged in)
   */
  Future<GuardResult> redirectIfAuthenticated() async {
    final user = await getCurrentUser();

    if (user != null && !user.blocked) {
      final dashboardPath = getDashboardPath(user.role);
      return GuardResult(
        success: false,
        redirectTo: dashboardPath,
        message: 'Already authenticated',
      );
    }

    return GuardResult(success: true);
  }

  /**
   * Get the appropriate dashboard path based on user role
   */
  String getDashboardPath(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return '/admin';
      case UserRole.teacher:
        return '/teacher';
      case UserRole.student:
        return '/student';
    }
  }

  /**
   * Check if user is authenticated (simple check)
   */
  bool isAuthenticated() {
    return _auth.currentUser != null;
  }

  /**
   * Stream auth state changes
   */
  Stream<bool> authStateStream() {
    return _auth.authStateChanges().map((user) => user != null);
  }
}

/**
 * Guard Result
 */
class GuardResult {
  final bool success;
  final UserModel? user;
  final String? redirectTo;
  final String? message;

  GuardResult({
    required this.success,
    this.user,
    this.redirectTo,
    this.message,
  });
}

/**
 * Example usage with navigation:
 *
 * ```dart
 * final guards = RouteGuards();
 * final result = await guards.requireAuth();
 *
 * if (!result.success) {
 *   Navigator.pushReplacementNamed(context, result.redirectTo!);
 *   return;
 * }
 *
 * // User is authenticated, continue
 * final user = result.user!;
 * ```
 */