// ─────────────────────────────────────────────────────────────
// my_misses_screen.dart — S6 놓친 순간 목록 (담당: 최윤수)
//
// 이 수업에서 내가 ‘놓쳤어요’를 누른 기록을 수업 흐름 순서로 보여 주는 복습 화면(PRD F6, R2).
//   - 학생 수업 틀(in_class_screen.dart)의 ‘내 기록’ 탭 안에 들어간다 — 그래서 Scaffold 없이 본문만 그린다.
//   - 시각 순(오래된 것 먼저, P3). 줄마다 ‘슬라이드 12’ + ‘09:23 · 메모 있음’ 또는 [메모 추가].
//   - 아직 서버에 못 보낸 기록은 ‘보내는 중’ 배지(S6.success).
//   - 줄을 누르면 메모 시트(memo_sheet.dart): 메모 저장·슬라이드 번호 고치기(S6.memo_editing, A1·A2).
//   - 메모는 나만 읽는다(users/{uid}/notes, PRD Q6). 저장은 기다리지 않는다(ARCHITECTURE 6.2).
// 상태 목록: SCREEN_STATES.yaml S6. [질문 남기기](D5)는 S7 작업(다음 PR)에서 붙인다.
//
// TEMP(은재 위젯): 목록 한 줄(ListRow 7.6), 배지(Badge 7.7), 빈 상태·스켈레톤(7.12)은 은재 담당 공통 위젯인데
//   아직 없어서 이 파일 안에 임시 위젯으로 만들었다(2026-12-06 사용자 결정). 은재 위젯이 생기면 바꿔 끼운다.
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
import '../widgets/app_toast.dart';
import '../widgets/memo_sheet.dart';
import '../widgets/top_header.dart';

class MyMissesScreen extends StatefulWidget {
  const MyMissesScreen({super.key, required this.room, required this.studentId, this.online = true});

  final ClassRoom room;
  final String studentId;

  /// 서버와 연결돼 있는가(틀이 watchOnline으로 받아 넘겨 줌). 저장 토스트 문구를 고를 때 쓴다(S6.memo_saved).
  final bool online;

  @override
  State<MyMissesScreen> createState() => _MyMissesScreenState();
}

class _MyMissesScreenState extends State<MyMissesScreen> {
  /// 내 기록(시각 순). null이면 아직 처음 값을 받지 못함(S6.loading).
  List<MissRecord>? _mine;

  /// 내 메모. 키는 missId(A1).
  Map<String, Note> _notes = const {};

  /// 목록을 불러오지 못함(S6.error).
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

  /// 실시간 구독 2개: 이 수업의 기록(내 것만 고름)과 내 메모. [다시 시도]도 이 함수를 다시 부른다.
  void _subscribe() {
    _cancel();
    _failed = false;
    _skeletonTimer = Timer(AppMotion.loadingDelay, () {
      if (mounted && _mine == null) setState(() => _showSkeleton = true);
    });
    final misses = context.read<MissService>();
    _subs.add(misses.watchMisses(widget.room.id).listen(
          (all) => setState(() {
            // 내 기록만(ARCHITECTURE 4.1), 오래된 것 먼저(P3).
            _mine = all.where((r) => r.studentId == widget.studentId).toList()
              ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
          }),
          onError: (Object _) => _onError(),
        ));
    _subs.add(misses.watchNotes(uid: widget.studentId, classId: widget.room.id).listen(
          (notes) => setState(() => _notes = notes),
          onError: (Object _) => _onError(),
        ));
  }

  void _onError() {
    if (!mounted) return;
    _skeletonTimer?.cancel();
    setState(() => _failed = true);
  }

  /// 메모 시트를 연다(S6.memo_editing). 저장되면 토스트(S6.memo_saved).
  Future<void> _openMemo(MissRecord record) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true, // 키보드가 올라와도 시트가 가려지지 않게
      builder: (_) => MemoSheet(
        record: record,
        memo: _notes[record.id]?.memo ?? '',
        onSave: ({required memo, required slide}) => _save(record, memo: memo, slide: slide),
      ),
    );
    if (saved != true || !mounted) return;
    // 끊겨 있으면 기기에 먼저 저장되고, 연결되면 보내진다(G1).
    showAppToast(context, widget.online ? '메모를 저장했어요' : '연결되면 저장돼요');
  }

  /// 바뀐 것만 보낸다. 서버 응답은 기다리지 않고(Q28 ②), 서버가 나중에 거절할 때만 토스트로 알린다.
  /// 입력이 범위 밖이면 저장소가 그 자리에서 ArgumentError를 던지고, 시트가 받아서 오류로 보여 준다.
  void _save(MissRecord record, {required String memo, required int slide}) {
    final misses = context.read<MissService>();
    final before = _notes[record.id]?.memo ?? '';
    final writes = <Future<void>>[
      if (memo.trim() != before)
        misses.saveMemo(uid: widget.studentId, classId: widget.room.id, missId: record.id, memo: memo),
      if (slide != record.slide) misses.updateMissSlide(classId: widget.room.id, missId: record.id, slide: slide),
    ];
    for (final w in writes) {
      unawaited(w.catchError((Object _) {
        if (mounted) showAppToast(context, '저장하지 못했어요. 다시 시도해 주세요');
      }));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mine = _mine;
    return ListView(
      children: [
        TopHeader(
          blockColor: AppColors.blockStudent,
          eyebrow: '내 기록',
          title: '내가 놓친 순간',
          subtitle: mine == null || mine.isEmpty ? widget.room.title : '${widget.room.title} · ${mine.length}개',
        ),
        if (_failed)
          _ErrorState(onRetry: () => setState(_subscribe))
        else if (mine == null)
          (_showSkeleton ? const _SkeletonTemp() : const SizedBox.shrink())
        else if (mine.isEmpty)
          const _EmptyTemp(
            title: '아직 놓친 순간이 없어요',
            message: '수업 중에 놓치면 버튼을 눌러 보세요',
          )
        else
          for (final r in mine)
            _MomentRow(record: r, hasMemo: (_notes[r.id]?.memo ?? '').isNotEmpty, onTap: () => _openMemo(r)),
      ],
    );
  }
}

/// 놓친 순간 한 줄(ListRow 모양, DESIGN 7.6).
class _MomentRow extends StatelessWidget {
  const _MomentRow({required this.record, required this.hasMemo, required this.onTap});

  final MissRecord record;
  final bool hasMemo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _ListRowTemp(
      leading: Text(
        '${record.slide}',
        style: AppText.tabular(AppText.body1Strong).copyWith(color: AppColors.ink),
      ),
      title: '슬라이드 ${record.slide}',
      subtitle: hasMemo ? '${hhmm(record.createdAt)} · 메모 있음' : hhmm(record.createdAt),
      badge: record.pending ? '보내는 중' : null,
      // 메모가 없으면 [메모 추가](small weak), 있으면 화살표 — 줄 어디를 눌러도 메모 시트가 열린다.
      trailing: hasMemo
          ? const Icon(Icons.chevron_right, color: AppColors.inkSecondary)
          : AppButton(
              label: '메모 추가',
              size: AppButtonSize.small,
              variant: AppButtonVariant.weak,
              onPressed: onTap,
            ),
      onTap: onTap,
    );
  }
}

/// 목록을 불러오지 못했을 때(S6.error).
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppLayout.screenPaddingX),
      child: Column(
        children: [
          Text('기록을 불러오지 못했어요', style: AppText.body1.copyWith(color: AppColors.ink)),
          const SizedBox(height: AppSpacing.s16),
          AppButton(label: '다시 시도', size: AppButtonSize.medium, variant: AppButtonVariant.weak, onPressed: onRetry),
        ],
      ),
    );
  }
}

/// TEMP(은재 위젯): 목록 한 줄(DESIGN 7.6). 은재 `ListRow`가 생기면 바꿈.
/// 왼쪽 40×40 · 가운데 body1-strong + caption · 오른쪽. 위아래 16, 좌우 24.
/// 구분선은 가운데 글자 시작점부터(들여쓴 1px), 누르면 배경이 surface-muted.
class _ListRowTemp extends StatelessWidget {
  const _ListRowTemp({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
    this.badge,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    const textStart = AppLayout.screenPaddingX + AppSize.listLeading + AppSpacing.s16;
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        highlightColor: AppColors.surfaceMuted,
        splashColor: Colors.transparent,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.screenPaddingX,
                vertical: AppLayout.listRowPaddingY,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSize.listLeading,
                    height: AppSize.listLeading,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.blockStudent,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: leading,
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: AppText.body1Strong.copyWith(color: AppColors.ink)),
                        const SizedBox(height: AppSpacing.s4),
                        Wrap(
                          spacing: AppSpacing.s8,
                          runSpacing: AppSpacing.s4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(subtitle, style: AppText.tabular(AppText.caption).copyWith(color: AppColors.inkSecondary)),
                            if (badge != null) _BadgeTemp(label: badge!),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  trailing,
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(left: textStart),
              child: Divider(height: AppSize.borderThin, thickness: AppSize.borderThin, color: AppColors.hairline),
            ),
          ],
        ),
      ),
    );
  }
}

/// TEMP(은재 위젯): 배지 small weak(DESIGN 7.7) — 높이 24, 좌우 8, 모서리 8, caption 600. 누를 수 없음.
/// ‘보내는 중’은 상태 표시라 회색(surface-muted + ink-secondary). 은재 `Badge`가 생기면 바꿈.
class _BadgeTemp extends StatelessWidget {
  const _BadgeTemp({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.badgeHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Text(label, style: AppText.caption.copyWith(color: AppColors.inkSecondary, fontWeight: FontWeight.w600)),
    );
  }
}

/// TEMP(은재 위젯): 빈 상태(DESIGN 7.12) — block-neutral 원 120 + 아이콘 + title3 + body2. 은재 위젯이 생기면 바꿈.
class _EmptyTemp extends StatelessWidget {
  const _EmptyTemp({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.screenPaddingX, vertical: AppLayout.sectionGap),
      child: Column(
        children: [
          Container(
            width: AppSize.emptyStateCircle,
            height: AppSize.emptyStateCircle,
            decoration: const BoxDecoration(color: AppColors.blockNeutral, shape: BoxShape.circle),
            child: const Icon(Icons.bookmark_border, size: AppSpacing.s48, color: AppColors.inkSecondary),
          ),
          const SizedBox(height: AppSpacing.s20),
          Text(title, style: AppText.title3.copyWith(color: AppColors.ink), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.s8),
          Text(message, style: AppText.body2.copyWith(color: AppColors.inkSecondary), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// TEMP(은재 위젯): 목록 모양 스켈레톤(DESIGN 7.12, S6.loading) — surface-muted 줄 3개. 은재 위젯이 생기면 바꿈.
class _SkeletonTemp extends StatelessWidget {
  const _SkeletonTemp();

  /// 스켈레톤 줄 수.
  static const int _rows = 3;

  @override
  Widget build(BuildContext context) {
    Widget bar(double width) => Container(
          width: width,
          height: AppSpacing.s12,
          decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.sm)),
        );
    return Semantics(
      label: '불러오는 중',
      child: Column(
        children: [
          for (var i = 0; i < _rows; i++)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppLayout.screenPaddingX,
                vertical: AppLayout.listRowPaddingY,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSize.listLeading,
                    height: AppSize.listLeading,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(AppSpacing.s48 * 2),
                      const SizedBox(height: AppSpacing.s8),
                      bar(AppSpacing.s48),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
