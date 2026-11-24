// ─────────────────────────────────────────────────────────────
// top_header.dart — 화면 머리(Top) (담당: 이은재)
//
// 화면 맨 위의 “작은 라벨 · 큰 제목 · 설명” 묶음이에요(DESIGN.md 7.5, TDS Top 구조 참고).
// 모드 화면에서는 색 블록(학생=살구, 교수=하늘) 위에 놓이고, 블록은 아래 모서리만 둥글어요.
// 쓰는 곳: S1·S2·S3·S5·S8.
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// 화면 머리.
///
/// ```
/// [eyebrow]  학생 모드                 ← 진한 주황 작은 글자
/// [title]    수업 참여                 ← 큰 제목
/// [subtitle] 교수님이 알려준 코드를 입력하세요  ← 회색 설명
/// ```
class TopHeader extends StatelessWidget {
  const TopHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.blockColor,
    this.trailing,
    this.compact = false,
  });

  final String title;

  /// 모드 라벨. 색만으로 모드를 구분하지 않으려고 글자로도 적어요(DESIGN 10장).
  final String? eyebrow;
  final String? subtitle;

  /// 모드 색 블록. null이면 블록 없이 화면 바탕 위에 그려요.
  /// 예: AppColors.blockStudent(학생), AppColors.blockProfessor(교수).
  final Color? blockColor;

  /// 오른쪽 위에 둘 것. 예: 대시보드의 수업 코드(DESIGN 7.15).
  final Widget? trailing;

  /// true면 얇은 머리(S5 수업 중 — 수업명과 슬라이드만, DESIGN 8장). 제목이 작아져요.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final titleStyle = (compact ? AppText.body1Strong : AppText.title1).copyWith(color: AppColors.ink);
    final vertical = compact ? AppSpacing.s16 : AppLayout.topPaddingY;

    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Expanded: 남는 가로 공간을 이 자식이 다 차지하게 해요(오른쪽 trailing을 밀어내지 않게).
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Text(eyebrow!, style: AppText.eyebrow.copyWith(color: AppColors.primaryText)),
                const SizedBox(height: AppSpacing.s4),
              ],
              Text(title, style: titleStyle),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.s8),
                Text(subtitle!, style: AppText.body2.copyWith(color: AppColors.inkSecondary)),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: AppSpacing.s16), trailing!],
      ],
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: blockColor,
        // 블록은 아래쪽 모서리만 20으로 둥글게(DESIGN 7.5).
        borderRadius: blockColor == null
            ? null
            : const BorderRadius.vertical(bottom: Radius.circular(AppRadius.lg)),
      ),
      // SafeArea: 휴대폰 위쪽 상태 표시줄(시계·배터리)에 글자가 가리지 않게 여백을 줘요.
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppLayout.screenPaddingX, vertical: vertical),
          child: content,
        ),
      ),
    );
  }
}
