// ─────────────────────────────────────────────────────────────
// temp_widgets.dart — TEMP(은재 위젯) 모음 (담당: 최윤수, 임시 파일)
//
// 은재 담당 공통 위젯(DESIGN 7장)이 아직 없어서, 윤수 화면(S6·S7)이 같이 쓰는 임시 위젯을 한곳에 모았다
// (DECISIONS W1, 2026-12-06). 은재가 lib/widgets에 만들면 화면에서 바꿔 끼우고 **이 파일은 통째로 지운다**.
//   - ListRowTemp     → 은재 `ListRow`(7.6)
//   - BadgeTemp       → 은재 `Badge`(7.7)
//   - CardTemp        → 은재 `InfoCard`(7.9)
//   - EmptyStateTemp  → 은재 빈 상태(7.12)
//   - SkeletonTemp    → 은재 스켈레톤(7.12)
// (하단 탭 바 `ClassTabBar` 임시 위젯은 in_class_screen.dart 안에 있다.)
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// 목록 한 줄(DESIGN 7.6). 왼쪽 40×40 · 가운데 body1-strong + caption · 오른쪽. 위아래 16, 좌우 24.
/// 구분선은 가운데 글자 시작점부터(들여쓴 1px), 누르면 배경이 surface-muted.
/// [onTap]이 null이면 누를 수 없는 줄(S9 리포트 목록). [leadingColor]는 화면 모드 블록 색에 맞춘다.
class ListRowTemp extends StatelessWidget {
  const ListRowTemp({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
    this.badges = const [],
    this.leadingColor = AppColors.blockStudent,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;
  /// 보조 글자 옆 배지들(S6 ‘보내는 중’, S4 ‘학생’·‘진행 중’).
  final List<String> badges;
  final Color leadingColor;

  @override
  Widget build(BuildContext context) {
    const textStart = AppLayout.screenPaddingX + AppSize.listLeading + AppSpacing.s16;
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        highlightColor: onTap == null ? Colors.transparent : AppColors.surfaceMuted,
        splashColor: Colors.transparent,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.screenPaddingX,
                vertical: AppLayout.listRowPaddingY,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSize.listLeading,
                    height: AppSize.listLeading,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: leadingColor,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: leading,
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: AppText.body1Strong.copyWith(color: AppColors.ink)),
                        const SizedBox(height: AppSpacing.s4),
                        Wrap(
                          spacing: AppSpacing.s8,
                          runSpacing: AppSpacing.s4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(subtitle, style: AppText.tabular(AppText.caption).copyWith(color: AppColors.inkSecondary)),
                            for (final b in badges) BadgeTemp(label: b),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  trailing,
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(left: textStart),
              child: Divider(height: AppSize.borderThin, thickness: AppSize.borderThin, color: AppColors.hairline),
            ),
          ],
        ),
      ),
    );
  }
}

/// 배지 small weak(DESIGN 7.7) — 높이 24, 좌우 8, 모서리 8, caption 600. 누를 수 없음.
/// 상태 표시라 회색(surface-muted + ink-secondary).
class BadgeTemp extends StatelessWidget {
  const BadgeTemp({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.badgeHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.sm)),
      // widthFactor·heightFactor 1: 글자 크기만큼만 차지하고(줄 너비로 늘어나지 않음) 높이 24 안에서 가운데.
      child: Align(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(label, style: AppText.caption.copyWith(color: AppColors.inkSecondary, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

/// 카드(DESIGN 7.9) — 흰 바탕, 1px 선, 모서리 20, 안쪽 20, 그림자 없음.
class CardTemp extends StatelessWidget {
  const CardTemp({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppLayout.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.hairline, width: AppSize.borderThin),
      ),
      child: child,
    );
  }
}

/// 빈 상태(DESIGN 7.12) — block-neutral 원 120 + 아이콘 + title3 + body2.
class EmptyStateTemp extends StatelessWidget {
  const EmptyStateTemp({super.key, required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.screenPaddingX, vertical: AppLayout.sectionGap),
      child: Column(
        children: [
          Container(
            width: AppSize.emptyStateCircle,
            height: AppSize.emptyStateCircle,
            decoration: const BoxDecoration(color: AppColors.blockNeutral, shape: BoxShape.circle),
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

/// 스켈레톤 모양(DESIGN 7.12): 목록 줄(S6.loading) 또는 카드(S7.loading).
enum SkeletonShape { listRow, card }

/// 스켈레톤(DESIGN 7.12) — 실제 레이아웃과 같은 모양의 surface-muted 상자 [count]개(기본 3개).
class SkeletonTemp extends StatelessWidget {
  const SkeletonTemp({super.key, required this.shape, this.count = _defaultCount});
  final SkeletonShape shape;

  /// 스켈레톤 줄(카드) 수. S9는 결론 카드 1장 + 목록 줄 3개처럼 섞어 쓴다.
  final int count;

  static const int _defaultCount = 3;

  static Widget _bar(double width, [double height = AppSpacing.s12]) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.sm)),
      );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '불러오는 중',
      child: Column(
        children: [
          for (var i = 0; i < count; i++)
            switch (shape) {
              SkeletonShape.listRow => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppLayout.screenPaddingX,
                    vertical: AppLayout.listRowPaddingY,
                  ),
                  child: Row(
                    children: [
                      _bar(AppSize.listLeading, AppSize.listLeading),
                      const SizedBox(width: AppSpacing.s16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _bar(AppSpacing.s48 * 2),
                          const SizedBox(height: AppSpacing.s8),
                          _bar(AppSpacing.s48),
                        ],
                      ),
                    ],
                  ),
                ),
              SkeletonShape.card => Padding(
                  padding: const EdgeInsets.fromLTRB(AppLayout.screenPaddingX, 0, AppLayout.screenPaddingX, AppSpacing.s12),
                  child: CardTemp(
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
                ),
            },
        ],
      ),
    );
  }
}
