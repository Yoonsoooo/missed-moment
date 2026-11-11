// ─────────────────────────────────────────────────────────────
// app_button_size.dart — 버튼 크기 4단계
//
// 이 파일이 하는 일:
//   토스 TDS 버튼의 4가지 크기(small · medium · large · xlarge)를 정해 둡니다.
//   높이와 모서리 둥글기는 크기에 "묶여" 있어서 따로 섞어 쓰지 않아요. (DESIGN 6장, 7.1)
//
// 쓰는 곳(DESIGN 7.1):
//   xlarge — 화면 맨 아래 꽉 찬 버튼 “입장하기”, “수업방 만들기”, “질문 쓰기” (기본값)
//   large  — 바텀시트 안 버튼, 이중 버튼
//   medium — 카드 안 버튼 “메모 추가”
//   small  — 목록 오른쪽 작은 버튼 “복사”
//
// 담당: 이은재
// ─────────────────────────────────────────────────────────────

/// 버튼 크기.
///
/// `enum`은 "정해진 몇 가지 중 하나"를 고르는 타입이에요.
/// 각 값 옆의 괄호 안 숫자가 (높이, 모서리, 글자 크기, 좌우 여백)이에요.
/// 쓰는 법: `AppButtonSize.xlarge.height` → 56
enum AppButtonSize {
  //      높이  모서리 글자  좌우 여백
  small(32, 8, 13, 12),
  medium(38, 10, 15, 16),
  large(48, 14, 17, 20),
  xlarge(56, 16, 17, 20);

  /// enum 값마다 숫자 4개를 저장하는 생성자.
  const AppButtonSize(
    this.height,
    this.radius,
    this.fontSize,
    this.horizontalPadding,
  );

  /// 버튼 높이(px). TDS 그대로.
  final double height;

  /// 모서리 둥글기(px). TDS 그대로.
  final double radius;

  /// 글자 크기(px). 굵기는 모두 600.
  final double fontSize;

  /// 좌우 여백(px). xlarge의 20만 DESIGN에 적힌 값이고,
  /// small·medium·large 값은 단계 3에서 정한 로컬 확장이에요(DESIGN 7.1에 기록).
  final double horizontalPadding;
}
