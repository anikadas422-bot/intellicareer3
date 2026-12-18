import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';

/// Display mode for the centralized IntelliCareer branding component.
enum BrandingVariant {
  /// Full Login-page branding: original logo + IntelliCareer name + official tagline.
  full,

  /// Registration-page header: original logo + IntelliCareer name + small role-specific subtitle.
  roleHeader,

  /// Compact dashboard navigation header: original logo + IntelliCareer name only.
  compact,
}

/// Centralized reusable branding widget displaying the official trimmed IntelliCareer logo mark.
///
/// Replace `assets/branding/intellicareer_logo_mark.png` (or update `AppConstants.logoAssetPath`)
/// to swap the logo globally across every screen without editing individual pages.
class IntelliCareerLogo extends StatelessWidget {
  const IntelliCareerLogo({
    super.key,
    this.variant,
    this.compact = false,
    this.subtitle,
    this.logoHeight,
  });

  final BrandingVariant? variant;
  final bool compact;
  final String? subtitle;
  final double? logoHeight;

  BrandingVariant get _resolvedVariant {
    if (variant != null) return variant!;
    return compact ? BrandingVariant.compact : BrandingVariant.full;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 600;
    final mode = _resolvedVariant;

    switch (mode) {
      case BrandingVariant.compact:
        final iconHeight = logoHeight ?? 30.0;
        return Semantics(
          label: AppConstants.appName,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: _LogoMarkAndWordmark(
              iconHeight: iconHeight,
              fontSize: 19,
              gap: 9,
            ),
          ),
        );

      case BrandingVariant.roleHeader:
        final iconHeight = logoHeight ?? (isMobile ? 36.0 : 42.0);
        final wordmarkSize = isMobile ? 23.0 : 26.0;
        final subtitleText = subtitle?.trim();

        return Semantics(
          label: subtitleText != null && subtitleText.isNotEmpty
              ? '${AppConstants.appName} — $subtitleText'
              : AppConstants.appName,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: _LogoMarkAndWordmark(
                  iconHeight: iconHeight,
                  fontSize: wordmarkSize,
                  gap: 10,
                ),
              ),
              if (subtitleText != null && subtitleText.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  subtitleText,
                  key: const Key('role_branding_subtitle'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.greyBlue,
                        fontSize: isMobile ? 12.5 : 13.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                ),
              ],
            ],
          ),
        );

      case BrandingVariant.full:
        final iconHeight = logoHeight ?? (isMobile ? 46.0 : 54.0);
        final wordmarkSize = isMobile ? 28.0 : 34.0;
        final taglineText = subtitle ?? AppConstants.projectSubtitle;

        return Semantics(
          label: '${AppConstants.appName} — $taglineText',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: _LogoMarkAndWordmark(
                  iconHeight: iconHeight,
                  fontSize: wordmarkSize,
                  gap: isMobile ? 10 : 12,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  taglineText,
                  key: const Key('official_project_subtitle'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.darkNavyBlue,
                        fontSize: isMobile ? 13 : 14.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                        height: 1.35,
                      ),
                ),
              ),
            ],
          ),
        );
    }
  }
}

class _LogoMarkAndWordmark extends StatelessWidget {
  const _LogoMarkAndWordmark({
    required this.iconHeight,
    required this.fontSize,
    required this.gap,
  });

  final double iconHeight;
  final double fontSize;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          AppConstants.logoAssetPath,
          height: iconHeight,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, _, _) => Icon(
            Icons.hub_outlined,
            color: AppColors.brightCyanBlue,
            size: iconHeight * 0.8,
          ),
        ),
        SizedBox(width: gap),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              height: 1.1,
            ),
            children: const [
              TextSpan(
                text: 'Intelli',
                style: TextStyle(color: AppColors.darkNavyBlue),
              ),
              TextSpan(
                text: 'Career',
                style: TextStyle(color: AppColors.brightCyanBlue),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
