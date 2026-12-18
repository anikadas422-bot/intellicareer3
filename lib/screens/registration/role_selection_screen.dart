import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/user_role.dart';
import '../../routing/app_routes.dart';
import '../../services/auth_controller.dart';
import '../../widgets/auth_page_scaffold.dart';
import '../../widgets/intellicareer_logo.dart';
import '../../widgets/status_banner.dart';

/// Registration Role Selection screen showing all five user roles as selectable cards.
class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({
    super.key,
    required this.authController,
  });

  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    final isAdminSignedIn =
        authController.currentUser?.role == UserRole.administrator &&
            authController.isAuthenticated;

    return AuthPageScaffold(
      maxWidth: 800,
      brandVariant: BrandingVariant.roleHeader,
      brandSubtitle: 'Account Registration',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Select Your Role',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.darkNavyBlue,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose an account type to open its dedicated registration form.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.greyBlue,
                          fontSize: 13.5,
                        ),
                  ),
                ],
              ),
              TextButton.icon(
                key: const Key('role_selection_back_to_login'),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Back to Login'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          StatusBanner(
            tone: isAdminSignedIn ? BannerTone.info : BannerTone.warning,
            title: isAdminSignedIn
                ? 'Administrator Provisioning Session Active'
                : 'Role-Based Approval Policy',
            message: isAdminSignedIn
                ? 'Administrator and Placement Coordinator provisioning is active. Student and Student Coordinator approvals are managed by their assigned Staff Advisor, and Staff Advisor approvals are managed by the Placement Coordinator.'
                : 'Student and Student Coordinator registrations require approval from their assigned Staff Advisor. Staff Advisor registrations require Placement Coordinator approval. Administrator accounts cannot be self-registered publicly.',
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 620 ? 2 : 1;
              final spacing = 14.0;
              final cardWidth = columns == 1
                  ? constraints.maxWidth
                  : (constraints.maxWidth - spacing) / 2;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: UserRole.values.map((role) {
                  return SizedBox(
                    width: cardWidth,
                    child: _RoleSelectionCard(
                      role: role,
                      onTap: () {
                        Navigator.of(context).pushNamed(
                          AppRoutes.registrationForm,
                          arguments: role,
                        );
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 20),
          Center(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Back to Login'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleSelectionCard extends StatefulWidget {
  const _RoleSelectionCard({
    required this.role,
    required this.onTap,
  });

  final UserRole role;
  final VoidCallback onTap;

  @override
  State<_RoleSelectionCard> createState() => _RoleSelectionCardState();
}

class _RoleSelectionCardState extends State<_RoleSelectionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final role = widget.role;
    final String badgeLabel;
    final Color badgeColor;
    switch (role) {
      case UserRole.student:
      case UserRole.studentCoordinator:
        badgeLabel = 'Staff Advisor Approval';
        badgeColor = AppColors.brightCyanBlue;
      case UserRole.staffAdvisor:
        badgeLabel = 'Placement Coordinator Approval';
        badgeColor = AppColors.brightCyanBlue;
      case UserRole.placementCoordinator:
        badgeLabel = 'Authorized Approval';
        badgeColor = AppColors.warningAmber;
      case UserRole.administrator:
        badgeLabel = 'Admin Provisioned';
        badgeColor = AppColors.errorRed;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        key: Key('role_card_${role.firestoreValue}'),
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _hovered ? AppColors.offWhite : AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hovered ? AppColors.brightCyanBlue : AppColors.softBlue,
              width: _hovered ? 1.6 : 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: _hovered
                    ? const Color(0x1800ABE4)
                    : const Color(0x0A20375D),
                blurRadius: _hovered ? 16 : 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      role.icon,
                      color: AppColors.brightCyanBlue,
                      size: 22,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badgeLabel,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                role.displayName,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.darkNavyBlue,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                role.shortDescription,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.greyBlue,
                      height: 1.4,
                    ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Continue',
                    style: TextStyle(
                      color: _hovered
                          ? AppColors.brightCyanBlue
                          : AppColors.darkNavyBlue,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: _hovered
                        ? AppColors.brightCyanBlue
                        : AppColors.darkNavyBlue,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
