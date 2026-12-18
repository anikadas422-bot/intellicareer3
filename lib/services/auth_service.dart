import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/account_status.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';

/// Registration payload submitted by one of the five registration forms.
class RegistrationRequest {
  const RegistrationRequest({
    required this.role,
    required this.name,
    required this.email,
    required this.password,
    this.phoneNumber,
    this.dateOfBirth,
    this.department,
    this.batch,
    this.currentSemester,
    this.cgpa,
    this.skills = const [],
    this.interests = const [],
    this.assignedStaffAdvisorUid,
    this.assignedClass,
  });

  final UserRole role;
  final String name;
  final String email;
  final String password;
  final String? phoneNumber;
  final String? dateOfBirth;
  final String? department;
  final String? batch;
  final int? currentSemester;
  final double? cgpa;
  final List<String> skills;
  final List<String> interests;
  final String? assignedStaffAdvisorUid;
  final String? assignedClass;

  Map<String, dynamic> toBackendPayload() {
    return {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'role': role.firestoreValue,
      if (phoneNumber != null) 'phoneNumber': phoneNumber,
      if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
      if (department != null) 'department': department,
      if (batch != null) 'batch': batch,
      if (currentSemester != null) 'currentSemester': currentSemester,
      if (cgpa != null) 'cgpa': cgpa,
      if (skills.isNotEmpty) 'skills': skills,
      if (interests.isNotEmpty) 'interests': interests,
      if (assignedStaffAdvisorUid != null)
        'assignedStaffAdvisorUid': assignedStaffAdvisorUid,
      if (assignedClass != null) 'assignedClass': assignedClass,
    };
  }
}

class AuthActionResult {
  const AuthActionResult({
    required this.success,
    required this.message,
    this.profile,
    this.isPendingApproval = false,
  });

  final bool success;
  final String message;
  final UserProfile? profile;
  final bool isPendingApproval;
}

class AuthServiceException implements Exception {
  const AuthServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Abstract authentication repository to enable modular testing and Firebase integration.
abstract class AuthRepository {
  bool get isFirebaseReady;

  Future<UserProfile?> getCurrentUserProfile();

  Future<bool> getRememberMePreference();

  Future<String?> getRememberedEmail();

  Future<AuthActionResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  });

  Future<AuthActionResult> registerUser(
    RegistrationRequest request, {
    UserProfile? actingAdmin,
  });

  Future<AuthActionResult> sendPasswordResetEmail(String email);

  Future<List<StaffAdvisorOption>> fetchApprovedStaffAdvisors();

  Future<List<UserProfile>> fetchPendingApprovalsForApprover(
    UserProfile approver,
  );

  Future<AuthActionResult> reviewPendingRegistration({
    required UserProfile approver,
    required UserProfile targetUser,
    required bool approve,
    String? rejectionReason,
  });

  Future<void> signOut();
}

/// Production Firebase Authentication + Cloud Firestore + Python Backend repository.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required this.isFirebaseReady,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  static const String _rememberMeKey = 'intellicareer_remember_me';
  static const String _rememberedEmailKey = 'intellicareer_remembered_email';

  @override
  final bool isFirebaseReady;

  final http.Client _httpClient;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  @override
  Future<bool> getRememberMePreference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_rememberMeKey) ?? false;
  }

  @override
  Future<String?> getRememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool(_rememberMeKey) ?? false;
    if (!remember) return null;
    return prefs.getString(_rememberedEmailKey);
  }

  Future<void> _saveRememberPreference(bool rememberMe, String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, rememberMe);
    if (rememberMe) {
      await prefs.setString(_rememberedEmailKey, email.trim());
    } else {
      await prefs.remove(_rememberedEmailKey);
    }
  }

  void _ensureFirebaseConfigured() {
    if (!isFirebaseReady) {
      throw const AuthServiceException(
        'Firebase is not configured yet. Add your Firebase Web/Android configuration via flutterfire configure or --dart-define.',
      );
    }
  }

  @override
  Future<UserProfile?> getCurrentUserProfile() async {
    if (!isFirebaseReady) return null;
    final user = _auth.currentUser;
    if (user == null) return null;
    final snapshot = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(user.uid)
        .get();
    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }
    final profile = UserProfile.fromMap(snapshot.data()!, documentId: snapshot.id);
    if (!profile.accountStatus.canAccessDashboard) {
      return null;
    }
    return profile;
  }

  @override
  Future<AuthActionResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      _ensureFirebaseConfigured();

      if (kIsWeb) {
        await _auth.setPersistence(
          rememberMe ? Persistence.LOCAL : Persistence.SESSION,
        );
      }

      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = credential.user?.uid;
      if (uid == null) {
        return const AuthActionResult(
          success: false,
          message: 'Authentication succeeded but Firebase UID was missing.',
        );
      }

      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get();

      if (!doc.exists || doc.data() == null) {
        await _auth.signOut();
        return const AuthActionResult(
          success: false,
          message:
              'User profile record not found in Firestore. Please contact an Administrator.',
        );
      }

      final profile = UserProfile.fromMap(doc.data()!, documentId: doc.id);

      if (profile.accountStatus == AccountStatus.pending) {
        await _auth.signOut();
        return AuthActionResult(
          success: false,
          isPendingApproval: true,
          message: _pendingStatusMessageForRole(profile.role),
        );
      }

      if (profile.accountStatus == AccountStatus.rejected) {
        await _auth.signOut();
        return AuthActionResult(
          success: false,
          message: _rejectedStatusMessage(profile),
        );
      }

      if (profile.accountStatus == AccountStatus.suspended) {
        await _auth.signOut();
        return AuthActionResult(
          success: false,
          message:
              'Access denied: account status is ${profile.accountStatus.displayLabel}.',
        );
      }

      await _saveRememberPreference(rememberMe, email);
      return AuthActionResult(
        success: true,
        message: 'Login successful. Welcome back, ${profile.name}.',
        profile: profile,
      );
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(
        success: false,
        message: _mapFirebaseAuthError(e),
      );
    } on AuthServiceException catch (e) {
      return AuthActionResult(success: false, message: e.message);
    } catch (_) {
      return const AuthActionResult(
        success: false,
        message: 'Unable to sign in right now. Please try again.',
      );
    }
  }

  @override
  Future<AuthActionResult> registerUser(
    RegistrationRequest request, {
    UserProfile? actingAdmin,
  }) async {
    try {
      final isActingAdmin = actingAdmin != null &&
          actingAdmin.role == UserRole.administrator &&
          actingAdmin.accountStatus == AccountStatus.approved;

      // Public Administrator registration is unconditionally blocked.
      if (request.role == UserRole.administrator && !isActingAdmin) {
        return const AuthActionResult(
          success: false,
          message:
              'Administrator accounts cannot be created publicly. Sign in as an authorized Administrator or use the secure backend provisioning tool.',
        );
      }

      _ensureFirebaseConfigured();

      // Only Administrator and Placement Coordinator provisioning uses the Admin backend workflow.
      // Student, Student Coordinator, and Staff Advisor registrations ALWAYS start as pending
      // and must be approved by their designated Staff Advisor or Placement Coordinator.
      if (isActingAdmin &&
          (request.role == UserRole.administrator ||
              request.role == UserRole.placementCoordinator)) {
        return await _provisionViaBackend(request);
      }

      // Validate assigned Staff Advisor for Student & Student Coordinator registrations.
      if (request.role == UserRole.student ||
          request.role == UserRole.studentCoordinator) {
        final advisorUid = request.assignedStaffAdvisorUid;
        if (advisorUid == null || advisorUid.isEmpty) {
          return const AuthActionResult(
            success: false,
            message: 'Please select an approved Staff Advisor.',
          );
        }
        final advisorDoc = await _firestore
            .collection(AppConstants.usersCollection)
            .doc(advisorUid)
            .get();
        final advisorData = advisorDoc.data();
        if (!advisorDoc.exists ||
            advisorData == null ||
            advisorData['role'] != UserRole.staffAdvisor.firestoreValue ||
            advisorData['accountStatus'] !=
                AccountStatus.approved.firestoreValue) {
          return const AuthActionResult(
            success: false,
            message:
                'Selected Staff Advisor must be an approved Staff Advisor account.',
          );
        }
      }

      final credential = await _auth.createUserWithEmailAndPassword(
        email: request.email.trim(),
        password: request.password,
      );

      final uid = credential.user?.uid;
      if (uid == null) {
        return const AuthActionResult(
          success: false,
          message: 'Registration failed: missing Firebase UID.',
        );
      }

      await credential.user?.updateDisplayName(request.name.trim());

      final profile = UserProfile(
        uid: uid,
        name: request.name.trim(),
        email: request.email.trim().toLowerCase(),
        role: request.role,
        accountStatus: AccountStatus.pending,
        approvalStatus: AccountStatus.pending.firestoreValue,
        phoneNumber: request.phoneNumber,
        createdAt: DateTime.now().toUtc(),
        dateOfBirth: request.dateOfBirth,
        department: request.department,
        batch: request.batch,
        currentSemester: request.currentSemester,
        cgpa: request.cgpa,
        skills: request.skills,
        interests: request.interests,
        assignedStaffAdvisorUid: request.assignedStaffAdvisorUid,
        assignedClass: request.assignedClass,
      );

      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .set(
            profile.toFirestoreMap(
              serverTimestamp: FieldValue.serverTimestamp(),
            ),
          );

      // Pending accounts must never retain an active dashboard session.
      await _auth.signOut();

      return AuthActionResult(
        success: true,
        isPendingApproval: true,
        profile: profile,
        message: _pendingStatusMessageForRole(request.role),
      );
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(
        success: false,
        message: _mapFirebaseAuthError(e),
      );
    } on AuthServiceException catch (e) {
      return AuthActionResult(success: false, message: e.message);
    } catch (e) {
      return AuthActionResult(
        success: false,
        message: 'Registration failed: ${e.toString()}',
      );
    }
  }

  Future<AuthActionResult> _provisionViaBackend(
    RegistrationRequest request,
  ) async {
    final idToken = await _auth.currentUser?.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      return const AuthActionResult(
        success: false,
        message: 'Administrator session token unavailable.',
      );
    }

    final uri = Uri.parse(
      '${AppConstants.backendBaseUrl}/api/admin/provision-user',
    );
    final response = await _httpClient.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      },
      body: jsonEncode(request.toBackendPayload()),
    );

    if (response.statusCode == 201) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final createdProfile = UserProfile.fromMap(body);
      return AuthActionResult(
        success: true,
        profile: createdProfile,
        message:
            '${request.role.displayName} account provisioned and approved successfully.',
      );
    }

    String detail = 'Backend provisioning failed (${response.statusCode}).';
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['detail'] != null) {
        detail = body['detail'].toString();
      }
    } catch (_) {}

    return AuthActionResult(success: false, message: detail);
  }

  @override
  Future<AuthActionResult> sendPasswordResetEmail(String email) async {
    try {
      _ensureFirebaseConfigured();
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const AuthActionResult(
        success: true,
        message:
            'Password reset instructions have been sent to your registered email address.',
      );
    } on FirebaseAuthException catch (e) {
      return AuthActionResult(
        success: false,
        message: _mapFirebaseAuthError(e),
      );
    } on AuthServiceException catch (e) {
      return AuthActionResult(success: false, message: e.message);
    } catch (_) {
      return const AuthActionResult(
        success: false,
        message: 'Unable to send password reset email right now.',
      );
    }
  }

  @override
  Future<List<StaffAdvisorOption>> fetchApprovedStaffAdvisors() async {
    if (!isFirebaseReady) {
      return const [];
    }

    final querySnapshot = await _firestore
        .collection(AppConstants.usersCollection)
        .where('role', isEqualTo: UserRole.staffAdvisor.firestoreValue)
        .where('accountStatus', isEqualTo: AccountStatus.approved.firestoreValue)
        .get();

    final advisors = querySnapshot.docs
        .map(
          (doc) => StaffAdvisorOption.fromUserProfile(
            UserProfile.fromMap(doc.data(), documentId: doc.id),
          ),
        )
        .toList();

    advisors.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return advisors;
  }

  @override
  Future<List<UserProfile>> fetchPendingApprovalsForApprover(
    UserProfile approver,
  ) async {
    if (!isFirebaseReady ||
        approver.accountStatus != AccountStatus.approved) {
      return const [];
    }

    if (approver.role == UserRole.staffAdvisor) {
      final snapshot = await _firestore
          .collection(AppConstants.usersCollection)
          .where('assignedStaffAdvisorUid', isEqualTo: approver.uid)
          .where('accountStatus', isEqualTo: AccountStatus.pending.firestoreValue)
          .get();

      return snapshot.docs
          .map((doc) => UserProfile.fromMap(doc.data(), documentId: doc.id))
          .where(
            (u) =>
                u.role == UserRole.student ||
                u.role == UserRole.studentCoordinator,
          )
          .toList();
    }

    if (approver.role == UserRole.placementCoordinator) {
      final snapshot = await _firestore
          .collection(AppConstants.usersCollection)
          .where('role', isEqualTo: UserRole.staffAdvisor.firestoreValue)
          .where('accountStatus', isEqualTo: AccountStatus.pending.firestoreValue)
          .get();

      return snapshot.docs
          .map((doc) => UserProfile.fromMap(doc.data(), documentId: doc.id))
          .toList();
    }

    // Administrators do not approve Students, Student Coordinators, or Staff Advisors.
    return const [];
  }

  @override
  Future<AuthActionResult> reviewPendingRegistration({
    required UserProfile approver,
    required UserProfile targetUser,
    required bool approve,
    String? rejectionReason,
  }) async {
    try {
      _ensureFirebaseConfigured();

      final authError = validateApprovalPermission(
        approver: approver,
        targetUser: targetUser,
      );
      if (authError != null) {
        return AuthActionResult(success: false, message: authError);
      }

      final newStatus =
          approve ? AccountStatus.approved : AccountStatus.rejected;
      final trimmedReason = rejectionReason?.trim();

      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(targetUser.uid)
          .update({
        'accountStatus': newStatus.firestoreValue,
        'approvalStatus': newStatus.firestoreValue,
        'approvedByUid': approver.uid,
        'approvedAt': FieldValue.serverTimestamp(),
        'rejectionReason': approve
            ? null
            : (trimmedReason != null && trimmedReason.isNotEmpty
                ? trimmedReason
                : null),
      });

      final updated = targetUser.copyWith(
        accountStatus: newStatus,
        approvalStatus: newStatus.firestoreValue,
        approvedByUid: approver.uid,
        approvedAt: DateTime.now().toUtc(),
        rejectionReason: approve ? null : trimmedReason,
      );

      return AuthActionResult(
        success: true,
        profile: updated,
        message: approve
            ? '${targetUser.name} (${targetUser.role.displayName}) has been approved.'
            : '${targetUser.name} (${targetUser.role.displayName}) registration was rejected.',
      );
    } on FirebaseException catch (e) {
      return AuthActionResult(
        success: false,
        message: e.message ?? 'Permission denied updating approval status.',
      );
    } on AuthServiceException catch (e) {
      return AuthActionResult(success: false, message: e.message);
    } catch (_) {
      return const AuthActionResult(
        success: false,
        message: 'Unable to update registration approval status.',
      );
    }
  }

  /// Centralized role-based approval guard shared with tests and UI.
  static String? validateApprovalPermission({
    required UserProfile approver,
    required UserProfile targetUser,
  }) {
    if (approver.accountStatus != AccountStatus.approved) {
      return 'Only approved accounts can review registrations.';
    }
    if (approver.uid == targetUser.uid) {
      return 'A user cannot approve or reject their own registration.';
    }
    if (targetUser.accountStatus != AccountStatus.pending) {
      return 'Only pending registration requests can be reviewed.';
    }

    switch (targetUser.role) {
      case UserRole.student:
      case UserRole.studentCoordinator:
        if (approver.role != UserRole.staffAdvisor ||
            targetUser.assignedStaffAdvisorUid != approver.uid) {
          return 'Only the assigned Staff Advisor can approve or reject this ${targetUser.role.displayName} registration.';
        }
        return null;
      case UserRole.staffAdvisor:
        if (approver.role != UserRole.placementCoordinator) {
          return 'Only an approved Placement Coordinator can approve or reject Staff Advisor registrations.';
        }
        return null;
      case UserRole.placementCoordinator:
        if (approver.role != UserRole.administrator) {
          return 'Only an approved Administrator can approve Placement Coordinator accounts.';
        }
        return null;
      case UserRole.administrator:
        return 'Administrator accounts must be provisioned through the secure Administrator workflow.';
    }
  }

  static String _pendingStatusMessageForRole(UserRole role) {
    switch (role) {
      case UserRole.student:
      case UserRole.studentCoordinator:
        return 'Your registration is awaiting Staff Advisor approval.';
      case UserRole.staffAdvisor:
        return 'Awaiting Placement Coordinator approval.';
      case UserRole.placementCoordinator:
      case UserRole.administrator:
        return 'Your ${role.displayName} registration is awaiting approval.';
    }
  }

  static String _rejectedStatusMessage(UserProfile profile) {
    final reasonPart = profile.rejectionReason != null &&
            profile.rejectionReason!.trim().isNotEmpty
        ? ' Reason: ${profile.rejectionReason}'
        : '';
    switch (profile.role) {
      case UserRole.student:
      case UserRole.studentCoordinator:
        return 'Your registration has been rejected. Please contact your Staff Advisor.$reasonPart';
      case UserRole.staffAdvisor:
        return 'Your registration has been rejected. Please contact your Placement Coordinator.$reasonPart';
      case UserRole.placementCoordinator:
      case UserRole.administrator:
        return 'Your registration has been rejected.$reasonPart';
    }
  }

  @override
  Future<void> signOut() async {
    if (isFirebaseReady) {
      await _auth.signOut();
    }
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'invalid-email':
        return 'The email address format is invalid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password. Please check your credentials.';
      case 'user-disabled':
        return 'This account has been disabled. Contact an Administrator.';
      case 'weak-password':
        return 'Password does not satisfy security strength requirements.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error while reaching Firebase. Check your connection.';
      default:
        return e.message ?? 'Authentication error (${e.code}).';
    }
  }
}
