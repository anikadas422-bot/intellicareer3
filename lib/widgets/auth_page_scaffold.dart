import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'intellicareer_logo.dart';

/// Responsive Light-Blue page shell centering a clean white technology card.
class AuthPageScaffold extends StatelessWidget {
  const AuthPageScaffold({
    super.key,
    required this.child,
    this.maxWidth = 520,
    this.showBrandHeader = true,
    this.brandVariant = BrandingVariant.full,
    this.brandSubtitle,
    this.logoHeight,
    this.topActions,
  });

  final Widget child;
  final double maxWidth;
  final bool showBrandHeader;
  final BrandingVariant brandVariant;
  final String? brandSubtitle;
  final double? logoHeight;
  final List<Widget>? topActions;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 600;
    final horizontalPadding = isMobile ? 16.0 : 28.0;
    final verticalPadding = isMobile ? 18.0 : 24.0;
    final headerGap = isMobile ? 16.0 : 22.0;

    return Scaffold(
      backgroundColor: AppColors.lightBlue,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: verticalPadding,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (topActions != null && topActions!.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: topActions!,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (showBrandHeader) ...[
                    IntelliCareerLogo(
                      variant: brandVariant,
                      subtitle: brandSubtitle,
                      logoHeight: logoHeight,
                    ),
                    SizedBox(height: headerGap),
                  ],
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: screenWidth < 500 ? 20 : 30,
                      vertical: screenWidth < 500 ? 22 : 28,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.softBlue, width: 1),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1420375D),
                          blurRadius: 24,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: child,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
