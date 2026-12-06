// '보내는 중', '익명', '급증'처럼 상태를 짧게 표시하는 공통 배지예요.
// 목록이나 리포트에서 이름표처럼 사용해요.

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// DESIGN.md 7.7에 정해진 옅은 배경 두 가지를 골라요.
enum AppBadgeVariant { neutral, spike }

/// 글자를 담는 작은 상태 배지예요.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.variant = AppBadgeVariant.neutral,
  });

  final String label;
  final AppBadgeVariant variant;

  @override
  Widget build(BuildContext context) {
    final isSpike = variant == AppBadgeVariant.spike;
    final background = isSpike ? AppColors.blockStudent : AppColors.surfaceMuted;
    final foreground = isSpike ? AppColors.primaryText : AppColors.inkSecondary;

    return Container(
      // DESIGN.md 7.7: 기본 높이는 24예요. 큰 글씨에서는 더 커질 수 있어요.
      constraints: const BoxConstraints(minHeight: AppSize.badgeHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Align(
        // 글자 너비에 맞춰 배지가 가로로 필요한 만큼만 차지해요.
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppText.caption.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}