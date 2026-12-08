// ─────────────────────────────────────────────────────────────
// report_screen.dart — S9 요약 리포트 (담당: 최윤수)
//
// 교수님이 수업이 끝난 뒤(또는 진행 중에 [리포트 보기]로) 학생들이 어디서 많이 놓쳤는지 보는 화면(PRD F8, IA S9).
//   - 맨 위 진한 결론 카드 1장(block-ink, DESIGN 7.9): ‘가장 많이 놓친 구간 · 슬라이드 12 · 7명’.
//   - 전체 놓친 학생 수·질문 수.
//   - 많이 놓친 3구간(P9 — 1분 구간별 놓친 학생 수 상위 3개, 같으면 이른 시각 먼저) ListRow.
//     줄마다 [설명 완료]를 누르면 그 슬라이드를 놓친 학생의 S6에 ‘설명 완료’가 보인다(학우 피드백 FB2).
//   - 공감 많은 질문 ListRow(같으면 최신 먼저 — 임시 동점 규칙, miss_rules.questionsByLikes).
//   - 기록이 3건 미만이면 결론 카드 대신 ‘아직 기록이 적어요’, 있는 기록은 아래에 그대로(P8, S9.too_few).
//   - 질문이 없으면 질문 영역만 ‘남겨진 질문이 없어요’(S9.no_questions).
//   - 기록·질문은 실시간 구독이라 진행 중에 들어오면 숫자가 바로 바뀐다(S9.in_progress).
// 집계 규칙은 화면이 아니라 miss_rules.dart의 순수 함수(bucketize·topBuckets·isTooFew·questionsByLikes)가 한다.
// 상태 목록: SCREEN_STATES.yaml S9.
// 목록 한 줄·카드·빈 상태·스켈레톤은 은재 공통 위젯(lib/widgets — ListRow·InfoCard·EmptyState·AppSkeleton)을 쓴다(DECISIONS W1).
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
import '../widgets/app_badge.dart';
import '../widgets/app_button.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/app_toast.dart';
import '../widgets/empty_state.dart';
import '../widgets/info_card.dart';
import '../widgets/list_row.dart';
import '../widgets/top_header.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.room, this.inProgress = false, this.clock = DateTime.now});

  final ClassRoom room;

  /// 수업 진행 중에 [리포트 보기]로 들어왔는가(S9.in_progress). false면 수업 종료 뒤.
  final bool inProgress;

  /// 지금 시각을 주는 함수(테스트에서 바꿔 끼움). 시각이 틀린 기록을 거르는 데 쓴다.
  final DateTime Function() clock;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  /// 이 수업의 모든 놓친 기록. null이면 아직 처음 값을 받지 못함(S9.loading).
  List<MissRecord>? _misses;

  /// 이 수업의 질문. null이면 아직 처음 값을 받지 못함.
  List<Question>? _questions;

  /// ‘설명 완료’로 표시한 슬라이드들. 수업 정보 구독으로 바뀐다.
  late Set<int> _explained = widget.room.explainedSlides;

  /// 불러오지 못함(S9.error).
  bool _failed = false;

  /// 0.3초가 지나도 처음 값이 없으면 스켈레톤을 보여 준다(DESIGN 7.12).
  bool _showSkeleton = false;
  Timer? _skeletonTimer;

  final List<StreamSubscription<Object?>> _subs = [];

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void dispose() {
    _cancel();
    super.dispose();
  }

  void _cancel() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _skeletonTimer?.cancel();
  }

  /// 실시간 구독 3개: 놓친 기록 전체, 질문 전체, 수업 정보(설명 완료 표시). [다시 시도]도 이 함수를 다시 부른다.
  void _subscribe() {
    _cancel();
    _failed = false;
    _skeletonTimer = Timer(AppMotion.loadingDelay, () {
      if (mounted && (_misses == null || _questions == null)) setState(() => _showSkeleton = true);
    });
    _subs.add(context.read<MissService>().watchMisses(widget.room.id).listen(
          (all) => setState(() => _misses = all),
          onError: (Object _) => _onError(),
        ));
    _subs.add(context.read<QuestionService>().watchQuestions(widget.room.id).listen(
          (all) => setState(() => _questions = all),
          onError: (Object _) => _onError(),
        ));
    // 설명 완료 표시를 못 받아도 리포트는 볼 수 있으니, 화면 전체를 오류로 만들지 않는다.
    _subs.add(context.read<ClassService>().watchClass(widget.room.id).listen(
          (room) => setState(() => _explained = room.explainedSlides),
          onError: (Object _) {},
        ));
  }

  /// [설명 완료] / [완료 취소]. 화면은 구독으로 바로 바뀌고, 서버가 거절할 때만 알린다(Q28 ②).
  void _setExplained(int slide, bool explained) {
    unawaited(context
        .read<ClassService>()
        .setExplained(classId: widget.room.id, slide: slide, explained: explained)
        .catchError((Object _) {
      if (mounted) showAppToast(context, '표시하지 못했어요. 다시 눌러 주세요');
    }));
    if (explained) showAppToast(context, '학생들의 내 기록에 표시했어요');
  }

  void _onError() {
    if (!mounted) return;
    _skeletonTimer?.cancel();
    setState(() => _failed = true);
  }

  @override
  Widget build(BuildContext context) {
    final misses = _misses;
    final questions = _questions;
    return Scaffold(
      appBar: AppBar(backgroundColor: AppColors.blockProfessor),
      body: ListView(
        children: [
          TopHeader(
            blockColor: AppColors.blockProfessor,
            eyebrow: '요약 리포트',
            title: widget.room.title,
            subtitle: widget.inProgress ? '수업 진행 중 · 지금까지의 내용이에요' : '수업이 끝났어요',
          ),
          if (_failed)
            _ErrorState(onRetry: () => setState(_subscribe))
          else if (misses == null || questions == null)
            (_showSkeleton ? const _ReportSkeleton() : const SizedBox.shrink())
          else
            _ReportBody(
              // 폰 시계가 크게 틀린 학생의 기록은 뺀다 — 대시보드(S8)와 같은 기준(REVIEW R5).
              misses: plausibleRecords(misses, classStart: widget.room.createdAt, now: widget.clock()),
              questions: questions,
              explained: _explained,
              onExplain: _setExplained,
            ),
        ],
      ),
    );
  }
}

/// 리포트 본문: 결론 카드(또는 기록 적음) → 전체 숫자 → 많이 놓친 구간 → 공감 많은 질문.
class _ReportBody extends StatelessWidget {
  const _ReportBody({required this.misses, required this.questions, required this.explained, required this.onExplain});

  final List<MissRecord> misses;
  final List<Question> questions;

  /// ‘설명 완료’로 표시한 슬라이드들.
  final Set<int> explained;
  final void Function(int slide, bool explained) onExplain;

  @override
  Widget build(BuildContext context) {
    // 1분 구간별 놓친 학생 수(같은 학생의 같은 구간 재탭은 1명, R1·Q5) → 상위 3구간(P9).
    final top = topBuckets(bucketize(misses));
    final tooFew = isTooFew(misses);
    final students = misses.map((r) => r.studentId).toSet().length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tooFew || top.isEmpty)
          const _TooFewCard()
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(AppLayout.screenPaddingX, AppSpacing.s24, AppLayout.screenPaddingX, 0),
            child: _ConclusionCard(peak: top.first),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppLayout.screenPaddingX, AppSpacing.s12, AppLayout.screenPaddingX, 0),
          child: Row(
            children: [
              Expanded(child: _StatTile(label: '놓친 학생', value: '$students명')),
              const SizedBox(width: AppSpacing.s12),
              Expanded(child: _StatTile(label: '질문', value: '${questions.length}개')),
            ],
          ),
        ),
        // 기록이 적어도 있는 구간은 그대로 보여 준다(S9.too_few). 기록이 하나도 없으면 영역을 숨긴다.
        if (top.isNotEmpty) ...[
          const _SectionTitle('많이 놓친 구간'),
          for (final (i, b) in top.indexed)
            _BucketRow(
              rank: i + 1,
              bucket: b,
              explained: explained.contains(b.topSlide),
              onExplain: (value) => onExplain(b.topSlide, value),
            ),
        ],
        const _SectionTitle('공감 많은 질문'),
        if (questions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppLayout.screenPaddingX),
            child: Text('남겨진 질문이 없어요', style: AppText.body2.copyWith(color: AppColors.inkSecondary)),
          )
        else
          for (final (i, q) in questionsByLikes(questions).indexed) _QuestionRow(rank: i + 1, question: q),
        const SizedBox(height: AppLayout.sectionGap),
      ],
    );
  }
}

/// 진한 결론 카드 1장(DESIGN 7.9 — block-ink 배경 + 흰 글자는 이 카드에만).
class _ConclusionCard extends StatelessWidget {
  const _ConclusionCard({required this.peak});
  final MinuteBucket peak;

  @override
  Widget build(BuildContext context) {
    const white = AppColors.onBlockInk;
    return Semantics(
      container: true,
      label: '가장 많이 놓친 구간, ${hhmm(peak.minute)}, 슬라이드 ${peak.topSlide}, ${peak.students}명',
      excludeSemantics: true,
      // highlighted: 진한 결론 카드(block-ink 바탕·선 없음, DESIGN 7.9).
      child: InfoCard(
        highlighted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('가장 많이 놓친 구간', style: AppText.body2.copyWith(color: white)),
            const SizedBox(height: AppSpacing.s8),
            Text(
              '슬라이드 ${peak.topSlide} · ${peak.students}명',
              style: AppText.tabular(AppText.title1).copyWith(color: white),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(hhmm(peak.minute), style: AppText.tabular(AppText.body2).copyWith(color: white)),
          ],
        ),
      ),
    );
  }
}

/// 기록이 3건 미만일 때 결론 카드 자리(P8, S9.too_few). 결론을 내기엔 적다는 빈 상태.
class _TooFewCard extends StatelessWidget {
  const _TooFewCard();

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.bar_chart,
      title: '아직 기록이 적어요',
      message: '학생들이 더 기록하면 많이 놓친 구간을 보여 드릴게요',
    );
  }
}

/// 전체 숫자 한 칸: caption 이름 + title2 고정폭 숫자.
class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label $value',
      excludeSemantics: true,
      child: InfoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.caption.copyWith(color: AppColors.inkSecondary)),
            const SizedBox(height: AppSpacing.s4),
            Text(value, style: AppText.tabular(AppText.title2).copyWith(color: AppColors.ink)),
          ],
        ),
      ),
    );
  }
}

/// 영역 제목(‘많이 놓친 구간’, ‘공감 많은 질문’).
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppLayout.screenPaddingX, AppLayout.sectionGap, AppLayout.screenPaddingX, AppSpacing.s8),
      child: Semantics(header: true, child: Text(text, style: AppText.title3.copyWith(color: AppColors.ink))),
    );
  }
}

/// 왼쪽 40×40 칸의 순위 숫자(DESIGN 7.6 ‘아이콘/숫자’).
Widget _rank(int rank) => Text('$rank', style: AppText.tabular(AppText.body1Strong).copyWith(color: AppColors.ink));

/// 많이 놓친 구간 한 줄: 순위 · ‘슬라이드 12’ + ‘09:23’ · 오른쪽 ‘7명’과 [설명 완료] 버튼.
/// 표시하면 시각 옆에 ‘설명 완료’ 배지가 붙고 버튼은 [완료 취소]로 바뀐다.
class _BucketRow extends StatelessWidget {
  const _BucketRow({required this.rank, required this.bucket, required this.explained, required this.onExplain});
  final int rank;
  final MinuteBucket bucket;
  final bool explained;
  final ValueChanged<bool> onExplain;

  @override
  Widget build(BuildContext context) {
    return ListRow(
      leadingColor: AppColors.blockProfessor,
      leading: _rank(rank),
      title: '슬라이드 ${bucket.topSlide}',
      subtitle: hhmm(bucket.minute),
      badge: explained ? const AppBadge(label: '설명 완료') : null,
      // Wrap: 글씨를 키워 한 줄에 안 들어가면 버튼이 아래로 내려간다(N6).
      trailing: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.s12,
        children: [
          Text(
            '${bucket.students}명',
            style: AppText.tabular(AppText.body1Strong).copyWith(color: AppColors.ink),
          ),
          // IntrinsicWidth: AppButton이 남는 너비만큼 늘어나지 않게(S6 [메모 추가]와 같은 이유).
          IntrinsicWidth(
            child: AppButton(
              label: explained ? '완료 취소' : '설명 완료',
              size: AppButtonSize.small,
              variant: AppButtonVariant.weak,
              onPressed: () => onExplain(!explained),
            ),
          ),
        ],
      ),
    );
  }
}

/// 공감 많은 질문 한 줄: 순위 · 질문 내용 + 시각 · 오른쪽 ‘공감 N’. 작성자는 보이지 않음(N1).
class _QuestionRow extends StatelessWidget {
  const _QuestionRow({required this.rank, required this.question});
  final int rank;
  final Question question;

  @override
  Widget build(BuildContext context) {
    return ListRow(
      leadingColor: AppColors.blockProfessor,
      leading: _rank(rank),
      title: question.text,
      subtitle: hhmm(question.createdAt),
      trailing: Text(
        '공감 ${question.likeCount}',
        style: AppText.tabular(AppText.body2).copyWith(color: AppColors.inkSecondary, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// 불러오는 중(S9.loading): 결론 카드 1장 + 목록 줄 3개 모양.
class _ReportSkeleton extends StatelessWidget {
  const _ReportSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: AppSpacing.s24),
      child: Column(
        children: [
          AppSkeleton(shape: AppSkeletonShape.card, count: 1),
          AppSkeleton(shape: AppSkeletonShape.listRow),
        ],
      ),
    );
  }
}

/// 불러오지 못했을 때(S9.error).
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppLayout.screenPaddingX),
      child: Column(
        children: [
          Text('리포트를 불러오지 못했어요', style: AppText.body1.copyWith(color: AppColors.ink)),
          const SizedBox(height: AppSpacing.s16),
          AppButton(label: '다시 시도', size: AppButtonSize.medium, variant: AppButtonVariant.weak, onPressed: onRetry),
        ],
      ),
    );
  }
}
