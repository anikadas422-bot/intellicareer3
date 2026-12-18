import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/validators/form_validators.dart';
import '../../../models/user_profile.dart';
import '../../../models/user_role.dart';
import '../../../services/auth_controller.dart';
import '../../../services/auth_service.dart';
import '../../../widgets/app_dropdown_field.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/date_picker_field.dart';
import '../../../widgets/password_field_with_rules.dart';
import '../../../widgets/phone_number_field.dart';
import '../../../widgets/primary_button.dart';
import '../../../widgets/staff_advisor_dropdown_field.dart';
import '../../../widgets/status_banner.dart';

/// Student registration form requiring dynamic Staff Advisor assignment and approval.
class StudentRegistrationForm extends StatefulWidget {
  const StudentRegistrationForm({
    super.key,
    required this.authController,
    required this.onSuccess,
  });

  final AuthController authController;
  final ValueChanged<AuthActionResult> onSuccess;

  @override
  State<StudentRegistrationForm> createState() =>
      _StudentRegistrationFormState();
}

class _StudentRegistrationFormState extends State<StudentRegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cgpaController = TextEditingController();
  final _skillsController = TextEditingController();
  final _interestsController = TextEditingController();

  DateTime? _dob;
  String? _department;
  String? _batch;
  int? _semester;
  String? _selectedStaffAdvisorUid;

  bool _loadingAdvisors = true;
  String? _advisorLoadError;
  List<StaffAdvisorOption> _advisors = const [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadApprovedStaffAdvisors();
  }

  Future<void> _loadApprovedStaffAdvisors() async {
    setState(() {
      _loadingAdvisors = true;
      _advisorLoadError = null;
    });
    try {
      final fetched = await widget.authController.fetchApprovedStaffAdvisors();
      if (!mounted) return;
      setState(() {
        _advisors = fetched;
        if (_selectedStaffAdvisorUid != null &&
            !_advisors.any((a) => a.uid == _selectedStaffAdvisorUid)) {
          _selectedStaffAdvisorUid = null;
        }
        _loadingAdvisors = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _advisors = const [];
        _selectedStaffAdvisorUid = null;
        _advisorLoadError =
            'Unable to fetch approved Staff Advisors from Firestore.';
        _loadingAdvisors = false;
      });
    }
  }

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
        _department != null &&
        _batch != null &&
        _semester != null &&
        FormValidators.validateCgpa(_cgpaController.text) == null &&
        _selectedStaffAdvisorUid != null &&
        _advisors.any((a) => a.uid == _selectedStaffAdvisorUid);
  }

  List<String> _parseCommaList(String raw) {
    return raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);
    if (!(_formKey.currentState?.validate() ?? false) || !_isFormValid) {
      return;
    }

    final request = RegistrationRequest(
      role: UserRole.student,
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      phoneNumber: FormValidators.formatIndianPhone(_phoneController.text),
      dateOfBirth: DateFormat('yyyy-MM-dd').format(_dob!),
      department: _department,
      batch: _batch,
      currentSemester: _semester,
      cgpa: double.parse(_cgpaController.text.trim()),
      assignedStaffAdvisorUid: _selectedStaffAdvisorUid,
      skills: _parseCommaList(_skillsController.text),
      interests: _parseCommaList(_interestsController.text),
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
    _cgpaController.dispose();
    _skillsController.dispose();
    _interestsController.dispose();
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
          const StatusBanner(
            tone: BannerTone.warning,
            title: 'Staff Advisor Approval Required',
            message:
                'After registration, your student profile will remain pending until approved by your selected Staff Advisor.',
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
            key: const Key('student_full_name_field'),
            label: 'Full Name',
            controller: _nameController,
            hintText: 'Enter your full name',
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
            key: const Key('student_email_field'),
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
            key: const Key('student_department_dropdown'),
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
          const SizedBox(height: 16),
          AppDropdownField<String>(
            key: const Key('student_batch_dropdown'),
            label: 'Batch / Year Range',
            value: _batch,
            enabled: !isSubmitting,
            hintText: 'Select Batch / Year Range',
            prefixIcon: const Icon(
              Icons.date_range_outlined,
              color: AppColors.greyBlue,
              size: 20,
            ),
            items: AppConstants.defaultBatchYearRanges
                .map(
                  (batch) => DropdownMenuItem(value: batch, child: Text(batch)),
                )
                .toList(),
            validator: (val) =>
                val == null ? 'Batch / Year Range is required.' : null,
            onChanged: (val) => setState(() => _batch = val),
          ),
          const SizedBox(height: 16),
          AppDropdownField<int>(
            key: const Key('student_semester_dropdown'),
            label: 'Current Semester',
            value: _semester,
            enabled: !isSubmitting,
            hintText: 'Select Current Semester',
            prefixIcon: const Icon(
              Icons.layers_outlined,
              color: AppColors.greyBlue,
              size: 20,
            ),
            items: AppConstants.semesters
                .map(
                  (sem) => DropdownMenuItem(
                    value: sem,
                    child: Text('Semester $sem'),
                  ),
                )
                .toList(),
            validator: (val) =>
                val == null ? 'Current Semester is required.' : null,
            onChanged: (val) => setState(() => _semester = val),
          ),
          const SizedBox(height: 16),
          AppTextField(
            key: const Key('student_cgpa_field'),
            label: 'Current CGPA',
            controller: _cgpaController,
            hintText: '0.00 to 10.00',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            enabled: !isSubmitting,
            prefixIcon: const Icon(
              Icons.grade_outlined,
              color: AppColors.greyBlue,
              size: 20,
            ),
            validator: FormValidators.validateCgpa,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          StaffAdvisorDropdownField(
            dropdownKey: const Key('student_staff_advisor_dropdown'),
            advisors: _advisors,
            selectedUid: _selectedStaffAdvisorUid,
            isLoading: _loadingAdvisors,
            loadError: _advisorLoadError,
            enabled: !isSubmitting,
            onRefresh: _loadApprovedStaffAdvisors,
            onChanged: (val) => setState(() => _selectedStaffAdvisorUid = val),
          ),
          const SizedBox(height: 16),
          AppTextField(
            key: const Key('student_skills_field'),
            label: 'Skills',
            isRequired: false,
            controller: _skillsController,
            hintText: 'e.g. Flutter, Python, SQL',
            enabled: !isSubmitting,
            prefixIcon: const Icon(
              Icons.code_rounded,
              color: AppColors.greyBlue,
              size: 20,
            ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            key: const Key('student_interests_field'),
            label: 'Areas of Interest',
            isRequired: false,
            controller: _interestsController,
            hintText: 'e.g. AI, Cloud Computing, Mobile Dev',
            enabled: !isSubmitting,
            prefixIcon: const Icon(
              Icons.interests_outlined,
              color: AppColors.greyBlue,
              size: 20,
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            key: const Key('student_submit_button'),
            label: 'Create Account',
            isLoading: isSubmitting,
            onPressed: _isFormValid ? _submit : null,
          ),
        ],
      ),
    );
  }
}
