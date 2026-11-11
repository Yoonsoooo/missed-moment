// ─────────────────────────────────────────────────────────────
// app_effects.dart — 그림자와 움직임(모션)
//
// 이 파일이 하는 일:
//   1) 그림자: 앱 전체에서 딱 2종류만 써요. (DESIGN elevation, 6장)
//      - hero  : ‘놓쳤어요’ 버튼 하나에만
//      - sheet : 바텀시트·토스트처럼 화면 위에 떠 있는 것에만
//      카드·버튼·글자에는 그림자를 주지 않아요.
//   2) 움직임: 눌림 크기, 걸리는 시간 같은 숫자. (DESIGN motion)
//      토스는 모션 숫자를 공개하지 않아서, 여기 값은 모두 우리가 정한 "로컬 확장"이에요.
//
// 담당: 이은재
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

/// 그림자 모음.
///
/// `BoxShadow` 읽는 법:
///   offset     = 그림자가 얼마나 옮겨지는지 (x 오른쪽, y 아래)
///   blurRadius = 얼마나 흐릿하게 퍼지는지
///   color      = 그림자 색 (뒤 숫자 0x59 ≈ 35% 불투명, 0x14 ≈ 8% 불투명)
abstract final class AppShadow {
  /// ‘놓쳤어요’ 버튼 전용 주황 그림자: 0 12 32 rgba(232,103,42,0.35).
  static const List<BoxShadow> hero = [
    BoxShadow(
      offset: Offset(0, 12),
      blurRadius: 32,
      color: Color(0x59E8672A),
    ),
  ];

  /// 바텀시트·토스트용 아주 옅은 그림자: 0 -4 24 rgba(20,33,61,0.08).
  static const List<BoxShadow> sheet = [
    BoxShadow(
      offset: Offset(0, -4),
      blurRadius: 24,
      color: Color(0x1414213D),
    ),
  ];
}

/// 움직임 숫자 모음.
///
/// `Duration(milliseconds: 100)` = 0.1초.
/// 휴대폰의 "동작 줄이기"가 켜져 있으면 위젯에서 이 움직임을 건너뛰어야 해요.
/// (확인: `MediaQuery.of(context).disableAnimations`, DESIGN 10장)
abstract final class AppMotion {
  /// 버튼을 누르는 동안 작아지는 비율. 색은 바꾸지 않아요(TDS: 눌림은 크기로만).
  static const double pressScale = 0.96;

  /// 눌림 애니메이션 시간.
  static const Duration press = Duration(milliseconds: 100);

  /// ‘놓쳤어요’ 버튼은 조금 더 크게 눌려요 (0.92배 → 원래대로).
  static const double missPressScale = 0.92;
  static const Duration missPress = Duration(milliseconds: 160);

  /// 인원 숫자가 바뀔 때 위로 밀려 올라가는 시간.
  static const Duration countChange = Duration(milliseconds: 200);

  /// 코드가 틀렸을 때 칸이 흔들리는 한 번의 시간과 횟수 (80ms × 3번).
  static const Duration shakeStep = Duration(milliseconds: 80);
  static const int shakeCount = 3;

  /// 이 시간 안에 끝나는 요청에는 로딩 표시를 아예 띄우지 않아요. (DESIGN 7.12)
  static const Duration loadingDelay = Duration(milliseconds: 300);

  /// 토스트가 떠 있는 시간.
  static const Duration toast = Duration(milliseconds: 2500);

  /// 급증 배너가 자동으로 접히기까지의 시간.
  static const Duration spikeBanner = Duration(seconds: 10);
}
