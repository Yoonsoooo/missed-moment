// 목록이나 카드를 불러오는 동안 회색 자리 표시를 그려요.
// 언제부터 보여 줄지는 이 위젯을 쓰는 화면이 정해요.

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// DESIGN.md 7.12의 스켈레톤 모양이에요.
enum AppSkeletonShape { listRow, card }

/// 선택한 모양의 자리 표시를 지정한 개수만큼 그려요.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({
    super.key,
    required this.shape,
    this.count = _defaultCount,
  }) : assert(count >= 0);

  final AppSkeletonShape shape;

  /// 표시할 목록 줄이나 카드의 개수예요.
  final int count;

  static const int _defaultCount = 3;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return const SizedBox.shrink();

    // 화면 읽기 기능은 회색 상자 대신 '불러오는 중'이라는 안내를 읽어요.
    return Semantics(
      label: '불러오는 중',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < count; index++)
            switch (shape) {
              AppSkeletonShape.listRow => _listRow(),
              AppSkeletonShape.card => _card(),
            },
        ],
      ),
    );
  }

  Widget _listRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.screenPaddingX,
        vertical: AppLayout.listRowPaddingY,
      ),
      child: Row(
        children: [
          _bar(AppSize.listLeading, height: AppSize.listLeading),
          const SizedBox(width: AppSpacing.s16),
          // Expanded는 좁은 화면에서도 남은 너비 안에 글자 자리를 놓아요.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bar(AppSpacing.s48 * 2),
                const SizedBox(height: AppSpacing.s8),
                _bar(AppSpacing.s48),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.screenPaddingX,
        0,
        AppLayout.screenPaddingX,
        AppSpacing.s12,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppLayout.cardPadding),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.hairline, width: AppSize.borderThin),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _bar(double.infinity),
            const SizedBox(height: AppSpacing.s8),
            _bar(AppSpacing.s48 * 3),
            const SizedBox(height: AppSpacing.s16),
            _bar(AppSpacing.s48),
          ],
        ),
      ),
    );
  }

  /// 실제 내용이 들어올 자리를 회색 칸으로 그려요.
  Widget _bar(double width, {double height = AppSpacing.s12}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    );
  }
}