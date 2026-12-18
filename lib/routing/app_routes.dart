import '../../models/user_role.dart';

/// Named route constants for IntelliCareer authentication and role-based dashboards.
class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';
  static const String roleSelection = '/register';
  static const String registrationForm = '/register/form';

  static const String studentDashboard = '/dashboard/student';
  static const String studentCoordinatorDashboard =
      '/dashboard/student-coordinator';
  static const String staffAdvisorDashboard = '/dashboard/staff-advisor';
  static const String placementCoordinatorDashboard =
      '/dashboard/placement-coordinator';
  static const String administratorDashboard = '/dashboard/administrator';

  static String dashboardRouteForRole(UserRole role) {
    switch (role) {
      case UserRole.student:
        return studentDashboard;
      case UserRole.studentCoordinator:
        return studentCoordinatorDashboard;
      case UserRole.staffAdvisor:
        return staffAdvisorDashboard;
      case UserRole.placementCoordinator:
        return placementCoordinatorDashboard;
      case UserRole.administrator:
        return administratorDashboard;
    }
  }
}
