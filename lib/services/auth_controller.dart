import 'package:flutter/foundation.dart';

import '../models/account_status.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';
import 'auth_service.dart';

/// Centralized authentication state controller shared across screens and router guards.
class AuthController extends ChangeNotifier {
  AuthController({required this.repository});

  final AuthRepository repository;

  UserProfile? _currentUser;
  bool _isInitializing = false;
  bool _isSubmitting = false;

  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated =>
      _currentUser != null && _currentUser!.accountStatus.canAccessDashboard;
  bool get isInitializing => _isInitializing;
  bool get isSubmitting => _isSubmitting;
  bool get isFirebaseReady => repository.isFirebaseReady;

  Future<void> restoreSession() async {
    _isInitializing = true;
    notifyListeners();
    try {
      _currentUser = await repository.getCurrentUserProfile();
    } catch (_) {
      _currentUser = null;
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> getRememberMePreference() =>
      repository.getRememberMePreference();

  Future<String?> getRememberedEmail() => repository.getRememberedEmail();

  Future<AuthActionResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    if (_isSubmitting) {
      return const AuthActionResult(
        success: false,
        message: 'A request is already in progress.',
      );
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      final result = await repository.signIn(
        email: email,
        password: password,
        rememberMe: rememberMe,
      );
      if (result.success && result.profile != null) {
        _currentUser = result.profile;
      } else {
        _currentUser = null;
      }
      return result;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<AuthActionResult> register(RegistrationRequest request) async {
    if (_isSubmitting) {
      return const AuthActionResult(
        success: false,
        message: 'A submission is already in progress.',
      );
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      final result = await repository.registerUser(
        request,
        actingAdmin: _currentUser,
      );
      if (result.success &&
          !result.isPendingApproval &&
          result.profile != null &&
          _currentUser == null &&
          result.profile!.accountStatus == AccountStatus.approved) {
        _currentUser = result.profile;
      }
      return result;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<AuthActionResult> sendPasswordReset(String email) async {
    if (_isSubmitting) {
      return const AuthActionResult(
        success: false,
        message: 'Please wait for the current request to finish.',
      );
    }
    _isSubmitting = true;
    notifyListeners();
    try {
      return await repository.sendPasswordResetEmail(email);
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<List<StaffAdvisorOption>> fetchApprovedStaffAdvisors() {
    return repository.fetchApprovedStaffAdvisors();
  }

  Future<List<UserProfile>> fetchPendingApprovals() {
    final user = _currentUser;
    if (user == null || !user.accountStatus.canAccessDashboard) {
      return Future.value(const []);
    }
    return repository.fetchPendingApprovalsForApprover(user);
  }

  Future<AuthActionResult> reviewPendingRegistration({
    required UserProfile targetUser,
    required bool approve,
    String? rejectionReason,
  }) async {
    final approver = _currentUser;
    if (approver == null) {
      return const AuthActionResult(
        success: false,
        message: 'Authentication required to review registration requests.',
      );
    }
    return repository.reviewPendingRegistration(
      approver: approver,
      targetUser: targetUser,
      approve: approve,
      rejectionReason: rejectionReason,
    );
  }

  bool canAccessDashboard(UserRole requiredRole) {
    final user = _currentUser;
    if (user == null) return false;
    return user.accountStatus.canAccessDashboard && user.role == requiredRole;
  }

  Future<void> signOut() async {
    await repository.signOut();
    _currentUser = null;
    notifyListeners();
  }
}
