// ─────────────────────────────────────────────────────────────
// app_button.dart — 앱의 기본 버튼 (담당: 이은재)
//
// TDS 버튼 규격(DESIGN.md 7.1)을 따르는 버튼 하나로 앱 전체 버튼을 그려요.
//   크기 4단계: small 32 · medium 38 · large 48 · xlarge 56(화면 하단 CTA)
//   색 3가지: fill(주황) · weak(옅은 주황) · danger(빨강, “수업 삭제”에만)
// 쓰는 곳: S2 [입장하기], S3 [수업방 만들기]·[수업 시작]·[복사] …
// Figma 사본: 디자인 시스템 파일의 Button 컴포넌트.
// ─────────────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_button_size.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'pressable.dart';

/// 버튼 색 종류(DESIGN 7.1).
/// enum = 정해진 몇 가지 값 중 하나만 고를 수 있는 목록이에요.
enum AppButtonVariant {
  /// 주황 바탕 + 남색 글자. 화면에서 가장 중요한 행동 하나에만(화면당 fill은 하나).
  fill,

  /// 옅은 주황 바탕 + 진한 주황 글자. 두 번째 행동, 카드 안 작은 행동.
  weak,

  /// 빨강 바탕 + 흰 글자. 되돌릴 수 없는 행동(“수업 삭제”)에만.
  danger,
}

/// 앱의 기본 버튼.
///
/// - [onPressed]가 null이면 비활성(회색, 누를 수 없음).
/// - [loading]이 true면 글자 대신 점 3개를 보여 주고 **너비는 그대로** 둬요(DESIGN 7.1).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.xlarge,
    this.variant = AppButtonVariant.fill,
    this.loading = false,
    this.expand = false,
  });

  /// 버튼 글자. 동사로 끝내요 — “입장하기”, “수업 시작”(DESIGN 9장).
  final String label;

  /// 눌렀을 때 할 일. null이면 비활성.
  final VoidCallback? onPressed;
  final AppButtonSize size;
  final AppButtonVariant variant;
  final bool loading;

  /// true면 가로를 꽉 채워요. 화면 하단 xlarge CTA에서 써요.
  final bool expand;

  bool get _enabled => onPressed != null && !loading;

  @override
  Widget build(BuildContext context) {
    // 1) 상태에 따라 바탕색·글자색을 고른다. 색은 반드시 AppColors 토큰만(AGENTS 4.1).
    final disabled = onPressed == null && !loading;
    final (Color background, Color foreground) = switch (variant) {
      _ when disabled => (AppColors.surfaceMuted, AppColors.inkDisabled),
      AppButtonVariant.fill => (AppColors.primary, AppColors.onPrimary), // 주황 위 글자는 남색(DESIGN 4.1)
      AppButtonVariant.weak => (AppColors.primaryWeak, AppColors.primaryText),
      AppButtonVariant.danger => (AppColors.danger, AppColors.onDanger),
    };
    final textStyle = AppText.body1Strong.copyWith(fontSize: size.fontSize, color: foreground);

    // 2) 버튼 모양: 높이·모서리·좌우 여백은 크기 토큰(AppButtonSize)에서 가져와요.
    Widget body = Container(
      height: size.height,
      padding: EdgeInsets.symmetric(horizontal: size.horizontalPadding),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size.radius),
      ),
      alignment: Alignment.center,
      // Stack = 위젯을 겹쳐 쌓는 상자. 글자를 투명하게 남겨 두면 로딩 중에도 너비가 그대로예요.
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: loading ? 0 : 1,
            child: Text(label, style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          if (loading) _LoadingDots(color: foreground, dotSize: size.fontSize / 3),
        ],
      ),
    );

    if (expand) body = SizedBox(width: double.infinity, child: body);

    // 3) small 버튼(32)도 손가락이 닿는 영역은 48 이상으로(DESIGN 10장, N6).
    final touchHeight = math.max(size.height, AppSize.minTouchTarget);

    // Semantics: 화면 읽어 주기(스크린리더)가 “입장하기, 버튼”처럼 읽게 알려 줘요.
    return Semantics(
      button: true,
      enabled: _enabled,
      label: loading ? '불러오는 중' : label,
      excludeSemantics: true,
      child: Pressable(
        onTap: _enabled ? onPressed : null,
        child: SizedBox(height: touchHeight, child: Center(heightFactor: 1, child: body)),
      ),
    );
  }
}

/// 로딩 중에 보이는 점 3개.
class _LoadingDots extends StatelessWidget {
  const _LoadingDots({required this.color, required this.dotSize});
  final Color color;
  final double dotSize;

  @override
  Widget build(BuildContext context) {
    // TODO(은재): DESIGN 7.1은 “점 3개 애니메이션”이에요. 지금은 진하기만 다른 점 3개가 멈춰 있어요.
    //   AnimationController를 써서 점이 차례로 깜빡이게 바꿔 보세요.
    //   (동작 줄이기가 켜져 있으면 지금처럼 멈춘 점을 보여 줘야 해요 — pressable.dart의 reduceMotion 참고)
    const opacities = [1.0, 0.6, 0.3];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s4),
          Opacity(
            opacity: opacities[i],
            child: Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        ],
      ],
    );
  }
}
