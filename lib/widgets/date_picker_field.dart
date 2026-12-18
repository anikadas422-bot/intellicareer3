import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_colors.dart';
import '../core/validators/form_validators.dart';
import 'field_label.dart';

/// Reusable Date of Birth picker field with consistent validation messaging.
class DatePickerField extends StatelessWidget {
  const DatePickerField({
    super.key,
    required this.label,
    required this.selectedDate,
    required this.onDateSelected,
    this.enabled = true,
  });

  final String label;
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final bool enabled;

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final initial = selectedDate ?? DateTime(now.year - 20, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1950),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.brightCyanBlue,
                  onPrimary: AppColors.white,
                  surface: AppColors.white,
                  onSurface: AppColors.darkNavyBlue,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      onDateSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatted = selectedDate != null
        ? DateFormat('yyyy-MM-dd').format(selectedDate!)
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label: label, isRequired: true),
        FormField<DateTime>(
          initialValue: selectedDate,
          validator: (_) => FormValidators.validateDateOfBirth(selectedDate),
          builder: (fieldState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  key: const Key('dob_picker_field'),
                  onTap: enabled ? () => _pickDate(context) : null,
                  borderRadius: BorderRadius.circular(10),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      hintText: 'YYYY-MM-DD',
                      errorText: fieldState.errorText,
                      prefixIcon: const Icon(
                        Icons.calendar_today_outlined,
                        color: AppColors.greyBlue,
                        size: 19,
                      ),
                      suffixIcon: const Icon(
                        Icons.date_range_outlined,
                        color: AppColors.greyBlue,
                        size: 20,
                      ),
                    ),
                    child: Text(
                      formatted.isEmpty ? 'Select Date of Birth' : formatted,
                      style: TextStyle(
                        color: formatted.isEmpty
                            ? AppColors.greyBlue
                            : AppColors.darkNavyBlue,
                        fontSize: 14.5,
                        fontWeight: formatted.isEmpty
                            ? FontWeight.w400
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
