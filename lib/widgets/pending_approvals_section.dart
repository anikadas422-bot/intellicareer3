import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';
import '../services/auth_controller.dart';
import 'status_banner.dart';

/// Shared approval review panel for Staff Advisors (Students & Student Coordinators)
/// and Placement Coordinators (Staff Advisors).
class PendingApprovalsSection extends StatefulWidget {
  const PendingApprovalsSection({
    super.key,
    required this.authController,
    required this.approverRole,
  });

  final AuthController authController;
  final UserRole approverRole;

  @override
  State<PendingApprovalsSection> createState() =>
      _PendingApprovalsSectionState();
}

class _PendingApprovalsSectionState extends State<PendingApprovalsSection> {
  bool _isLoading = true;
  bool _isProcessing = false;
  List<UserProfile> _pendingUsers = const [];
  String? _feedbackMessage;
  bool _feedbackSuccess = true;

  @override
  void initState() {
    super.initState();
    _loadPending();
  }

  Future<void> _loadPending() async {
    setState(() => _isLoading = true);
    try {
      final items = await widget.authController.fetchPendingApprovals();
      if (!mounted) return;
      setState(() {
        _pendingUsers = items;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _pendingUsers = const [];
        _isLoading = false;
        _feedbackSuccess = false;
        _feedbackMessage = 'Unable to load pending registration requests.';
      });
    }
  }

  Future<void> _handleDecision(UserProfile target, bool approve) async {
    String? rejectionReason;
    if (!approve) {
      rejectionReason = await _promptRejectionReason(target);
      if (rejectionReason == null) {
        return; // Dialog cancelled
      }
    }

    setState(() {
      _isProcessing = true;
      _feedbackMessage = null;
    });

    final result = await widget.authController.reviewPendingRegistration(
      targetUser: target,
      approve: approve,
      rejectionReason: rejectionReason,
    );

    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _feedbackSuccess = result.success;
      _feedbackMessage = result.message;
      if (result.success) {
        _pendingUsers =
            _pendingUsers.where((item) => item.uid != target.uid).toList();
      }
    });
  }

  Future<String?> _promptRejectionReason(UserProfile target) async {
    return showDialog<String>(
      context: context,
      builder: (_) => _RejectReasonDialog(target: target),
    );
  }

  @override
  Widget build(BuildContext context) {
    final heading = widget.approverRole == UserRole.staffAdvisor
        ? 'Pending Student & Student Coordinator Approvals'
        : 'Pending Staff Advisor Approvals';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                heading,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.darkNavyBlue,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            TextButton.icon(
              key: const Key('refresh_pending_approvals_button'),
              onPressed: _isLoading || _isProcessing ? null : _loadPending,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Refresh'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_feedbackMessage != null) ...[
          StatusBanner(
            key: const Key('approval_action_feedback'),
            tone: _feedbackSuccess ? BannerTone.success : BannerTone.error,
            message: _feedbackMessage!,
          ),
          const SizedBox(height: 12),
        ],
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_pendingUsers.isEmpty)
          const StatusBanner(
            key: Key('no_pending_approvals_banner'),
            tone: BannerTone.info,
            message: 'No pending registration requests require your review.',
          )
        else
          Column(
            children: _pendingUsers.map((candidate) {
              return Container(
                key: Key('pending_request_card_${candidate.uid}'),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.softBlue),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                candidate.name,
                                style: const TextStyle(
                                  color: AppColors.darkNavyBlue,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                candidate.email,
                                style: const TextStyle(
                                  color: AppColors.greyBlue,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warningAmber.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Pending • ${candidate.role.displayName}',
                            style: const TextStyle(
                              color: AppColors.warningAmber,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        if (candidate.department != null)
                          _MetaChip('Department: ${candidate.department}'),
                        if (candidate.batch != null)
                          _MetaChip('Batch: ${candidate.batch}'),
                        if (candidate.currentSemester != null)
                          _MetaChip('Semester: ${candidate.currentSemester}'),
                        if (candidate.cgpa != null)
                          _MetaChip('CGPA: ${candidate.cgpa}'),
                        if (candidate.assignedClass != null)
                          _MetaChip('Class: ${candidate.assignedClass}'),
                        if (candidate.phoneNumber != null)
                          _MetaChip('Phone: ${candidate.phoneNumber}'),
                        if (candidate.dateOfBirth != null)
                          _MetaChip('DOB: ${candidate.dateOfBirth}'),
                      ],
                    ),
                    if (candidate.skills.isNotEmpty ||
                        candidate.interests.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      if (candidate.skills.isNotEmpty)
                        Text(
                          'Skills: ${candidate.skills.join(', ')}',
                          style: const TextStyle(
                            color: AppColors.greyBlue,
                            fontSize: 12.5,
                          ),
                        ),
                      if (candidate.interests.isNotEmpty)
                        Text(
                          'Interests: ${candidate.interests.join(', ')}',
                          style: const TextStyle(
                            color: AppColors.greyBlue,
                            fontSize: 12.5,
                          ),
                        ),
                    ],
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            key: Key('reject_request_${candidate.uid}'),
                            onPressed: _isProcessing
                                ? null
                                : () => _handleDecision(candidate, false),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.errorRed,
                              side: const BorderSide(color: AppColors.errorRed),
                            ),
                            icon: const Icon(Icons.close_rounded, size: 17),
                            label: const Text('Reject'),
                          ),
                          ElevatedButton.icon(
                            key: Key('approve_request_${candidate.uid}'),
                            onPressed: _isProcessing
                                ? null
                                : () => _handleDecision(candidate, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.successGreen,
                              foregroundColor: AppColors.white,
                              minimumSize: const Size(120, 44),
                            ),
                            icon: const Icon(Icons.check_rounded, size: 17),
                            label: const Text('Approve'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.darkNavyBlue,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog({required this.target});

  final UserProfile target;

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      title: Text(
        'Reject ${widget.target.role.displayName} Registration',
        style: const TextStyle(
          color: AppColors.darkNavyBlue,
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Provide an optional reason for rejecting ${widget.target.name}\'s registration:',
            style: const TextStyle(color: AppColors.greyBlue, fontSize: 13.5),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('rejection_reason_input'),
            controller: _controller,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'e.g., Incorrect academic details or unverified class',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('confirm_reject_button'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.errorRed,
            minimumSize: const Size(110, 42),
          ),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Confirm Reject'),
        ),
      ],
    );
  }
}
