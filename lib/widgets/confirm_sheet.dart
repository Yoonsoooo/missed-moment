// 수업 종료나 대시보드 나가기를 한 번 더 확인하는 공통 바텀시트예요.
// 화면에서 받은 문구를 보여 주고, 취소하면 false, 확인에 성공하면 true를 돌려줘요.

import 'package:flutter/material.dart';

import '../theme/app_button_size.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'app_button.dart';

/// 제목, 설명, 취소 버튼과 확인 버튼을 받는 바텀시트예요.
/// StatefulWidget은 로딩이나 오류처럼 화면이 바뀔 때 쓸 수 있어요.
class ConfirmSheet extends StatefulWidget {
  const ConfirmSheet({
    super.key,
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    this.onConfirm,
    this.errorMessage,
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;

  /// 확인 버튼을 누르면 실행할 작업이에요. 생략하면 바로 닫아요.
  final Future<void> Function()? onConfirm;

  /// 확인 작업이 실패했을 때 보여 줄 문구예요.
  final String? errorMessage;

  @override
  State<ConfirmSheet> createState() => _ConfirmSheetState();
}

/// 버튼을 눌렀을 때 로딩과 오류를 관리하고 바텀시트 내용을 그려요.
class _ConfirmSheetState extends State<ConfirmSheet> {
  /// 확인 작업을 기다리는 동안 true예요.
  bool _busy = false;

  /// 표시할 오류 문구예요. 확인을 다시 누르면 지워져요.
  String? _error;

  Future<void> _confirm() async {
    final action = widget.onConfirm;
    if (action == null) {
      Navigator.of(context).pop(true);
      return;
    }

    // setState로 값을 바꾸면 Flutter가 화면을 다시 그려요.
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      // await는 확인 작업이 끝날 때까지 기다려요.
      await action();

      // mounted는 기다리는 동안 이 바텀시트가 닫혔는지 확인해요.
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = widget.errorMessage;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppLayout.screenPaddingX,
          0,
          AppLayout.screenPaddingX,
          AppLayout.bottomCtaMargin,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // DESIGN.md 7.10: 바텀시트 제목은 title2를 써요.
            Text(widget.title, style: AppText.title2.copyWith(color: AppColors.ink)),
            const SizedBox(height: AppSpacing.s8),
            Text(widget.message, style: AppText.body2.copyWith(color: AppColors.inkSecondary)),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.s12),
              Semantics(
                liveRegion: true,
                child: Text(_error!, style: AppText.body2.copyWith(color: AppColors.danger)),
              ),
            ],
            const SizedBox(height: AppSpacing.s24),
            // DESIGN.md 7.1: 왼쪽은 weak, 오른쪽은 fill 버튼이에요.
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: widget.cancelLabel,
                    size: AppButtonSize.large,
                    variant: AppButtonVariant.weak,
                    expand: true,
                    onPressed: _busy ? null : () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppLayout.dualButtonGap),
                Expanded(
                  child: AppButton(
                    label: widget.confirmLabel,
                    size: AppButtonSize.large,
                    expand: true,
                    loading: _busy,
                    onPressed: _confirm,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}