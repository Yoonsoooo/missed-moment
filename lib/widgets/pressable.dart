// ─────────────────────────────────────────────────────────────
// pressable.dart — 누르면 살짝 작아지는 감싸개 (담당: 이은재)
//
// 버튼·카드처럼 누를 수 있는 것을 이걸로 감싸면, 누르는 동안 크기가 96%로 줄었다가 돌아와요.
// 색은 바꾸지 않아요 — DESIGN.md 7.1 “눌림은 크기로만(scale 0.96), 색 그대로”.
// 쓰는 곳: AppButton(app_button.dart), S1 역할 카드.
// ─────────────────────────────────────────────────────────────

// import: 다른 파일에 있는 코드를 가져와 쓰겠다는 선언이에요.
// material.dart에는 Flutter 기본 위젯(Container, Text, GestureDetector …)이 들어 있어요.
import 'package:flutter/material.dart';

import '../theme/app_effects.dart';

/// 자식(child)을 누르면 살짝 줄어들게 보여 주는 위젯.
///
/// StatefulWidget = “화면에 기억할 값(상태)이 있는 위젯”이에요.
/// 여기서는 “지금 손가락이 닿아 있는가”를 기억해야 해서 Stateful로 만들었어요.
/// (기억할 게 없으면 StatelessWidget을 써요.)
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = AppMotion.pressScale,
    this.duration = AppMotion.press,
  });

  /// 감쌀 위젯(버튼 모양, 카드 모양 …).
  final Widget child;

  /// 눌렀다 뗐을 때 할 일. null이면 누를 수 없는 상태(비활성)라서 줄어들지도 않아요.
  final VoidCallback? onTap;

  /// 눌렸을 때 크기. 기본 0.96(DESIGN 7.1). ‘놓쳤어요’ 버튼은 0.92를 넘겨요(DESIGN 7.2).
  final double scale;

  /// 줄어드는 데 걸리는 시간. 기본 100ms.
  final Duration duration;

  // createState: 이 위젯의 “기억 상자(State)”를 만드는 함수예요. 아래 _PressableState가 그 상자예요.
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  /// 지금 손가락이 닿아 있는가. 닿으면 true, 떼거나 취소되면 false로 바뀌어요.
  bool _down = false;

  // setState(() { ... }): 기억한 값을 바꾸고 “화면을 다시 그려 줘”라고 Flutter에 알리는 함수예요.
  void _setDown(bool value) {
    if (widget.onTap == null) return; // 비활성이면 아무 반응도 하지 않아요.
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    // 휴대폰 설정에서 “동작 줄이기”를 켠 사람에게는 움직임을 보여 주지 않아요(DESIGN 10장).
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    // GestureDetector: 누르기·떼기 같은 손가락 동작을 알아채는 위젯이에요.
    return GestureDetector(
      behavior: HitTestBehavior.opaque, // 투명한 빈 곳을 눌러도 알아채게 해요.
      onTapDown: (_) => _setDown(true),
      onTapUp: (_) => _setDown(false),
      onTapCancel: () => _setDown(false),
      onTap: widget.onTap,
      // AnimatedScale: scale 값이 바뀌면 duration 동안 부드럽게 크기를 바꿔 줘요.
      child: AnimatedScale(
        scale: _down && !reduceMotion ? widget.scale : 1.0,
        duration: widget.duration,
        child: widget.child,
      ),
    );
  }
}
