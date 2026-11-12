// ─────────────────────────────────────────────────────────────
// code_input.dart — 6자리 수업 코드 입력칸 (담당: 이은재)
//
// 칸 6개에 숫자를 하나씩 보여 주는 입력칸이에요(DESIGN.md 7.4, 자체 확장).
// 실제 글자는 보이지 않는 TextField 하나가 받고, 칸 6개는 그 글자를 나눠서 “보여 주기만” 해요.
// 6자리를 다 채우면 onCompleted를 불러서 화면이 바로 확인을 시작해요(F3 “자동으로 확인”).
// 오류가 오면 칸이 빨개지고 짧게 흔들려요(80ms × 3).
// 쓰는 곳: S2 수업 참여.
// ─────────────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_effects.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// 6자리 숫자 코드 입력칸.
class CodeInput extends StatefulWidget {
  const CodeInput({
    super.key,
    required this.onCompleted,
    this.onChanged,
    this.errorText,
    this.enabled = true,
    this.autofocus = true,
  });

  /// 6자리를 다 채웠을 때 불려요. 예: 입장 확인 시작.
  final ValueChanged<String> onCompleted;

  /// 숫자가 바뀔 때마다 불려요. 예: 오류 표시 지우기(S2.not_found “숫자를 고치면 오류가 사라짐”).
  final ValueChanged<String>? onChanged;

  /// 오류 문구. null이 아니면 모든 칸이 빨개지고 흔들려요.
  final String? errorText;

  /// false면 입력을 막아요(확인 중일 때, S2.checking).
  final bool enabled;
  final bool autofocus;

  @override
  State<CodeInput> createState() => _CodeInputState();
}

// with SingleTickerProviderStateMixin: 애니메이션(흔들림)에 필요한 “시계”를 이 State에 붙여 줘요.
class _CodeInputState extends State<CodeInput> with SingleTickerProviderStateMixin {
  /// 보이지 않는 입력칸의 글자를 담는 리모컨. 지금까지 입력한 숫자가 들어 있어요.
  final _controller = TextEditingController();

  /// FocusNode = “지금 이 입력칸에 키보드가 연결돼 있는가”를 알려 주고 조절하는 도구.
  final _focus = FocusNode();

  /// 흔들림 애니메이션. 0 → 1로 한 번 움직이고, 그 값으로 칸을 좌우로 밀어요.
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: AppMotion.shakeStep * AppMotion.shakeCount,
  );

  /// 흔들리는 폭(px). 칸 사이 간격(8)만큼 — 이름 있는 상수(AGENTS 4.2).
  static const double _shakeDistance = AppSpacing.s8;

  @override
  void initState() {
    super.initState();
    // 포커스가 바뀌면(키보드가 열리고 닫히면) “지금 칸” 테두리를 다시 그리려고 화면을 새로 그려요.
    _focus.addListener(() => setState(() {}));
  }

  // didUpdateWidget: 부모 화면이 새 값(예: errorText)으로 이 위젯을 다시 만들 때 불려요.
  @override
  void didUpdateWidget(CodeInput old) {
    super.didUpdateWidget(old);
    final errorAppeared = old.errorText == null && widget.errorText != null;
    if (errorAppeared && !MediaQuery.of(context).disableAnimations) {
      _shake.forward(from: 0); // 오류가 새로 생겼을 때만 한 번 흔들어요.
    }
  }

  // dispose: 화면에서 사라질 때 정리. 컨트롤러들을 닫지 않으면 메모리가 새요.
  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _handleChanged(String value) {
    setState(() {}); // 칸에 보이는 숫자를 다시 그려요.
    widget.onChanged?.call(value);
    if (value.length == AppSize.classCodeLength) widget.onCompleted(value);
  }

  @override
  Widget build(BuildContext context) {
    final code = _controller.text;
    final hasError = widget.errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: '수업 코드 6자리, ${code.length}자리 입력됨',
          child: Stack(
            children: [
              // AnimatedBuilder: 흔들림 값이 바뀔 때마다 칸 줄을 옆으로 밀어서 다시 그려요.
              AnimatedBuilder(
                animation: _shake,
                builder: (context, child) => Transform.translate(
                  offset: Offset(math.sin(_shake.value * math.pi * 2 * AppMotion.shakeCount) * _shakeDistance, 0),
                  child: child,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < AppSize.classCodeLength; i++) ...[
                      if (i > 0) const SizedBox(width: AppSize.codeCellGap),
                      _CodeCell(
                        digit: i < code.length ? code[i] : '',
                        // 지금 입력할 칸 = 입력한 글자 수와 같은 번호의 칸(키보드가 열려 있을 때만 강조).
                        active: _focus.hasFocus && i == code.length,
                        error: hasError,
                      ),
                    ],
                  ],
                ),
              ),
              // 진짜 입력칸: 칸 6개 위에 투명하게 겹쳐 둬서, 칸을 누르면 이 입력칸이 눌려요.
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    enabled: widget.enabled,
                    autofocus: widget.autofocus,
                    keyboardType: TextInputType.number, // 숫자 키패드만 열려요(DESIGN 7.4)
                    showCursor: false,
                    enableInteractiveSelection: false,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly, // 숫자가 아닌 글자는 무시(S2.typing)
                      LengthLimitingTextInputFormatter(AppSize.classCodeLength),
                    ],
                    onChanged: _handleChanged,
                    decoration: const InputDecoration.collapsed(hintText: ''),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.s12),
          Text(widget.errorText!, style: AppText.body2.copyWith(color: AppColors.danger)),
        ],
        const SizedBox(height: AppSpacing.s12),
        // 익명 안심 문구는 항상 보여요(DESIGN 7.4, PRD N1, Q18 ①).
        Text('이름은 저장되지 않아요', style: AppText.caption.copyWith(color: AppColors.inkSecondary)),
      ],
    );
  }
}

/// 칸 하나(44×56). 상태: 빈칸 / 지금 칸(주황 2px) / 숫자 / 오류(빨강 2px).
class _CodeCell extends StatelessWidget {
  const _CodeCell({required this.digit, required this.active, required this.error});
  final String digit;
  final bool active;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final borderColor = error ? AppColors.danger : (active ? AppColors.primary : AppColors.inputBorder);
    final borderWidth = error || active ? AppSize.borderThick : AppSize.borderThin;
    return Container(
      width: AppSize.codeCellWidth,
      height: AppSize.codeCellHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      // 숫자는 고정폭(tabular)으로 — 자릿수가 흔들리지 않게(DESIGN 5장).
      child: Text(digit, style: AppText.tabular(AppText.display).copyWith(color: AppColors.ink)),
    );
  }
}
