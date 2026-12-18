import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/validators/form_validators.dart';
import '../../services/auth_controller.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_page_scaffold.dart';
import '../../widgets/intellicareer_logo.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_banner.dart';

/// Firebase password reset screen.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    required this.authController,
  });

  final AuthController authController;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  String? _statusMessage;
  bool _isSuccess = false;

  bool get _isEmailValid =>
      FormValidators.validateEmail(_emailController.text) == null;

  Future<void> _submitReset() async {
    setState(() {
      _statusMessage = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final result = await widget.authController.sendPasswordReset(
      _emailController.text,
    );

    if (!mounted) return;
    setState(() {
      _isSuccess = result.success;
      _statusMessage = result.message;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        final isSubmitting = widget.authController.isSubmitting;

        return AuthPageScaffold(
          maxWidth: 460,
          brandVariant: BrandingVariant.roleHeader,
          brandSubtitle: 'Password Recovery',
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reset Password',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.darkNavyBlue,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.25,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Enter your registered email address and we will send a password reset link.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.greyBlue,
                        fontSize: 13.5,
                      ),
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 16),
                  StatusBanner(
                    tone: _isSuccess ? BannerTone.success : BannerTone.error,
                    title: _isSuccess ? 'Reset Email Sent' : 'Reset Failed',
                    message: _statusMessage!,
                  ),
                ],
                const SizedBox(height: 22),
                AppTextField(
                  key: const Key('forgot_password_email_field'),
                  label: 'Email Address',
                  controller: _emailController,
                  hintText: 'student@gmail.com',
                  keyboardType: TextInputType.emailAddress,
                  enabled: !isSubmitting,
                  prefixIcon: const Icon(
                    Icons.mail_outline_rounded,
                    color: AppColors.greyBlue,
                    size: 20,
                  ),
                  validator: FormValidators.validateEmail,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 22),
                PrimaryButton(
                  key: const Key('forgot_password_submit_button'),
                  label: 'Send Reset Link',
                  isLoading: isSubmitting,
                  onPressed: _isEmailValid ? _submitReset : null,
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton.icon(
                    key: const Key('forgot_password_back_to_login'),
                    onPressed: isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Back to Login'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
