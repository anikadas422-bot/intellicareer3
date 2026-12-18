import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'routing/app_router.dart';
import 'routing/app_routes.dart';
import 'services/auth_controller.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseReady = false;
  if (DefaultFirebaseOptions.isConfigured) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      firebaseReady = true;
    } catch (_) {
      firebaseReady = false;
    }
  }

  final authController = AuthController(
    repository: FirebaseAuthRepository(isFirebaseReady: firebaseReady),
  );
  if (firebaseReady) {
    await authController.restoreSession();
  }

  runApp(IntelliCareerApp(authController: authController));
}

class IntelliCareerApp extends StatelessWidget {
  const IntelliCareerApp({
    super.key,
    required this.authController,
    this.useGoogleFonts = true,
  });

  final AuthController authController;
  final bool useGoogleFonts;

  @override
  Widget build(BuildContext context) {
    final router = AppRouter(authController: authController);
    final initialRoute = authController.isAuthenticated &&
            authController.currentUser != null
        ? AppRoutes.dashboardRouteForRole(authController.currentUser!.role)
        : AppRoutes.login;

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(useGoogleFonts: useGoogleFonts),
      initialRoute: initialRoute,
      onGenerateRoute: router.onGenerateRoute,
    );
  }
}
