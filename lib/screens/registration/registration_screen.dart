import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/user_role.dart';
import '../../routing/app_routes.dart';
import '../../services/auth_controller.dart';
import '../../services/auth_service.dart';
import '../../widgets/auth_page_scaffold.dart';
import '../../widgets/intellicareer_logo.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_banner.dart';
import 'forms/administrator_registration_form.dart';
import 'forms/placement_coordinator_registration_form.dart';
import 'forms/staff_advisor_registration_form.dart';
import 'forms/student_coordinator_registration_form.dart';
import 'forms/student_registration_form.dart';

/// Displays only the selected role's registration form and handles completion state.
class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({
    super.key,
    required this.role,
    required this.authController,
  });

  final UserRole role;
  final AuthController authController;

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  AuthActionResult? _completedResult;

  void _handleSuccess(AuthActionResult result) {
    setState(() => _completedResult = result);
  }

  Widget _buildRoleForm() {
    switch (widget.role) {
      case UserRole.student:
        return StudentRegistrationForm(
          authController: widget.authController,
          onSuccess: _handleSuccess,
        );
      case UserRole.studentCoordinator:
        return StudentCoordinatorRegistrationForm(
          authController: widget.authController,
          onSuccess: _handleSuccess,
        );
      case UserRole.staffAdvisor:
        return StaffAdvisorRegistrationForm(
          authController: widget.authController,
          onSuccess: _handleSuccess,
        );
      case UserRole.placementCoordinator:
        return PlacementCoordinatorRegistrationForm(
          authController: widget.authController,
          onSuccess: _handleSuccess,
        );
      case UserRole.administrator:
        return AdministratorRegistrationForm(
          authController: widget.authController,
          onSuccess: _handleSuccess,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        return AuthPageScaffold(
          maxWidth: 600,
          brandVariant: BrandingVariant.roleHeader,
          brandSubtitle: '${widget.role.displayName} Registration',
          child: _completedResult != null
              ? _RegistrationSuccessView(
                  role: widget.role,
                  result: _completedResult!,
                  authController: widget.authController,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.lightBlue,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                widget.role.icon,
                                color: AppColors.brightCyanBlue,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${widget.role.displayName} Registration',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          color: AppColors.darkNavyBlue,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.2,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Fields marked * are mandatory',
                                    style: TextStyle(
                                      color: AppColors.greyBlue,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        TextButton.icon(
                          key: const Key('registration_change_role_button'),
                          onPressed: widget.authController.isSubmitting
                              ? null
                              : () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                          label: const Text('Change Role'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: AppColors.softBlue, height: 1),
                    const SizedBox(height: 18),
                    _buildRoleForm(),
                    const SizedBox(height: 16),
                    Center(
                      child: TextButton(
                        key: const Key('registration_back_to_login_button'),
                        onPressed: widget.authController.isSubmitting
                            ? null
                            : () {
                                Navigator.of(context).pushNamedAndRemoveUntil(
                                  AppRoutes.login,
                                  (route) => false,
                                );
                              },
                        child: const Text('Back to Login'),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _RegistrationSuccessView extends StatelessWidget {
  const _RegistrationSuccessView({
    required this.role,
    required this.result,
    required this.authController,
  });

  final UserRole role;
  final AuthActionResult result;
  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    final isPending = result.isPendingApproval;
    final canOpenDashboard =
        !isPending && authController.isAuthenticated && authController.currentUser != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StatusBanner(
          key: const Key('registration_result_banner'),
          tone: isPending ? BannerTone.warning : BannerTone.success,
          title: isPending
              ? 'Registration Submitted — Awaiting Approval'
              : 'Account Created Successfully',
          message: result.message,
        ),
        const SizedBox(height: 20),
        if (result.profile != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.offWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.softBlue),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Account Summary',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.darkNavyBlue,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                _SummaryRow(label: 'Name', value: result.profile!.name),
                _SummaryRow(label: 'Email', value: result.profile!.email),
                _SummaryRow(label: 'Role', value: result.profile!.role.displayName),
                _SummaryRow(
                  label: 'Status',
                  value: result.profile!.accountStatus.displayLabel,
                ),
                if (result.profile!.assignedStaffAdvisorUid != null)
                  _SummaryRow(
                    label: 'Assigned Staff Advisor UID',
                    value: result.profile!.assignedStaffAdvisorUid!,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
        ],
        if (canOpenDashboard)
          PrimaryButton(
            key: const Key('registration_continue_dashboard_button'),
            label: 'Continue to ${authController.currentUser!.role.displayName} Dashboard',
            onPressed: () {
              final target = AppRoutes.dashboardRouteForRole(
                authController.currentUser!.role,
              );
              Navigator.of(context).pushNamedAndRemoveUntil(
                target,
                (route) => false,
              );
            },
          )
        else
          PrimaryButton(
            key: const Key('registration_return_login_button'),
            label: 'Back to Login',
            onPressed: () {
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.login,
                (route) => false,
              );
            },
          ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.greyBlue,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.darkNavyBlue,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
