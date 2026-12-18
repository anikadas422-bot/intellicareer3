import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validators/form_validators.dart';
import '../../../models/user_role.dart';
import '../../../services/auth_controller.dart';
import '../../../services/auth_service.dart';
import '../../../widgets/app_dropdown_field.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/date_picker_field.dart';
import '../../../widgets/password_field_with_rules.dart';
import '../../../widgets/phone_number_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../widgets/status_banner.dart';

/// Placement Coordinator registration form (kept simple per SRS/SDD).
class PlacementCoordinatorRegistrationForm extends StatefulWidget {
  const PlacementCoordinatorRegistrationForm({
    super.key,
    required this.authController,
    required this.onSuccess,
  });

  final AuthController authController;
  final ValueChanged<AuthActionResult> onSuccess;

  @override
  State<PlacementCoordinatorRegistrationForm> createState() =>
      _PlacementCoordinatorRegistrationFormState();
}

class _PlacementCoordinatorRegistrationFormState
    extends State<PlacementCoordinatorRegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();

  DateTime? _dob;
  String? _department;
  String? _errorMessage;

  bool get _isFormValid {
    return FormValidators.validateFullName(_nameController.text) == null &&
        FormValidators.validateEmail(_emailController.text) == null &&
        FormValidators.validatePassword(_passwordController.text) == null &&
        FormValidators.validateConfirmPassword(
              _confirmPasswordController.text,
              _passwordController.text,
            ) ==
            null &&
        FormValidators.validateDateOfBirth(_dob) == null &&
        FormValidators.validateIndianPhoneDigits(_phoneController.text) ==
            null &&
        _department != null;
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false) || !_isFormValid) {
      return;
    }

    final request = RegistrationRequest(
      role: UserRole.placementCoordinator,
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      phoneNumber: FormValidators.formatIndianPhone(_phoneController.text),
      dateOfBirth: DateFormat('yyyy-MM-dd').format(_dob!),
      department: _department,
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
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = widget.authController.isSubmitting;
    final isAdminSession =
        widget.authController.currentUser?.role == UserRole.administrator &&
            widget.authController.isAuthenticated;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBanner(
            tone: isAdminSession ? BannerTone.info : BannerTone.warning,
            title: isAdminSession
                ? 'Administrator Provisioning'
                : 'Administrator Approval Required',
            message: isAdminSession
                ? 'Creating this Placement Coordinator account under your active Administrator session will approve it immediately.'
                : 'Placement Coordinator is a privileged role. Submitted registrations remain pending until approved by an authorized Administrator.',
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            StatusBanner(
              tone: BannerTone.error,
              title: 'Registration Error',
              message: _errorMessage!,
            ),
          ],
          const SizedBox(height: 18),
          AppTextField(
            key: const Key('placement_full_name_field'),
            label: 'Full Name',
            controller: _nameController,
            hintText: 'Enter full name',
            enabled: !isSubmitting,
            prefixIcon: const Icon(
              Icons.person_outline_rounded,
              color: AppColors.greyBlue,
              size: 20,
            ),
            validator: (val) => FormValidators.validateFullName(val),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          AppTextField(
            key: const Key('placement_email_field'),
            label: 'Email Address',
            controller: _emailController,
            hintText: 'placement@gmail.com',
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
          const SizedBox(height: 16),
          PasswordAndConfirmFields(
            passwordController: _passwordController,
            confirmPasswordController: _confirmPasswordController,
            enabled: !isSubmitting,
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 16),
          DatePickerField(
            label: 'Date of Birth',
            selectedDate: _dob,
            enabled: !isSubmitting,
            onDateSelected: (date) => setState(() => _dob = date),
          ),
          const SizedBox(height: 16),
          IndianPhoneField(
            controller: _phoneController,
            enabled: !isSubmitting,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          AppDropdownField<String>(
            key: const Key('placement_department_dropdown'),
            label: 'Department',
            value: _department,
            enabled: !isSubmitting,
            hintText: 'Select Department',
            prefixIcon: const Icon(
              Icons.apartment_rounded,
              color: AppColors.greyBlue,
              size: 20,
            ),
            items: AppConstants.departments
                .map((dept) => DropdownMenuItem(value: dept, child: Text(dept)))
                .toList(),
            validator: (val) => val == null ? 'Department is required.' : null,
            onChanged: (val) => setState(() => _department = val),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            key: const Key('placement_submit_button'),
            label: 'Create Account',
            isLoading: isSubmitting,
            onPressed: _isFormValid ? _submit : null,
          ),
        ],
      ),
    );
  }
}
