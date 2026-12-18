import 'package:flutter/material.dart';

/// Official IntelliCareer user roles matching Cloud Firestore `role` values.
enum UserRole {
  student(
    firestoreValue: 'student',
    displayName: 'Student',
    shortDescription:
        'Access placement readiness, academic profile, and career opportunities.',
    icon: Icons.school_outlined,
    isPrivileged: false,
  ),
  studentCoordinator(
    firestoreValue: 'student_coordinator',
    displayName: 'Student Coordinator',
    shortDescription:
        'Assist department placement drives under an approved Staff Advisor.',
    icon: Icons.groups_outlined,
    isPrivileged: true,
  ),
  staffAdvisor(
    firestoreValue: 'staff_advisor',
    displayName: 'Staff Advisor',
    shortDescription:
        'Guide assigned classes, verify student records, and coordinate placements.',
    icon: Icons.supervisor_account_outlined,
    isPrivileged: true,
  ),
  placementCoordinator(
    firestoreValue: 'placement_coordinator',
    displayName: 'Placement Coordinator',
    shortDescription:
        'Manage institutional recruitment workflows and department placement drives.',
    icon: Icons.work_outline_rounded,
    isPrivileged: true,
  ),
  administrator(
    firestoreValue: 'administrator',
    displayName: 'Administrator',
    shortDescription:
        'Provision privileged accounts, manage approvals, and oversee system governance.',
    icon: Icons.admin_panel_settings_outlined,
    isPrivileged: true,
  );

  const UserRole({
    required this.firestoreValue,
    required this.displayName,
    required this.shortDescription,
    required this.icon,
    required this.isPrivileged,
  });

  final String firestoreValue;
  final String displayName;
  final String shortDescription;
  final IconData icon;
  final bool isPrivileged;

  bool get isAdministrator => this == UserRole.administrator;

  static UserRole? fromString(String? value) {
    if (value == null) return null;
    for (final role in UserRole.values) {
      if (role.firestoreValue == value) {
        return role;
      }
    }
    return null;
  }
}
