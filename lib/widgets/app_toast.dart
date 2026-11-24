// ─────────────────────────────────────────────────────────────
// app_toast.dart — 짧은 알림(토스트) (담당: 이은재)
//
// 화면 아래에 잠깐 떴다가 사라지는 알약 모양 알림이에요(DESIGN.md 7.10).
// 남색 바탕 + 흰 글자, 2.5초. 소리·진동 없음(N2).
// 쓰는 곳: S3 [복사] → “코드를 복사했어요”.
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_effects.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// 토스트를 띄운다. 예: `showAppToast(context, '코드를 복사했어요');`
///
/// ScaffoldMessenger = 화면 아래쪽 알림(SnackBar)을 관리하는 Flutter 기본 도구예요.
void showAppToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar(); // 이미 떠 있는 알림이 있으면 먼저 치워요.
  messenger.showSnackBar(
    SnackBar(
      content: Text(message, style: AppText.body2.copyWith(color: AppColors.onBlockInk)),
      backgroundColor: AppColors.ink,
      duration: AppMotion.toast,
      behavior: SnackBarBehavior.floating, // 화면 아래에 붙지 않고 떠 있게
      shape: const StadiumBorder(), // 알약 모양
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(
        AppLayout.screenPaddingX,
        0,
        AppLayout.screenPaddingX,
        AppLayout.toastOffset,
      ),
    ),
  );
}
