// 질문 게시판과 요약 리포트에 쓰는 공통 카드예요.
// 화면에서 카드 안에 들어갈 내용을 넘겨줘요.

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// DESIGN.md 7.9에 맞춰 기본 카드와 리포트 결론 카드를 그려요.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.child,
    this.highlighted = false,
  });

  /// 카드 안에 보여 줄 위젯이에요.
  final Widget child;

  /// 리포트의 맨 위 결론 카드에서만 true를 사용해요.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final background = highlighted ? AppColors.blockInk : AppColors.surface;
    final foreground = highlighted ? AppColors.onBlockInk : AppColors.ink;

    return Container(
      padding: const EdgeInsets.all(AppLayout.cardPadding),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: highlighted
            ? null
            : Border.all(color: AppColors.hairline, width: AppSize.borderThin),
      ),
      // 글자에 따로 색을 정하지 않으면 카드의 기본 글자색을 사용해요.
      child: DefaultTextStyle.merge(
        style: TextStyle(color: foreground),
        child: child,
      ),
    );
  }
}