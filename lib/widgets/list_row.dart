// 내 기록, 내 수업, 요약 리포트에서 목록 한 줄을 그려요.
// 화면에서 왼쪽 표시, 제목, 오른쪽 내용과 누를 때 할 일을 넘겨줘요.

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// DESIGN.md 7.6의 왼쪽 표시, 가운데 글자, 오른쪽 내용이 있는 목록 줄이에요.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.badge,
    this.onTap,
    this.leadingColor = AppColors.blockStudent,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? badge;

  /// 누를 때 할 일을 받으면 줄 전체를 누를 수 있어요.
  final VoidCallback? onTap;

  /// 기본은 학생 색이고, 교수 리포트에서는 교수 색을 넘길 수 있어요.
  final Color leadingColor;

  @override
  Widget build(BuildContext context) {
    // DESIGN.md 7.6의 구분선은 가운데 제목이 시작하는 위치에 맞춰요.
    const textStart = AppLayout.screenPaddingX + AppSize.listLeading + AppSpacing.s16;
    final right = trailing;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppLayout.screenPaddingX,
            vertical: AppLayout.listRowPaddingY,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Row(
                children: [
                  Container(
                    width: AppSize.listLeading,
                    height: AppSize.listLeading,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: leadingColor,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    // 숫자가 커져도 40×40 칸 안에 맞춰요.
                    child: FittedBox(fit: BoxFit.scaleDown, child: leading),
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(child: _buildText()),
                  if (right != null) ...[
                    const SizedBox(width: AppSpacing.s8),
                    // 오른쪽 글자가 길어져도 가운데 제목이 쓸 공간을 남겨요.
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
                      child: right,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        const Divider(
          indent: textStart,
          height: AppSize.borderThin,
          thickness: AppSize.borderThin,
          color: AppColors.hairline,
        ),
      ],
    );

    return Material(
      color: AppColors.surface,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              highlightColor: AppColors.surfaceMuted,
              splashFactory: NoSplash.splashFactory,
              child: content,
            ),
    );
  }

  /// 제목과 보조 내용은 공간이 좁으면 다음 줄로 내려가요.
  Widget _buildText() {
    final detail = subtitle;
    final status = badge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.body1Strong.copyWith(color: AppColors.ink)),
        if (detail != null || status != null) ...[
          const SizedBox(height: AppSpacing.s4),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (detail != null)
                Text(
                  detail,
                  style: AppText.tabular(AppText.caption).copyWith(color: AppColors.inkSecondary),
                ),
              ?status,
            ],
          ),
        ],
      ],
    );
  }
}