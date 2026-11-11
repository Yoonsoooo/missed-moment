// ─────────────────────────────────────────────────────────────
// app_spacing.dart — 간격 · 모서리 · 크기 숫자 모음
//
// 이 파일이 하는 일:
//   여백(padding), 사이 간격(gap), 모서리 둥글기(radius), 정해진 부품 크기를
//   이름 붙여 모아 둡니다. 화면 코드에 16, 24 같은 숫자를 직접 쓰지 않고
//   AppSpacing.s16, AppLayout.screenPaddingX처럼 씁니다. (AGENTS.md 4.2 매직 넘버 금지)
//
// 어디서 쓰나: 모든 화면과 공통 위젯
// 근거: docs/DESIGN.md spacing · layout · rounded, 6장, 7장 각 컴포넌트 크기
// 담당: 이은재
// ─────────────────────────────────────────────────────────────

/// 간격 단계. 이 10개 숫자만 써요. (DESIGN 6장)
/// 이름의 숫자가 곧 px 값이에요. 예) s16 = 16px
abstract final class AppSpacing {
  static const double s4 = 4;
  static const double s6 = 6;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;
}

/// 화면 배치에 반복해서 쓰는 여백. (DESIGN layout)
abstract final class AppLayout {
  /// 화면 왼쪽·오른쪽 여백.
  static const double screenPaddingX = AppSpacing.s24;

  /// 큰 덩어리(섹션) 사이 간격.
  static const double sectionGap = AppSpacing.s32;

  /// 카드 안쪽 여백.
  static const double cardPadding = AppSpacing.s20;

  /// 목록 한 줄의 위아래 여백.
  static const double listRowPaddingY = AppSpacing.s16;

  /// 화면 맨 아래 버튼(하단 CTA)의 좌우·아래 여백. 아래쪽은 SafeArea를 더해요.
  static const double bottomCtaMargin = AppSpacing.s16;

  /// 화면 머리(Top) 위·아래 여백 (TDS Top 기본값).
  static const double topPaddingY = AppSpacing.s24;

  /// 이중 버튼(왼쪽 weak · 오른쪽 fill) 사이 간격.
  static const double dualButtonGap = AppSpacing.s8;

  /// 토스트가 하단 버튼 위로 떠 있는 거리.
  static const double toastOffset = AppSpacing.s16;
}

/// 모서리 둥글기. 버튼 모서리는 여기 말고 AppButtonSize에 있어요(크기와 묶여 있음).
abstract final class AppRadius {
  /// 코드 입력 한 칸, 배지.
  static const double sm = 8;

  /// 입력칸(box), 급증 배너.
  static const double md = 12;

  /// 카드, 컬러 블록.
  static const double lg = 20;

  /// 바텀시트 윗모서리.
  static const double xl = 28;

  /// 알약 모양 — 칩, 세그먼트, 토스트. 버튼에는 쓰지 않아요.
  static const double pill = 999;
}

/// 정해진 부품 크기. (DESIGN 7장, 10장)
abstract final class AppSize {
  /// 손가락으로 누르는 영역의 최소 크기(가로·세로). 작은 버튼도 투명 영역을 여기까지 넓혀요.
  static const double minTouchTarget = 48;

  /// ‘놓쳤어요’ 원형 버튼 지름.
  static const double missButtonDiameter = 220;

  /// 코드 입력 한 칸의 너비·높이와 칸 사이 간격.
  static const double codeCellWidth = 44;
  static const double codeCellHeight = 56;
  static const double codeCellGap = 8;

  /// 수업 코드 자릿수. 입력칸 개수와 검증에 같이 써요.
  static const int classCodeLength = 6;

  /// 텍스트 필드(box) 높이.
  static const double textFieldHeight = 56;

  /// 배지 높이(small).
  static const double badgeHeight = 24;

  /// 목록 왼쪽 아이콘·숫자 칸.
  static const double listLeading = 40;

  /// 빈 상태 원의 지름.
  static const double emptyStateCircle = 120;

  /// 바텀시트 손잡이 크기.
  static const double sheetHandleWidth = 36;
  static const double sheetHandleHeight = 4;

  /// 그래프 막대 폭과 위쪽 모서리.
  static const double chartBarWidth = 12;
  static const double chartBarRadius = 6;

  /// 테두리 두께: 평소 1px, 포커스·오류 2px.
  static const double borderThin = 1;
  static const double borderThick = 2;
}
