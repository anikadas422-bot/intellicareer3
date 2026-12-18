import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'field_label.dart';

/// Reusable labeled dropdown field with consistent Blue & White styling.
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
    this.hintText,
    this.isRequired = true,
    this.validator,
    this.prefixIcon,
    this.enabled = true,
  });

  final String label;
  final List<DropdownMenuItem<T>> items;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String? hintText;
  final bool isRequired;
  final String? Function(T?)? validator;
  final Widget? prefixIcon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label: label, isRequired: isRequired),
        DropdownButtonFormField<T>(
          initialValue: value,
          items: items,
          onChanged: enabled ? onChanged : null,
          validator: validator,
          isExpanded: true,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.greyBlue,
          ),
          dropdownColor: AppColors.white,
          style: const TextStyle(
            color: AppColors.darkNavyBlue,
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hintText ?? 'Select $label',
            prefixIcon: prefixIcon,
          ),
        ),
      ],
    );
  }
}
