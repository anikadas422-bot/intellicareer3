import 'account_status.dart';
import 'user_role.dart';

/// Firestore user record stored under `users/{uid}`.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.accountStatus,
    this.phoneNumber,
    this.createdAt,
    this.dateOfBirth,
    this.department,
    this.batch,
    this.currentSemester,
    this.cgpa,
    this.skills = const [],
    this.interests = const [],
    this.assignedStaffAdvisorUid,
    this.assignedClass,
    this.approvalStatus,
    this.approvedByUid,
    this.approvedAt,
    this.rejectionReason,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final AccountStatus accountStatus;
  final String? phoneNumber;
  final DateTime? createdAt;

  // Role-specific fields
  final String? dateOfBirth;
  final String? department;
  final String? batch;
  final int? currentSemester;
  final double? cgpa;
  final List<String> skills;
  final List<String> interests;
  final String? assignedStaffAdvisorUid;
  final String? assignedClass;

  // Approval tracking fields
  final String? approvalStatus;
  final String? approvedByUid;
  final DateTime? approvedAt;
  final String? rejectionReason;

  static DateTime? _parseDateTime(dynamic raw) {
    if (raw is String) {
      return DateTime.tryParse(raw);
    }
    if (raw != null && raw.toString().contains('Timestamp')) {
      try {
        return (raw as dynamic).toDate() as DateTime?;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  factory UserProfile.fromMap(Map<String, dynamic> map, {String? documentId}) {
    final accountStatus = AccountStatus.fromString(
      map['accountStatus'] as String?,
    );

    return UserProfile(
      uid: (map['uid'] as String?) ?? documentId ?? '',
      name: (map['name'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      role: UserRole.fromString(map['role'] as String?) ?? UserRole.student,
      accountStatus: accountStatus,
      phoneNumber: map['phoneNumber'] as String?,
      createdAt: _parseDateTime(map['createdAt']),
      dateOfBirth: map['dateOfBirth'] as String?,
      department: map['department'] as String?,
      batch: map['batch'] as String?,
      currentSemester: (map['currentSemester'] as num?)?.toInt(),
      cgpa: (map['cgpa'] as num?)?.toDouble(),
      skills: (map['skills'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      interests: (map['interests'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      assignedStaffAdvisorUid: map['assignedStaffAdvisorUid'] as String?,
      assignedClass: map['assignedClass'] as String?,
      approvalStatus:
          (map['approvalStatus'] as String?) ?? accountStatus.firestoreValue,
      approvedByUid: map['approvedByUid'] as String?,
      approvedAt: _parseDateTime(map['approvedAt']),
      rejectionReason: map['rejectionReason'] as String?,
    );
  }

  /// Serializes to Cloud Firestore `users/{uid}` format. Never includes passwords.
  Map<String, dynamic> toFirestoreMap({Object? serverTimestamp}) {
    final resolvedApprovalStatus =
        approvalStatus ?? accountStatus.firestoreValue;
    final base = <String, dynamic>{
      'uid': uid,
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'role': role.firestoreValue,
      'accountStatus': accountStatus.firestoreValue,
      'approvalStatus': resolvedApprovalStatus,
      'approvedByUid': approvedByUid,
      'approvedAt': approvedAt?.toUtc().toIso8601String(),
      'rejectionReason': rejectionReason,
      'createdAt': serverTimestamp ??
          (createdAt ?? DateTime.now().toUtc()).toIso8601String(),
    };

    if (role == UserRole.administrator) {
      return base;
    }

    base['phoneNumber'] = phoneNumber;
    base['dateOfBirth'] = dateOfBirth;
    base['department'] = department;

    switch (role) {
      case UserRole.student:
        base['batch'] = batch;
        base['currentSemester'] = currentSemester;
        base['cgpa'] = cgpa;
        base['skills'] = skills;
        base['interests'] = interests;
        base['assignedStaffAdvisorUid'] = assignedStaffAdvisorUid;
      case UserRole.studentCoordinator:
        base['currentSemester'] = currentSemester;
        base['assignedStaffAdvisorUid'] = assignedStaffAdvisorUid;
      case UserRole.staffAdvisor:
        base['assignedClass'] = assignedClass;
      case UserRole.placementCoordinator:
      case UserRole.administrator:
        break;
    }

    return base;
  }

  UserProfile copyWith({
    AccountStatus? accountStatus,
    String? approvalStatus,
    String? approvedByUid,
    DateTime? approvedAt,
    String? rejectionReason,
  }) {
    return UserProfile(
      uid: uid,
      name: name,
      email: email,
      role: role,
      accountStatus: accountStatus ?? this.accountStatus,
      phoneNumber: phoneNumber,
      createdAt: createdAt,
      dateOfBirth: dateOfBirth,
      department: department,
      batch: batch,
      currentSemester: currentSemester,
      cgpa: cgpa,
      skills: skills,
      interests: interests,
      assignedStaffAdvisorUid: assignedStaffAdvisorUid,
      assignedClass: assignedClass,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      approvedByUid: approvedByUid ?? this.approvedByUid,
      approvedAt: approvedAt ?? this.approvedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }
}

/// Approved Staff Advisor option fetched dynamically from Firestore `users`.
class StaffAdvisorOption {
  const StaffAdvisorOption({
    required this.uid,
    required this.name,
    required this.email,
    required this.department,
    this.assignedClass,
  });

  final String uid;
  final String name;
  final String email;
  final String department;
  final String? assignedClass;

  String get displayLabel {
    final details = [
      department,
      if (assignedClass != null && assignedClass!.isNotEmpty) assignedClass!,
    ].join(' • ');
    return '$name ($details)';
  }

  factory StaffAdvisorOption.fromUserProfile(UserProfile profile) {
    return StaffAdvisorOption(
      uid: profile.uid,
      name: profile.name,
      email: profile.email,
      department: profile.department ?? '',
      assignedClass: profile.assignedClass,
    );
  }
}
