// ─────────────────────────────────────────────────────────────
// app_theme.dart — 앱 전체의 기본 모양(ThemeData) 조립
//
// 이 파일이 하는 일:
//   색·글자·모서리 토큰을 모아 Flutter의 `ThemeData` 하나로 만들어요.
//   main.dart에서 `MaterialApp(theme: AppTheme.light)`로 한 번만 넣으면
//   앱의 모든 화면이 같은 기본 배경색·글꼴·입력칸 모양을 갖게 돼요.
//
// 어디서 쓰나: lib/main.dart (MaterialApp)
// 근거: docs/DESIGN.md 4~7장, 11장
// 담당: 이은재
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text.dart';

/// 앱 테마.
abstract final class AppTheme {
  /// 라이트 테마. 이 앱은 라이트 테마만 써요(다크 모드는 범위 밖, PRD Q15).
  ///
  /// `static final`은 "앱이 처음 이 값을 쓸 때 한 번만 만들고 계속 재사용"한다는 뜻이에요.
  static final ThemeData light = _build();

  static ThemeData _build() {
    // ColorScheme = Flutter 기본 위젯들이 참고하는 색 묶음.
    // 우리 색 토큰을 Flutter가 알아듣는 이름에 하나씩 연결해요.
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary, // 주황 위 글자는 남색 (DESIGN 4.1)
      secondary: AppColors.primary, // 두 번째 강조색은 만들지 않아요
      onSecondary: AppColors.onPrimary,
      error: AppColors.danger,
      onError: AppColors.onDanger,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      outline: AppColors.hairline,
    );

    // 입력칸(box 변형)의 테두리 모양을 만드는 작은 함수. (DESIGN 7.3)
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.canvas, // 화면 배경
      fontFamily: AppText.fontFamily,
      fontFamilyFallback: AppText.fontFamilyFallback,

      // 누를 때 물결(ripple) 효과를 끕니다. 눌림은 크기 변화로만 보여 줘요(TDS).
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,

      // Flutter 기본 글자 이름(bodyLarge 등)에 우리 글자 스타일을 연결해요.
      textTheme: TextTheme(
        displaySmall: AppText.display,
        headlineMedium: AppText.title1,
        headlineSmall: AppText.title2,
        titleLarge: AppText.title3,
        titleMedium: AppText.body1Strong,
        bodyLarge: AppText.body1,
        bodyMedium: AppText.body2,
        bodySmall: AppText.caption,
        labelLarge: AppText.body1Strong,
        labelSmall: AppText.eyebrow,
      ),

      // 화면 위 제목줄: 배경은 화면과 같게, 그림자 없음.
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.body1Strong,
      ),

      // 구분선: 1px hairline.
      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: AppSize.borderThin,
        space: AppSize.borderThin,
      ),

      // 바텀시트: 흰 바탕, 윗모서리 28. (DESIGN 7.10)
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.hairline,
        dragHandleSize: Size(AppSize.sheetHandleWidth, AppSize.sheetHandleHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
      ),

      // 글자만 있는 버튼(예: “코드를 모르겠어요”): 배경 없이 진한 주황 글자. (DESIGN 7.1)
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryText,
          textStyle: AppText.body1Strong,
          minimumSize: const Size(AppSize.minTouchTarget, AppSize.minTouchTarget),
          splashFactory: NoSplash.splashFactory,
        ),
      ),

      // 입력칸 기본 모양: 흰 바탕, 1px 진회색 테두리(inputBorder), 모서리 12.
      // 포커스 2px 주황, 오류 테두리·글자 빨강. (DESIGN 7.3, 대비 보정 C6)
      // 안내 글자(hint)도 글자라서 연회색(inkTertiary) 대신 inkSecondary를 써요. (대비 보정 C2)
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s16,
        ),
        labelStyle: AppText.body2.copyWith(color: AppColors.inkSecondary),
        hintStyle: AppText.body1.copyWith(color: AppColors.inkSecondary),
        helperStyle: AppText.body2.copyWith(color: AppColors.inkSecondary),
        errorStyle: AppText.body2.copyWith(color: AppColors.danger),
        enabledBorder: border(AppColors.inputBorder, AppSize.borderThin),
        focusedBorder: border(AppColors.primary, AppSize.borderThick),
        errorBorder: border(AppColors.danger, AppSize.borderThin),
        focusedErrorBorder: border(AppColors.danger, AppSize.borderThick),
        disabledBorder: border(AppColors.hairline, AppSize.borderThin),
      ),
    );
  }
}
