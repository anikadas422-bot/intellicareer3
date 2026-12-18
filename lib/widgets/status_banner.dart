import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

enum BannerTone { info, success, error, warning }

/// Reusable status banner for validation errors, success confirmations, and security notices.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.message,
    required this.tone,
    this.title,
  });

  final String message;
  final BannerTone tone;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final Color accent;
    final Color background;
    final IconData icon;

    switch (tone) {
      case BannerTone.success:
        accent = AppColors.successGreen;
        background = AppColors.successGreen.withValues(alpha: 0.08);
        icon = Icons.check_circle_outline_rounded;
      case BannerTone.error:
        accent = AppColors.errorRed;
        background = AppColors.errorRed.withValues(alpha: 0.08);
        icon = Icons.error_outline_rounded;
      case BannerTone.warning:
        accent = AppColors.warningAmber;
        background = AppColors.warningAmber.withValues(alpha: 0.08);
        icon = Icons.shield_outlined;
      case BannerTone.info:
        accent = AppColors.brightCyanBlue;
        background = AppColors.softBlue.withValues(alpha: 0.45);
        icon = Icons.info_outline_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      color: accent == AppColors.brightCyanBlue
                          ? AppColors.darkNavyBlue
                          : accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                ],
                Text(
                  message,
                  style: TextStyle(
                    color: tone == BannerTone.info
                        ? AppColors.darkNavyBlue
                        : accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
