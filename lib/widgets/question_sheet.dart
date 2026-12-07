// ─────────────────────────────────────────────────────────────
// question_sheet.dart — 질문 작성 바텀시트 (담당: 최윤수 — S6·S7 전용 위젯, DECISIONS W2)
//
// S7 [질문 쓰기]와 S6 [질문 남기기]가 같은 시트를 연다(IA D5, S7.writing, DESIGN 7.10).
//   - 제목 ‘질문 남기기’, 입력칸, ‘익명으로 올라가요’, 글자 수 ‘n/200’(P2), [질문 남기기](비어 있으면 비활성).
//   - 저장은 기다리지 않는다(ARCHITECTURE 6.2, Q28 ②): 바로 닫히고 새 질문이 목록 맨 위에 보인다(S7.posted).
//   - 그 자리에서 실패하면 시트 안에 오류, 쓴 내용은 그대로(S7.post_error).
//     서버가 나중에 거절하면(예: 그사이 수업이 끝남) 토스트로 알리고, 질문은 저장소가 목록에서 되돌린다.
// 손잡이·윗모서리·바탕색은 앱 테마(AppTheme.bottomSheetTheme)가 그린다.
// ─────────────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/services.dart';
import '../theme/app_button_size.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'app_button.dart';
import 'app_text_field.dart';
import 'app_toast.dart';

/// 질문 입력칸 줄 수. 칸은 처음부터 이 줄 수 높이로 보이고(Flutter는 maxLines만 주면 높이가 고정됨),
/// 긴 질문은 다음 줄로 넘어가며, 이 줄 수를 넘으면 칸 안에서 스크롤된다.
const int kQuestionFieldMaxLines = 4;

/// 질문 시트를 열고, 남기면 토스트까지 띄운다. S6·S7이 같이 부른다.
Future<void> openQuestionSheet(BuildContext context, {required String classId, required String authorId}) async {
  final questions = context.read<QuestionService>();
  final posted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true, // 키보드가 올라와도 시트가 가려지지 않게
    builder: (_) => QuestionSheet(
      onPost: (text) {
        // 기다리지 않는다. 서버가 나중에 거절하면 토스트(질문은 저장소가 되돌림).
        unawaited(questions.postQuestion(classId: classId, authorId: authorId, text: text).catchError((Object _) {
          if (context.mounted) showAppToast(context, '질문을 올리지 못했어요. 다시 시도해 주세요');
        }));
      },
    ),
  );
  if (posted == true && context.mounted) showAppToast(context, '질문을 남겼어요');
}

/// 질문 작성 시트. 남기면 true로 닫힌다.
class QuestionSheet extends StatefulWidget {
  const QuestionSheet({super.key, required this.onPost});

  /// [질문 남기기]를 누르면 부른다. 바로 끝나야 하고, 그 자리에서 예외가 나면 시트 안에 오류를 보여 준다.
  final void Function(String text) onPost;

  @override
  State<QuestionSheet> createState() => _QuestionSheetState();
}

class _QuestionSheetState extends State<QuestionSheet> {
  final TextEditingController _text = TextEditingController();

  /// 그 자리에서 실패했을 때 문구(S7.post_error).
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _post() {
    try {
      widget.onPost(_text.text);
    } catch (_) {
      setState(() => _error = '질문을 올리지 못했어요. 다시 시도해 주세요');
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    // 앞뒤 공백만 있으면 비어 있는 것으로 본다(S7.writing — 앞뒤 공백 제거).
    final empty = _text.text.trim().isEmpty;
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
              Text('질문 남기기', style: AppText.title2.copyWith(color: AppColors.ink)),
              const SizedBox(height: AppSpacing.s24),
              AppTextField(
                controller: _text,
                hint: '궁금한 점을 적어 주세요',
                maxLength: kMaxQuestionLength,
                maxLines: kQuestionFieldMaxLines,
                autofocus: true,
                onChanged: (_) => setState(() => _error = null), // 글자 수·버튼 상태를 다시 그림
              ),
              const SizedBox(height: AppSpacing.s8),
              Row(
                children: [
                  Expanded(
                    child: Text('익명으로 올라가요', style: AppText.body2.copyWith(color: AppColors.inkSecondary)),
                  ),
                  Text(
                    '${_text.text.length}/$kMaxQuestionLength',
                    style: AppText.tabular(AppText.caption).copyWith(color: AppColors.inkSecondary),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.s12),
                Semantics(
                  liveRegion: true,
                  child: Text(_error!, style: AppText.body2.copyWith(color: AppColors.danger)),
                ),
              ],
              const SizedBox(height: AppSpacing.s24),
              AppButton(
                label: '질문 남기기',
                size: AppButtonSize.large,
                expand: true,
                onPressed: empty ? null : _post,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
