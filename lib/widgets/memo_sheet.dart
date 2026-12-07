// ─────────────────────────────────────────────────────────────
// memo_sheet.dart — S6 메모 바텀시트 (담당: 최윤수 — S6 전용 위젯, 2026-12-06 사용자 결정)
//
// 내가 놓친 순간 하나에 메모를 남기고 슬라이드 번호를 고치는 시트(S6.memo_editing, PRD F6·R3, DESIGN 7.10).
//   - 제목 ‘슬라이드 12 · 09:23’, 메모 입력(line, 200자), 슬라이드 번호(1~999), [저장](large).
//   - 입력이 범위 밖이면 시트 안에 오류를 보여 주고 쓴 내용은 그대로 둔다(S6.memo_error).
//   - 저장 자체(서버에 보내기)는 화면이 [onSave]로 한다. 서버 응답은 기다리지 않는다(ARCHITECTURE 6.2).
// 손잡이·윗모서리·바탕색은 앱 테마(AppTheme.bottomSheetTheme)가 그린다.
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/miss_rules.dart';
import '../services/models.dart';
import '../services/services.dart';
import '../theme/app_button_size.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'app_button.dart';
import 'app_text_field.dart';

/// 슬라이드 번호 칸의 최대 글자 수(999 → 3자리).
const int kSlideDigits = 3;

/// 메모 시트. 저장에 성공하면 true로 닫힌다.
class MemoSheet extends StatefulWidget {
  const MemoSheet({super.key, required this.record, required this.memo, required this.onSave});

  /// 메모를 다는 내 기록.
  final MissRecord record;

  /// 지금 저장돼 있는 메모(없으면 빈 글자).
  final String memo;

  /// [저장]을 누르면 부른다. 입력 검사는 이 시트가 먼저 하고, 그래도 바로 예외가 나면 시트 안에 오류를 보여 준다.
  /// 서버에 보내는 일은 기다리지 않으므로 이 함수는 바로 끝나야 한다.
  final void Function({required String memo, required int slide}) onSave;

  @override
  State<MemoSheet> createState() => _MemoSheetState();
}

class _MemoSheetState extends State<MemoSheet> {
  late final TextEditingController _memo = TextEditingController(text: widget.memo);
  late final TextEditingController _slide = TextEditingController(text: '${widget.record.slide}');

  /// 슬라이드 번호 오류(범위 밖·숫자 아님).
  String? _slideError;

  /// 그 밖의 저장 오류(S6.memo_error).
  String? _error;

  @override
  void dispose() {
    _memo.dispose();
    _slide.dispose();
    super.dispose();
  }

  void _save() {
    // 1) 입력 검사 — 둘 다 맞을 때만 보낸다(한쪽만 저장되지 않게).
    final slide = int.tryParse(_slide.text.trim()) ?? 0;
    try {
      checkSlide(slide);
    } on ArgumentError catch (e) {
      setState(() => _slideError = '${e.message}');
      return;
    }
    // 2) 보내기. 서버 응답은 기다리지 않는다 — 바로 예외가 날 때만 시트 안에 오류.
    try {
      widget.onSave(memo: _memo.text, slide: slide);
    } catch (_) {
      setState(() {
        _slideError = null;
        _error = '저장하지 못했어요. 다시 시도해 주세요';
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    // 키보드가 올라오면 시트도 그만큼 올라가게(viewInsets = 키보드가 가린 높이).
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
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
              Text(
                '슬라이드 ${r.slide} · ${hhmm(r.createdAt)}',
                style: AppText.tabular(AppText.title2).copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: AppSpacing.s24),
              AppTextField(
                controller: _memo,
                variant: AppTextFieldVariant.line,
                label: '메모',
                hint: '무엇을 놓쳤는지 적어 두세요',
                maxLength: kMaxMemoLength,
                autofocus: true,
              ),
              const SizedBox(height: AppSpacing.s24),
              AppTextField(
                controller: _slide,
                variant: AppTextFieldVariant.line,
                label: '슬라이드 번호',
                helperText: '$kMinSlide~$kMaxSlide 숫자만 써 주세요',
                errorText: _slideError,
                maxLength: kSlideDigits,
                // 숫자 키보드를 띄우고 숫자만 받는다. 범위(1~999)는 저장할 때 따로 검사한다.
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) {
                  if (_slideError != null) setState(() => _slideError = null);
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.s12),
                Semantics(
                  liveRegion: true,
                  child: Text(_error!, style: AppText.body2.copyWith(color: AppColors.danger)),
                ),
              ],
              const SizedBox(height: AppSpacing.s24),
              AppButton(label: '저장', size: AppButtonSize.large, expand: true, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
