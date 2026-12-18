import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/validators/form_validators.dart';
import '../../../models/user_role.dart';
import '../../../services/auth_controller.dart';
import '../../../services/auth_service.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/password_field_with_rules.dart';
import '../../../widgets/primary_button.dart';
import '../../../widgets/status_banner.dart';

/// Administrator provisioning form containing only Name, Email, Password, and Confirm Password.
///
/// Public self-registration is strictly blocked; only an approved signed-in Administrator
/// may submit this form via the trusted Python backend.
class AdministratorRegistrationForm extends StatefulWidget {
  const AdministratorRegistrationForm({
    super.key,
    required this.authController,
    required this.onSuccess,
  });

  final AuthController authController;
  final ValueChanged<AuthActionResult> onSuccess;

  @override
  State<AdministratorRegistrationForm> createState() =>
      _AdministratorRegistrationFormState();
}

class _AdministratorRegistrationFormState
    extends State<AdministratorRegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String? _errorMessage;

  bool get _isAuthorizedAdmin =>
      widget.authController.isAuthenticated &&
      widget.authController.currentUser?.role == UserRole.administrator;

  bool get _isFormValid {
    return _isAuthorizedAdmin &&
        FormValidators.validateFullName(_nameController.text, label: 'Name') ==
            null &&
        FormValidators.validateEmail(_emailController.text) == null &&
        FormValidators.validatePassword(_passwordController.text) == null &&
        FormValidators.validateConfirmPassword(
              _confirmPasswordController.text,
              _passwordController.text,
            ) ==
            null;
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false) || !_isFormValid) {
      return;
    }

    final request = RegistrationRequest(
      role: UserRole.administrator,
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    final result = await widget.authController.register(request);
    if (!mounted) return;
    if (result.success) {
      widget.onSuccess(result);
    } else {
      setState(() => _errorMessage = result.message);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = widget.authController.isSubmitting;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBanner(
            key: const Key('admin_provisioning_security_banner'),
            tone: _isAuthorizedAdmin ? BannerTone.info : BannerTone.error,
            title: _isAuthorizedAdmin
                ? 'Authorized Administrator Provisioning'
                : 'Public Administrator Registration Disabled',
            message: _isAuthorizedAdmin
                ? 'This Administrator account will be provisioned securely through the trusted backend.'
                : 'Administrator accounts must be provisioned through an authorized Administrator session or the secure backend bootstrap script (backend/scripts/bootstrap_admin.py). Public registration is blocked.',
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            StatusBanner(
              tone: BannerTone.error,
              title: 'Provisioning Error',
              message: _errorMessage!,
            ),
          ],
          const SizedBox(height: 18),
          AppTextField(
            key: const Key('admin_name_field'),
            label: 'Name',
            controller: _nameController,
            hintText: 'Enter administrator name',
            enabled: !isSubmitting && _isAuthorizedAdmin,
            prefixIcon: const Icon(
              Icons.admin_panel_settings_outlined,
              color: AppColors.greyBlue,
              size: 20,
            ),
            validator: (val) =>
                FormValidators.validateFullName(val, label: 'Name'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          AppTextField(
            key: const Key('admin_email_field'),
            label: 'Email Address',
            controller: _emailController,
            hintText: 'admin@intellicareer.edu',
            keyboardType: TextInputType.emailAddress,
            enabled: !isSubmitting && _isAuthorizedAdmin,
            prefixIcon: const Icon(
              Icons.mail_outline_rounded,
              color: AppColors.greyBlue,
              size: 20,
            ),
            validator: FormValidators.validateEmail,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          PasswordAndConfirmFields(
            passwordController: _passwordController,
            confirmPasswordController: _confirmPasswordController,
            enabled: !isSubmitting && _isAuthorizedAdmin,
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            key: const Key('admin_submit_button'),
            label: 'Provision Administrator',
            isLoading: isSubmitting,
            onPressed: _isFormValid ? _submit : null,
          ),
        ],
      ),
    );
  }
}
