// ─────────────────────────────────────────────────────────────
// app_text.dart — 앱의 "글자 스타일"
//
// 이 파일이 하는 일:
//   글자 크기·굵기·줄 높이·자간을 9가지 이름(display, title1 …)으로 정해 둡니다.
//   화면 코드에서는 fontSize: 18처럼 숫자를 직접 쓰지 않고
//   AppText.body1처럼 "이름"을 씁니다. (AGENTS.md 4.1)
//
// 크기는 토스 TDS의 t1~t7 단계를 그대로 따라요. (DESIGN 5장)
// 휴대폰의 "글자 크기 크게" 설정을 켜면 Flutter가 알아서 이 크기를 키워 줘요.
//
// 어디서 쓰나: 모든 화면과 공통 위젯
// 근거: docs/DESIGN.md typography, 5장 "타이포그래피"
// 담당: 이은재
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// 글자 스타일 모음.
///
/// `TextStyle`은 "글자를 어떻게 그릴지" 적은 설정표예요.
///   fontSize      = 글자 크기(px)
///   fontWeight    = 굵기 (w400 보통, w600 약간 굵게, w700 굵게)
///   height        = 줄 높이 ÷ 글자 크기 (예: 줄 높이 25.5 ÷ 17 = 1.5)
///   letterSpacing = 글자 사이 간격(음수면 촘촘하게)
abstract final class AppText {
  /// 앱에 넣을 한글 글꼴 이름. pubspec.yaml의 fonts 항목 이름과 같아야 해요.
  /// 글꼴 파일을 아직 넣지 않았다면 Flutter가 휴대폰 기본 글꼴로 대신 그려요.
  static const String fontFamily = 'Pretendard';

  /// Pretendard가 없을 때 대신 찾아볼 글꼴.
  static const List<String> fontFamilyFallback = ['Noto Sans KR'];

  // 공통으로 쓰는 기본값을 미리 만들어 두고, 아래 스타일들은 크기·굵기만 바꿔 써요.
  static const TextStyle _base = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    color: AppColors.ink,
  );

  /// TDS t1 · 30/40 · 700. 수업 코드 `482913`, “지금 7명”의 숫자.
  static final TextStyle display = _base.copyWith(
    fontSize: 30,
    height: 40 / 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
  );

  /// TDS t2 · 26/35 · 700. 화면 첫 제목 “수업 참여”, ‘놓쳤어요’ 버튼 글자.
  static final TextStyle title1 = _base.copyWith(
    fontSize: 26,
    height: 35 / 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );

  /// TDS t3 · 22/31 · 700. 바텀시트 제목, 리포트 섹션 제목.
  static final TextStyle title2 = _base.copyWith(
    fontSize: 22,
    height: 31 / 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  /// TDS t4 · 20/29 · 600. 카드 제목 “슬라이드 12”, 빈 상태 제목.
  static final TextStyle title3 = _base.copyWith(
    fontSize: 20,
    height: 29 / 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );

  /// TDS t5 · 17/25.5 · 400. 기본 본문, 입력한 글자.
  static final TextStyle body1 = _base.copyWith(
    fontSize: 17,
    height: 25.5 / 17,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.2,
  );

  /// TDS t5 · 17/25.5 · 600. 버튼 글자, 목록의 주 텍스트.
  static final TextStyle body1Strong = body1.copyWith(
    fontWeight: FontWeight.w600,
  );

  /// TDS t6 · 15/22.5 · 400. 부제, 보조 설명, 입력칸 도움말·오류.
  static final TextStyle body2 = _base.copyWith(
    fontSize: 15,
    height: 22.5 / 15,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.1,
  );

  /// TDS t7 · 13/19.5 · 400. “09:23”, “3분 전” 같은 메타 정보.
  static final TextStyle caption = _base.copyWith(
    fontSize: 13,
    height: 19.5 / 13,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  /// TDS t7 · 13/19.5 · 600. “학생 모드” 같은 작은 섹션 라벨.
  static final TextStyle eyebrow = _base.copyWith(
    fontSize: 13,
    height: 19.5 / 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.4,
  );

  /// 숫자 자릿수가 흔들리지 않게 "고정폭 숫자"로 바꿔 줘요.
  /// 수업 코드·시간·인원 수에 씁니다. (DESIGN 5장)
  ///
  /// 예) `AppText.tabular(AppText.display)` → 482913이 칸에 딱 맞게 정렬됨
  static TextStyle tabular(TextStyle style) => style.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
