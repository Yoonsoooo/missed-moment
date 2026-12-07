// ─────────────────────────────────────────────────────────────
// app_text_field.dart — 글자 입력칸 (담당: 이은재)
//
// TDS 텍스트 필드(DESIGN.md 7.3)의 세 가지 모양을 한 위젯으로 그려요.
//   box  : 흰 바탕 + 테두리(높이 56) — 일반 입력
//   hero : 테두리 없이 큰 글자 + 밑줄 — 화면에 입력이 하나뿐일 때(S3 수업 이름)
//   line : 밑줄만 — 바텀시트 안 메모 한 줄(단계 9)
// 위에 라벨, 아래에 도움말 또는 오류 문구가 붙어요.
// 쓰는 곳: S3 수업방 만들기(hero).
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// 입력칸 모양(DESIGN 7.3).
enum AppTextFieldVariant { box, hero, line }

/// 글자 입력칸. 상태(포커스·오류·비활성)에 따라 테두리와 글자색이 바뀌어요.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.variant = AppTextFieldVariant.box,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.maxLength,
    this.keyboardType,
    this.inputFormatters = const [],
    this.maxLines = 1,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  /// TextEditingController = 입력칸 안의 글자를 담고 있는 “리모컨”이에요.
  /// 화면 쪽에서 controller.text로 지금 쓴 글자를 읽을 수 있어요.
  final TextEditingController controller;
  final AppTextFieldVariant variant;

  /// 입력칸 위 작은 제목. 예: “수업 이름”.
  final String? label;

  /// 아무것도 안 썼을 때 흐리게 보이는 안내. 예: “모바일 프로그래밍”.
  final String? hint;

  /// 입력칸 아래 안내(회색). 오류가 있으면 오류 문구가 대신 보여요.
  final String? helperText;

  /// 오류 문구(빨강). null이 아니면 테두리도 빨강이 돼요(DESIGN 7.3).
  final String? errorText;

  /// 최대 글자 수. 넘으면 더 써지지 않아요(예: 수업 이름 30자, P1).
  final int? maxLength;

  /// 휴대폰에서 어떤 키보드를 띄울지 정해요. 예를 들어 숫자 키보드를 요청할 수 있어요.
  final TextInputType? keyboardType;

  /// 입력한 글자를 걸러 주는 규칙이에요. 예를 들어 숫자만 남길 수 있어요.
  final List<TextInputFormatter> inputFormatters;

  /// 입력칸에 보이는 최대 줄 수예요. 기존 입력칸의 기본값은 한 줄이에요.
  final int? maxLines;

  /// false면 비활성(회색 바탕, 흐린 글자).
  final bool enabled;
  final bool autofocus;

  /// 글자가 바뀔 때마다 불리는 함수.
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    final isHero = variant == AppTextFieldVariant.hero;
    final textStyle = (isHero ? AppText.title1 : AppText.body1)
        .copyWith(color: enabled ? AppColors.ink : AppColors.inkDisabled);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(label!, style: AppText.body2.copyWith(color: AppColors.inkSecondary)),
          const SizedBox(height: AppSpacing.s8),
        ],
        TextField(
          controller: controller,
          enabled: enabled,
          autofocus: autofocus,
          style: textStyle,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          keyboardType: keyboardType,
          maxLines: maxLines,
          // 숫자 같은 필요한 글자만 남긴 뒤 최대 글자 수를 적용해요.
          inputFormatters: [
            ...inputFormatters,
            if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
          ],
          decoration: _decoration(hasError),
        ),
        // 아래 안내: 오류가 있으면 오류(빨강), 없으면 도움말(회색).
        if (hasError || helperText != null) ...[
          const SizedBox(height: AppSpacing.s8),
          Text(
            errorText ?? helperText!,
            style: AppText.body2.copyWith(color: hasError ? AppColors.danger : AppColors.inkSecondary),
          ),
        ],
      ],
    );
  }

  /// 모양별 테두리. box 모양은 앱 테마(app_theme.dart의 InputDecorationTheme)를 그대로 써요.
  InputDecoration _decoration(bool hasError) {
    final hintStyle = (variant == AppTextFieldVariant.hero ? AppText.title1 : AppText.body1)
        .copyWith(color: AppColors.inkSecondary); // 안내 글자도 ink-secondary(C2)
    if (variant == AppTextFieldVariant.box) {
      return InputDecoration(hintText: hint, hintStyle: hintStyle, errorText: null);
    }
    // hero는 밑줄 2px, line은 1px(포커스·오류일 때는 2px) — DESIGN 7.3
    final restWidth = variant == AppTextFieldVariant.hero ? AppSize.borderThick : AppSize.borderThin;
    UnderlineInputBorder line(Color color, double width) =>
        UnderlineInputBorder(borderSide: BorderSide(color: color, width: width));
    return InputDecoration(
      hintText: hint,
      hintStyle: hintStyle,
      filled: !enabled,
      fillColor: AppColors.surfaceMuted,
      isDense: true,
      contentPadding: const EdgeInsets.only(bottom: AppSpacing.s8),
      enabledBorder: line(hasError ? AppColors.danger : AppColors.inputBorder, hasError ? AppSize.borderThick : restWidth),
      focusedBorder: line(hasError ? AppColors.danger : AppColors.primary, AppSize.borderThick),
      disabledBorder: line(AppColors.hairline, restWidth),
    );
  }
}
