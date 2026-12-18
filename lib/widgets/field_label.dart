import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Mandatory or optional field label with red `*` for required inputs.
class FieldLabel extends StatelessWidget {
  const FieldLabel({
    super.key,
    required this.label,
    this.isRequired = true,
  });

  final String label;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.darkNavyBlue,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
          children: [
            TextSpan(text: label),
            if (isRequired)
              const TextSpan(
                text: ' *',
                style: TextStyle(
                  color: AppColors.errorRed,
                  fontWeight: FontWeight.w700,
                ),
              )
            else
              const TextSpan(
                text: ' (Optional)',
                style: TextStyle(
                  color: AppColors.greyBlue,
                  fontWeight: FontWeight.w400,
                  fontSize: 12.5,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
