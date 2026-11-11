// ─────────────────────────────────────────────────────────────
// app_colors.dart — 앱의 "색상표"
//
// 이 파일이 하는 일:
//   앱에서 쓰는 모든 색을 이름을 붙여 한곳에 모아 둡니다.
//   화면 코드에서는 Color(0xFFE8672A)처럼 숫자를 직접 쓰지 않고
//   AppColors.primary처럼 "이름"으로 꺼내 씁니다. (AGENTS.md 4.1)
//   그래야 색을 바꿀 일이 생겨도 이 파일 한 곳만 고치면 됩니다.
//
// 어디서 쓰나: 모든 화면(lib/screens)과 공통 위젯(lib/widgets)
// 근거: docs/DESIGN.md 맨 위 colors 목록, 4장 "색"
// 담당: 이은재
// ─────────────────────────────────────────────────────────────

// Flutter의 기본 부품(Color 등)을 쓰려면 이 줄이 꼭 필요해요.
import 'package:flutter/material.dart';

/// 앱 색상표.
///
/// `abstract final class`는 "객체를 만들지 않고 이름만 모아 두는 상자"예요.
/// 그래서 `AppColors()`처럼 만들 필요 없이 `AppColors.primary`로 바로 씁니다.
///
/// 색을 적는 방법 `Color(0xFFE8672A)`:
///   0x  = 16진수 숫자라는 표시
///   FF  = 불투명도(FF = 100% 불투명)
///   E8672A = 디자인 문서에 적힌 색 코드 #E8672A
abstract final class AppColors {
  // ── 브랜드 · 행동 ─────────────────────────────
  // "누를 수 있는 핵심 행동"에만 쓰는 주황. 두 번째 강조색은 만들지 않아요. (DESIGN 4.1)

  /// 주황. ‘놓쳤어요’ 버튼, 화면의 주요 버튼(fill) 배경.
  static const Color primary = Color(0xFFE8672A);

  /// 흰 배경·학생 블록 위에 쓰는 주황 "글자"·링크. primary는 글자색으로 쓰지 않아요.
  /// (2026-11-11 대비 보정 C1: #B8461A → #A63F14, 학생 블록 위에서도 4.5:1을 넘게)
  static const Color primaryText = Color(0xFFA63F14);

  /// 아주 옅은 주황. weak 버튼 배경, 선택된 칩 배경, 쿨다운 중인 놓쳤어요 버튼.
  static const Color primaryWeak = Color(0xFFFDEDE4);

  /// 주황 면 "위"의 글자색(남색). 주황 위에 흰 글자는 쓰지 않아요(대비 부족).
  static const Color onPrimary = Color(0xFF14213D);

  /// 키보드로 이동할 때 보이는 포커스 링(안쪽 1px).
  static const Color focusRing = Color(0xFFF2A27A);

  /// 포커스 링 바깥쪽 3px 옅은 링.
  static const Color focusRingOuter = Color(0xFFFBD5C0);

  // ── 글자 ──────────────────────────────────────
  // 회색은 토스 TDS grey 스케일 값만 써요. 새 회색은 만들지 않아요. (DESIGN 4.1)

  /// 제목·본문의 기본 글자색(남색).
  static const Color ink = Color(0xFF14213D);

  /// 보조 설명 글자 (TDS grey700). 시간·캡션·비선택 탭·입력칸 안내 글자도 이 색이에요.
  static const Color inkSecondary = Color(0xFF4E5968);

  /// 연한 회색 (TDS grey500). ⚠ 글자에는 쓰지 않아요 — 바탕과 대비가 모자라요.
  /// 장식용 아이콘처럼 "읽지 않아도 되는" 것에만 써요. (대비 보정 C2)
  static const Color inkTertiary = Color(0xFF8B95A1);

  /// 비활성(누를 수 없는) 글자 (TDS grey400).
  static const Color inkDisabled = Color(0xFFB0B8C1);

  // ── 표면(바탕) ────────────────────────────────
  // 그림자 대신 "색 층"으로 구분해요: canvas → surface → hairline (DESIGN 4.2)

  /// 화면 전체 배경(따뜻한 오프화이트).
  static const Color canvas = Color(0xFFF7F6F2);

  /// 카드·입력칸·바텀시트 바탕(흰색).
  static const Color surface = Color(0xFFFFFFFF);

  /// 비활성 버튼 바탕, 로딩 스켈레톤 (TDS grey100).
  static const Color surfaceMuted = Color(0xFFF2F4F6);

  /// 1px 구분선, 카드 테두리 (TDS grey200). 장식용이라 연해도 괜찮아요.
  static const Color hairline = Color(0xFFE5E8EB);

  /// 입력칸·코드 입력 칸의 테두리 (TDS grey600).
  /// 입력칸은 "여기에 쓰세요"를 알려 주는 테두리라 바탕과 3:1 이상 차이가 나야 해요. (대비 보정 C6)
  static const Color inputBorder = Color(0xFF6B7684);

  // ── 모드 컬러 블록 (배경 전용, 한 화면에 하나) ─────────

  /// 학생 모드 상단 패널, 급증 알림 배너 (살구색).
  static const Color blockStudent = Color(0xFFFBE3D6);

  /// 교수 모드 상단 패널 (하늘색).
  static const Color blockProfessor = Color(0xFFE3ECFB);

  /// 공통 화면 패널, 빈 상태 바탕.
  static const Color blockNeutral = Color(0xFFECEAE3);

  /// 진한 강조 패널. 리포트 맨 위 결론 카드 한 장에만 써요.
  static const Color blockInk = Color(0xFF14213D);

  /// blockInk 위의 글자색(흰색).
  static const Color onBlockInk = Color(0xFFFFFFFF);

  // ── 의미 색 (아이콘·작은 글자에만, 면으로 칠하지 않음) ─────

  /// 성공 — ‘기록됨’ 체크와 글자 (TDS green900). (대비 보정 C4: green700 → green900)
  static const Color success = Color(0xFF027648);

  /// 오류·삭제 — 입력 오류 글자, 테두리 (TDS red700). (대비 보정 C3: red600 → red700)
  static const Color danger = Color(0xFFD22030);

  /// danger 버튼 위 글자색(흰색). “수업 삭제” 같은 버튼에만.
  static const Color onDanger = Color(0xFFFFFFFF);

  // ── 그래프 ────────────────────────────────────

  /// 그래프의 평소 막대 (TDS grey500). (대비 보정 C5: grey300 → grey500)
  /// 급증 막대와는 색 + 막대 위 숫자로 구분해요(색만으로 구분하지 않음).
  static const Color chartBase = Color(0xFF8B95A1);

  /// 그래프의 급증 막대. primary와 같은 주황이에요.
  static const Color chartPeak = primary;
}
