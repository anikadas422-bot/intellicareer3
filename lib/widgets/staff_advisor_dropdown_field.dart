import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import 'field_label.dart';
import 'status_banner.dart';

/// Shared dynamic dropdown fetching approved Staff Advisors from Cloud Firestore.
class StaffAdvisorDropdownField extends StatelessWidget {
  const StaffAdvisorDropdownField({
    super.key,
    required this.advisors,
    required this.selectedUid,
    required this.isLoading,
    required this.loadError,
    required this.enabled,
    required this.onChanged,
    required this.onRefresh,
    this.dropdownKey,
  });

  final List<StaffAdvisorOption> advisors;
  final String? selectedUid;
  final bool isLoading;
  final String? loadError;
  final bool enabled;
  final ValueChanged<String?> onChanged;
  final VoidCallback onRefresh;
  final Key? dropdownKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const FieldLabel(
              label: 'Assigned Staff Advisor',
              isRequired: true,
            ),
            TextButton.icon(
              key: const Key('refresh_staff_advisors_button'),
              onPressed: isLoading || !enabled ? null : onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Refresh'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        if (isLoading)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.offWhite,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderNeutral),
            ),
            child: const Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text(
                  'Loading approved Staff Advisors...',
                  style: TextStyle(color: AppColors.greyBlue, fontSize: 13.5),
                ),
              ],
            ),
          )
        else if (loadError != null)
          StatusBanner(
            tone: BannerTone.error,
            message: loadError!,
          )
        else if (advisors.isEmpty)
          const StatusBanner(
            key: Key('no_staff_advisors_banner'),
            tone: BannerTone.warning,
            title: 'No Approved Staff Advisors Available',
            message:
                'An approved Staff Advisor must exist in Cloud Firestore before registration can be submitted. Please wait until a Placement Coordinator approves a Staff Advisor.',
          )
        else
          DropdownButtonFormField<String>(
            key: dropdownKey,
            initialValue: selectedUid,
            isExpanded: true,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.greyBlue,
            ),
            dropdownColor: AppColors.white,
            decoration: const InputDecoration(
              hintText: 'Select an approved Staff Advisor',
              prefixIcon: Icon(
                Icons.supervisor_account_outlined,
                color: AppColors.greyBlue,
                size: 20,
              ),
            ),
            items: advisors
                .map(
                  (advisor) => DropdownMenuItem<String>(
                    value: advisor.uid,
                    child: Text(
                      advisor.displayLabel,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            validator: (val) => val == null || val.isEmpty
                ? 'Assigned Staff Advisor is required.'
                : null,
            onChanged: enabled ? onChanged : null,
          ),
      ],
    );
  }
}
