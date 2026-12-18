import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/dashboards/role_dashboard_screen.dart';
import '../screens/registration/registration_screen.dart';
import '../screens/registration/role_selection_screen.dart';
import '../services/auth_controller.dart';
import 'app_routes.dart';

/// Role-guarded route generator preventing unauthorized access to protected dashboards.
class AppRouter {
  AppRouter({required this.authController});

  final AuthController authController;

  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? AppRoutes.login;

    switch (name) {
      case AppRoutes.login:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => LoginScreen(authController: authController),
        );

      case AppRoutes.forgotPassword:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => ForgotPasswordScreen(authController: authController),
        );

      case AppRoutes.roleSelection:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => RoleSelectionScreen(authController: authController),
        );

      case AppRoutes.registrationForm:
        final role = settings.arguments is UserRole
            ? settings.arguments as UserRole
            : UserRole.student;
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => RegistrationScreen(
            role: role,
            authController: authController,
          ),
        );

      case AppRoutes.studentDashboard:
        return _guardedDashboardRoute(settings, UserRole.student);

      case AppRoutes.studentCoordinatorDashboard:
        return _guardedDashboardRoute(settings, UserRole.studentCoordinator);

      case AppRoutes.staffAdvisorDashboard:
        return _guardedDashboardRoute(settings, UserRole.staffAdvisor);

      case AppRoutes.placementCoordinatorDashboard:
        return _guardedDashboardRoute(settings, UserRole.placementCoordinator);

      case AppRoutes.administratorDashboard:
        return _guardedDashboardRoute(settings, UserRole.administrator);

      default:
        return MaterialPageRoute<void>(
          settings: const RouteSettings(name: AppRoutes.login),
          builder: (_) => LoginScreen(authController: authController),
        );
    }
  }

  Route<void> _guardedDashboardRoute(
    RouteSettings settings,
    UserRole requiredRole,
  ) {
    if (!authController.isAuthenticated) {
      return MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.login),
        builder: (_) => LoginScreen(authController: authController),
      );
    }

    // RoleDashboardScreen also enforces role matching and displays an
    // explicit Unauthorized Access Prevented state if mismatched.
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => RoleDashboardScreen(
        expectedRole: requiredRole,
        authController: authController,
      ),
    );
  }
}
