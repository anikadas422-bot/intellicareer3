import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/user_role.dart';
import '../../routing/app_routes.dart';
import '../../services/auth_controller.dart';
import '../../widgets/intellicareer_logo.dart';
import '../../widgets/pending_approvals_section.dart';
import '../../widgets/status_banner.dart';

/// Placeholder role-based dashboard displayed after verified authentication.
///
/// Only authentication, role verification, and sign-out controls are included
/// in this initial development phase.
class RoleDashboardScreen extends StatelessWidget {
  const RoleDashboardScreen({
    super.key,
    required this.expectedRole,
    required this.authController,
  });

  final UserRole expectedRole;
  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authController,
      builder: (context, _) {
        final user = authController.currentUser;
        final isAuthorized = authController.canAccessDashboard(expectedRole);

        if (!isAuthorized || user == null) {
          return Scaffold(
            backgroundColor: AppColors.lightBlue,
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Container(
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.softBlue),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const StatusBanner(
                        key: Key('unauthorized_access_banner'),
                        tone: BannerTone.error,
                        title: 'Unauthorized Access Prevented',
                        message:
                            'You do not have permission to view this dashboard. Please sign in with an authorized account.',
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pushNamedAndRemoveUntil(
                              AppRoutes.login,
                              (route) => false,
                            );
                          },
                          child: const Text('Return to Login'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.lightBlue,
          appBar: AppBar(
            backgroundColor: AppColors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, color: AppColors.softBlue),
            ),
            title: const IntelliCareerLogo(compact: true),
            actions: [
              if (user.role == UserRole.administrator)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TextButton.icon(
                    key: const Key('admin_provision_user_nav'),
                    onPressed: () {
                      Navigator.of(context).pushNamed(AppRoutes.roleSelection);
                    },
                    icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                    label: const Text('Provision Account'),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: OutlinedButton.icon(
                  key: const Key('dashboard_sign_out_button'),
                  onPressed: () async {
                    await authController.signOut();
                    if (!context.mounted) return;
                    Navigator.of(context).pushNamedAndRemoveUntil(
                      AppRoutes.login,
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Sign Out'),
                ),
              ),
            ],
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.softBlue),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1420375D),
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.lightBlue,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              expectedRole.icon,
                              color: AppColors.brightCyanBlue,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${expectedRole.displayName} Dashboard',
                                  key: Key(
                                    'dashboard_title_${expectedRole.firestoreValue}',
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        color: AppColors.darkNavyBlue,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Authenticated Session • Placeholder Dashboard',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: AppColors.greyBlue),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successGreen
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              user.accountStatus.displayLabel,
                              style: const TextStyle(
                                color: AppColors.successGreen,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const StatusBanner(
                        tone: BannerTone.info,
                        title: 'Authentication Phase Complete',
                        message:
                            'Role-based authentication and routing succeeded. Additional dashboard modules will be implemented in the next development phase.',
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppColors.offWhite,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.softBlue),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _InfoLine(label: 'Name', value: user.name),
                            _InfoLine(label: 'Email', value: user.email),
                            _InfoLine(
                              label: 'Role',
                              value: user.role.displayName,
                            ),
                            _InfoLine(label: 'Firebase UID', value: user.uid),
                            if (user.department != null)
                              _InfoLine(
                                label: 'Department',
                                value: user.department!,
                              ),
                            if (user.assignedStaffAdvisorUid != null)
                              _InfoLine(
                                label: 'Assigned Staff Advisor UID',
                                value: user.assignedStaffAdvisorUid!,
                              ),
                            if (user.assignedClass != null)
                              _InfoLine(
                                label: 'Assigned Class',
                                value: user.assignedClass!,
                              ),
                          ],
                        ),
                      ),
                      if (expectedRole == UserRole.staffAdvisor ||
                          expectedRole == UserRole.placementCoordinator) ...[
                        const SizedBox(height: 24),
                        PendingApprovalsSection(
                          authController: authController,
                          approverRole: expectedRole,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 190,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.greyBlue,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.darkNavyBlue,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
