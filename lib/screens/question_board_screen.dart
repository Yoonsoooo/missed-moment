// ─────────────────────────────────────────────────────────────
// question_board_screen.dart — S7 질문 게시판 (담당: 최윤수)
//
// 학생이 익명으로 질문을 남기고 다른 질문에 공감하는 화면(PRD F7, IA S7).
//   - 학생 수업 틀(in_class_screen.dart)의 ‘질문’ 탭 안에 들어간다 — 그래서 Scaffold 없이 본문만 그린다.
//   - 위쪽 세그먼트로 최신순(기본) / 공감순을 고른다(X2, 학우 피드백 FB4).
//   - 질문 카드: 내용, 작성 시각, 공감 칩(숫자 고정폭, 내가 공감했으면 채워짐)(S7.success).
//   - 공감은 바로 반영되고 서버 응답은 기다리지 않는다. 실패하면 저장소가 되돌리고 토스트(S7.liked, A3).
//   - 하단 [질문 쓰기](또는 끝난 수업 안내, S7.class_ended)는 탭 틀이 탭 바 바로 위에 그린다 —
//     토스트가 하단 CTA 위에 뜨게 하려고(DESIGN 7.10). 누르면 질문 시트(question_sheet.dart, D5).
//   - 이름은 어디에도 보이지 않는다(익명, PRD N1).
// 상태 목록: SCREEN_STATES.yaml S7.
// 카드·빈 상태·스켈레톤은 은재 공통 위젯(lib/widgets — InfoCard·EmptyState·AppSkeleton)을 쓴다(DECISIONS W1).
// ─────────────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/miss_rules.dart';
import '../services/models.dart';
import '../services/services.dart';
import '../theme/app_button_size.dart';
import '../theme/app_colors.dart';
import '../theme/app_effects.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/app_button.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';
import '../widgets/empty_state.dart';
import '../widgets/info_card.dart';
import '../widgets/top_header.dart';

/// 질문 정렬(X2). 처음에는 최신순(S7.success).
enum QuestionSort {
  latest('최신순'),
  likes('공감순');

  const QuestionSort(this.label);
  final String label;
}

class QuestionBoardScreen extends StatefulWidget {
  const QuestionBoardScreen({super.key, required this.room, required this.studentId});

  final ClassRoom room;
  final String studentId;

  @override
  State<QuestionBoardScreen> createState() => _QuestionBoardScreenState();
}

class _QuestionBoardScreenState extends State<QuestionBoardScreen> {
  /// 이 수업의 질문(최신 순). null이면 아직 처음 값을 받지 못함(S7.loading).
  List<Question>? _questions;

  QuestionSort _sort = QuestionSort.latest;

  /// 질문을 불러오지 못함(공통 error 상태).
  bool _failed = false;

  /// 0.3초가 지나도 처음 값이 없으면 스켈레톤을 보여 준다(DESIGN 7.12).
  bool _showSkeleton = false;
  Timer? _skeletonTimer;

  StreamSubscription<List<Question>>? _sub;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _skeletonTimer?.cancel();
    super.dispose();
  }

  /// 질문 실시간 구독. 새 질문·공감 수가 바로 바뀐다. [다시 시도]도 이 함수를 다시 부른다.
  void _subscribe() {
    _sub?.cancel();
    _skeletonTimer?.cancel();
    _failed = false;
    _skeletonTimer = Timer(AppMotion.loadingDelay, () {
      if (mounted && _questions == null) setState(() => _showSkeleton = true);
    });
    _sub = context.read<QuestionService>().watchQuestions(widget.room.id).listen(
          (list) => setState(() => _questions = list),
          onError: (Object _) {
            if (!mounted) return;
            _skeletonTimer?.cancel();
            setState(() => _failed = true);
          },
        );
  }

  /// 공감 넣기/빼기(S7.liked). 화면은 구독으로 바로 바뀌고, 서버가 거절하면 저장소가 되돌린 뒤 토스트.
  void _toggleLike(Question q) {
    unawaited(context
        .read<QuestionService>()
        .setLike(classId: widget.room.id, questionId: q.id, uid: widget.studentId, liked: !q.likedByMe(widget.studentId))
        .catchError((Object _) {
      if (mounted) showAppToast(context, '공감을 반영하지 못했어요');
    }));
  }

  @override
  Widget build(BuildContext context) {
    final questions = _questions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            children: [
              // S7은 모드 블록 없음(DESIGN 8장).
              TopHeader(
                eyebrow: '질문',
                title: '질문 게시판',
                subtitle: questions == null || questions.isEmpty
                    ? widget.room.title
                    : '${widget.room.title} · ${questions.length}개',
              ),
              if (_failed)
                _ErrorState(onRetry: () => setState(_subscribe))
              else if (questions == null)
                (_showSkeleton ? const AppSkeleton(shape: AppSkeletonShape.card) : const SizedBox.shrink())
              else if (questions.isEmpty)
                const EmptyState(
                  icon: Icons.forum_outlined,
                  title: '아직 질문이 없어요',
                  message: '궁금한 점을 익명으로 남겨 보세요',
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppLayout.screenPaddingX, 0, AppLayout.screenPaddingX, AppSpacing.s12),
                  child: _SortSegment(selected: _sort, onSelect: (s) => setState(() => _sort = s)),
                ),
                // 저장소가 이미 최신 순으로 준다(watchQuestions).
                for (final q in _sort == QuestionSort.latest ? questions : questionsByLikes(questions))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppLayout.screenPaddingX, 0, AppLayout.screenPaddingX, AppSpacing.s12),
                    child: _QuestionCard(
                      question: q,
                      likedByMe: q.likedByMe(widget.studentId),
                      onLike: () => _toggleLike(q),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 정렬 세그먼트(DESIGN 7.8): 알약 트랙 surface-muted, 선택된 칸만 surface + ink 600.
class _SortSegment extends StatelessWidget {
  const _SortSegment({required this.selected, required this.onSelect});

  final QuestionSort selected;
  final ValueChanged<QuestionSort> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(
        children: [
          for (final sort in QuestionSort.values) Expanded(child: _option(sort, sort == selected)),
        ],
      ),
    );
  }

  Widget _option(QuestionSort sort, bool isSelected) {
    void select() => onSelect(sort);
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: sort.label,
      onTap: select,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: select,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSize.minTouchTarget),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.surface : null,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            sort.label,
            style: isSelected
                ? AppText.body2.copyWith(color: AppColors.ink, fontWeight: FontWeight.w600)
                : AppText.body2.copyWith(color: AppColors.inkSecondary),
          ),
        ),
      ),
    );
  }
}

/// 질문 카드 한 장: 내용 + 작성 시각 + 공감 칩.
class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.question, required this.likedByMe, required this.onLike});

  final Question question;
  final bool likedByMe;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question.text, style: AppText.body1.copyWith(color: AppColors.ink)),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              Expanded(
                child: Text(
                  hhmm(question.createdAt),
                  style: AppText.tabular(AppText.caption).copyWith(color: AppColors.inkSecondary),
                ),
              ),
              _LikeChip(key: ValueKey('like-${question.id}'), count: question.likeCount, selected: likedByMe, onTap: onLike),
            ],
          ),
        ],
      ),
    );
  }
}

/// 공감 칩(자체 확장, DESIGN 7.0): 알약 모양, 숫자는 고정폭(DESIGN 8장).
/// 내가 공감했으면 primary-weak 바탕 + primary-text 글자(TDS weak), 아니면 흰 바탕 + 1px 선 + ink-secondary.
/// 보이는 높이는 32지만 누르는 영역은 48(N6).
class _LikeChip extends StatelessWidget {
  const _LikeChip({super.key, required this.count, required this.selected, required this.onTap});

  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryText : AppColors.inkSecondary;
    // container: 카드 글자와 합쳐지지 않고 칩이 따로 읽히게.
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: selected ? '공감 $count, 공감했어요' : '공감 $count',
      onTap: onTap, // excludeSemantics가 안쪽 ‘누르기’까지 가려서 다시 넣는다(N6, REVIEW R6)
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.minTouchTarget, minWidth: AppSize.minTouchTarget),
          child: Center(
            child: Container(
              constraints: BoxConstraints(minHeight: AppButtonSize.small.height), // 칩 높이 32(small 버튼과 같음)
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryWeak : AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: selected ? AppColors.primaryWeak : AppColors.hairline, width: AppSize.borderThin),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(selected ? Icons.thumb_up : Icons.thumb_up_outlined, size: AppSpacing.s16, color: color),
                  const SizedBox(width: AppSpacing.s6),
                  Text(
                    '$count',
                    style: AppText.tabular(AppText.body2).copyWith(color: color, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 질문을 불러오지 못했을 때(공통 error 상태).
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppLayout.screenPaddingX),
      child: Column(
        children: [
          Text('질문을 불러오지 못했어요', style: AppText.body1.copyWith(color: AppColors.ink)),
          const SizedBox(height: AppSpacing.s16),
          AppButton(label: '다시 시도', size: AppButtonSize.medium, variant: AppButtonVariant.weak, onPressed: onRetry),
        ],
      ),
    );
  }
}
