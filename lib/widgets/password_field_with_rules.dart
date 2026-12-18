import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/validators/form_validators.dart';
import 'field_label.dart';

/// Reusable password + confirm password section with live validation indicators.
class PasswordAndConfirmFields extends StatefulWidget {
  const PasswordAndConfirmFields({
    super.key,
    required this.passwordController,
    required this.confirmPasswordController,
    this.onChanged,
    this.enabled = true,
  });

  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final VoidCallback? onChanged;
  final bool enabled;

  @override
  State<PasswordAndConfirmFields> createState() =>
      _PasswordAndConfirmFieldsState();
}

class _PasswordAndConfirmFieldsState extends State<PasswordAndConfirmFields> {
  final FocusNode _passwordFocusNode = FocusNode();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _showRequirementsPanel = false;
  bool _hasBlurredPassword = false;

  @override
  void initState() {
    super.initState();
    _passwordFocusNode.addListener(_handlePasswordFocusChange);
    widget.passwordController.addListener(_handleTextUpdate);
    widget.confirmPasswordController.addListener(_handleTextUpdate);
  }

  void _handlePasswordFocusChange() {
    if (!mounted) return;
    setState(() {
      if (_passwordFocusNode.hasFocus) {
        _showRequirementsPanel = true;
      } else if (widget.passwordController.text.isNotEmpty) {
        _hasBlurredPassword = true;
        _showRequirementsPanel = true;
      }
    });
  }

  void _handleTextUpdate() {
    if (!mounted) return;
    if (widget.passwordController.text.isNotEmpty && !_showRequirementsPanel) {
      _showRequirementsPanel = true;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _passwordFocusNode.removeListener(_handlePasswordFocusChange);
    widget.passwordController.removeListener(_handleTextUpdate);
    widget.confirmPasswordController.removeListener(_handleTextUpdate);
    _passwordFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final password = widget.passwordController.text;
    final confirm = widget.confirmPasswordController.text;
    final eval = FormValidators.evaluatePassword(password);
    final showRedErrors = _hasBlurredPassword && password.isNotEmpty;
    final passwordsMatch =
        confirm.isNotEmpty && password.isNotEmpty && confirm == password;
    final showMismatch = confirm.isNotEmpty && confirm != password;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel(label: 'Password', isRequired: true),
        TextFormField(
          key: const Key('registration_password_field'),
          controller: widget.passwordController,
          focusNode: _passwordFocusNode,
          enabled: widget.enabled,
          obscureText: _obscurePassword,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: FormValidators.validatePassword,
          onChanged: (_) {
            if (!_showRequirementsPanel) {
              setState(() => _showRequirementsPanel = true);
            }
            widget.onChanged?.call();
          },
          style: const TextStyle(
            color: AppColors.darkNavyBlue,
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: 'Create a strong password',
            prefixIcon: const Icon(
              Icons.lock_outline_rounded,
              color: AppColors.greyBlue,
              size: 20,
            ),
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.greyBlue,
                size: 20,
              ),
            ),
          ),
        ),
        if (_showRequirementsPanel) ...[
          const SizedBox(height: 10),
          PasswordRequirementsPanel(
            state: eval,
            showErrorForUnmet: showRedErrors,
          ),
        ],
        const SizedBox(height: 16),
        const FieldLabel(label: 'Confirm Password', isRequired: true),
        TextFormField(
          key: const Key('registration_confirm_password_field'),
          controller: widget.confirmPasswordController,
          enabled: widget.enabled,
          obscureText: _obscureConfirm,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (val) =>
              FormValidators.validateConfirmPassword(val, password),
          onChanged: (_) => widget.onChanged?.call(),
          style: const TextStyle(
            color: AppColors.darkNavyBlue,
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: 'Re-enter your password',
            prefixIcon: const Icon(
              Icons.lock_reset_outlined,
              color: AppColors.greyBlue,
              size: 20,
            ),
            suffixIcon: IconButton(
              tooltip: _obscureConfirm ? 'Show password' : 'Hide password',
              onPressed: () {
                setState(() => _obscureConfirm = !_obscureConfirm);
              },
              icon: Icon(
                _obscureConfirm
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.greyBlue,
                size: 20,
              ),
            ),
          ),
        ),
        if (passwordsMatch) ...[
          const SizedBox(height: 6),
          const Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: AppColors.successGreen,
                size: 16,
              ),
              SizedBox(width: 6),
              Text(
                'Passwords match',
                style: TextStyle(
                  color: AppColors.successGreen,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ] else if (showMismatch) ...[
          const SizedBox(height: 6),
          const Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: AppColors.errorRed,
                size: 16,
              ),
              SizedBox(width: 6),
              Text(
                'Passwords do not match',
                style: TextStyle(
                  color: AppColors.errorRed,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Live password requirements checklist displayed directly beneath the password field.
class PasswordRequirementsPanel extends StatelessWidget {
  const PasswordRequirementsPanel({
    super.key,
    required this.state,
    this.showErrorForUnmet = false,
  });

  final PasswordValidationState state;
  final bool showErrorForUnmet;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('password_requirements_panel'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.offWhite,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: state.isValid
              ? AppColors.successGreen.withValues(alpha: 0.45)
              : AppColors.softBlue,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Password Requirements',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.darkNavyBlue,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          _RequirementItem(
            label: 'Starts with an uppercase letter',
            met: state.startsWithUppercase,
            showErrorForUnmet: showErrorForUnmet,
          ),
          const SizedBox(height: 4),
          _RequirementItem(
            label: 'At least 8 characters',
            met: state.hasMinLength,
            showErrorForUnmet: showErrorForUnmet,
          ),
          const SizedBox(height: 4),
          _RequirementItem(
            label: 'Contains one number',
            met: state.hasNumber,
            showErrorForUnmet: showErrorForUnmet,
          ),
          const SizedBox(height: 4),
          _RequirementItem(
            label: 'Contains one special character',
            met: state.hasSpecialChar,
            showErrorForUnmet: showErrorForUnmet,
          ),
        ],
      ),
    );
  }
}

class _RequirementItem extends StatelessWidget {
  const _RequirementItem({
    required this.label,
    required this.met,
    required this.showErrorForUnmet,
  });

  final String label;
  final bool met;
  final bool showErrorForUnmet;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;

    if (met) {
      color = AppColors.successGreen;
      icon = Icons.check_circle_rounded;
    } else if (showErrorForUnmet) {
      color = AppColors.errorRed;
      icon = Icons.cancel_rounded;
    } else {
      color = AppColors.greyBlue;
      icon = Icons.radio_button_unchecked_rounded;
    }

    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: met ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
