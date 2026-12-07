// 기록이나 질문이 하나도 없을 때 보여 주는 공통 안내예요.
// 화면에서 아이콘과 안내 문구를 넘겨줘요.

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// DESIGN.md 7.12 규격대로 원, 아이콘, 제목, 설명을 그려요.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.screenPaddingX,
        vertical: AppLayout.sectionGap,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSize.emptyStateCircle,
            height: AppSize.emptyStateCircle,
            decoration: const BoxDecoration(
              color: AppColors.blockNeutral,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: AppSpacing.s48, color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpacing.s20),
          Text(title, style: AppText.title3.copyWith(color: AppColors.ink), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.s8),
          Text(message, style: AppText.body2.copyWith(color: AppColors.inkSecondary), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}