import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../core/validators/form_validators.dart';
import 'field_label.dart';

/// Fixed +91 country code phone field accepting strictly 10 numeric digits.
class IndianPhoneField extends StatelessWidget {
  const IndianPhoneField({
    super.key,
    required this.controller,
    this.onChanged,
    this.enabled = true,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel(label: 'Phone Number', isRequired: true),
        TextFormField(
          key: const Key('indian_phone_field'),
          controller: controller,
          enabled: enabled,
          keyboardType: TextInputType.number,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          validator: FormValidators.validateIndianPhoneDigits,
          onChanged: onChanged,
          style: const TextStyle(
            color: AppColors.darkNavyBlue,
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.4,
          ),
          decoration: InputDecoration(
            hintText: '9876543210',
            counterText: '',
            prefixIcon: Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: const BoxDecoration(
                border: Border(
                  right: BorderSide(color: AppColors.borderNeutral, width: 1.2),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AppConstants.phoneCountryCode,
                    style: TextStyle(
                      color: AppColors.darkNavyBlue,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                ],
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 56,
              minHeight: 48,
            ),
          ),
        ),
      ],
    );
  }
}
