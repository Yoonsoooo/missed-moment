// ─────────────────────────────────────────────────────────────
// in_class_screen.dart — 학생 수업 틀 + S5 수업 중 화면 (담당: 최윤수)
//
// 학생이 수업에 들어오면(S2) 이 화면이 열린다. 아래 탭 3개로 S5·S6·S7을 오간다(IA D1, DESIGN 7.13).
//   - 틀이 하는 일: 수업 정보 구독(슬라이드·상태), 끊김 띠(G1), 뒤로 가기 확인(S5.leave_confirm), 탭 바.
//     S2(은재 담당)가 이미 InClassScreen을 열고 있어서, 입구 이름을 바꾸지 않고 틀을 이 파일에 둔다.
//   - 탭 화면은 IndexedStack으로 겹쳐 두어 탭을 바꿔도 상태(쿨다운·스크롤)가 유지된다.
//   - 수업이 끝나면 ‘수업 중’ 탭이 사라지고 2개만 남는다(S5.class_ended).
//
// S5(이 파일의 _MissTab): 학생이 ‘놓쳤어요’를 누르는 화면(PRD F4).
//   - 누르면 햅틱 한 번 + 시각·현재 슬라이드로 기록(R2) → 30초 잠김(R1, kMissCooldown).
//   - 누른 뒤 10초 동안 [방금 기록 취소] — 잘못 눌렀을 때 바로 지운다(학우 피드백 FB3, kMissUndoWindow).
//   - 버튼 아래 인원 문구는 P5 규칙(miss_rules.dart countMessage).
//   - 끊긴 채 누른 기록이 남아 있으면 인원 문구 대신 ‘연결되면 보낼게요’(S5.offline_queued, REVIEW R8).
//   - 실시간 구독이 실패하면 머리 아래에 안내와 [다시 시도], 버튼은 계속 누를 수 있다(S5.error, REVIEW R7).
//   - 교수님이 슬라이드를 넘기면 머리의 슬라이드 번호가 실시간으로 바뀐다(R3, watchClass).
// S6은 my_misses_screen.dart, S7은 question_board_screen.dart.
//
// 하단 탭 바는 은재 공통 위젯 ClassTabBar(DESIGN 7.13)를 쓴다. 어떤 탭을 보여 주고 무엇이 선택됐는지는 이 화면이 정한다.
// ─────────────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../widgets/class_tab_bar.dart';
import '../widgets/confirm_sheet.dart';
import '../widgets/miss_button.dart';
import '../widgets/offline_banner.dart';
import '../widgets/question_sheet.dart';
import '../widgets/top_header.dart';
import 'my_misses_screen.dart';
import 'question_board_screen.dart';

/// 학생 수업 안의 탭 3개(DESIGN 7.13).
enum StudentTab { inClass, myMoments, questions }

class InClassScreen extends StatefulWidget {
  const InClassScreen({
    super.key,
    required this.initialRoom,
    required this.studentId,
    this.initialTab = StudentTab.inClass,
    this.clock = DateTime.now,
  });

  /// S2(또는 S4)에서 받은 수업. 이후 값은 watchClass로 계속 갱신된다.
  final ClassRoom initialRoom;
  final String studentId;

  /// 처음 보여 줄 탭. S4에서 끝난 수업을 열면 ‘수업 중’ 탭이 없으니 S6(내 기록)부터(IA D4).
  final StudentTab initialTab;

  /// 지금 시각을 주는 함수. 테스트에서 시간을 고정하려고 바꿔 끼울 수 있게 했다.
  final DateTime Function() clock;

  @override
  State<InClassScreen> createState() => _InClassScreenState();
}

class _InClassScreenState extends State<InClassScreen> {
  late ClassRoom _room = widget.initialRoom;
  late StudentTab _tab = widget.initialTab;

  /// 서버와 연결돼 있는가(watchOnline). 끊김 띠는 [kOfflineGrace]만큼 이어질 때만 띄운다(S8과 같은 규칙).
  bool _online = true;
  bool _showOffline = false;
  Timer? _offlineTimer;

  /// 수업 정보 구독이 실패함(S5.error).
  bool _failed = false;

  final List<StreamSubscription<Object?>> _subs = [];

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  /// 수업 정보·서버 연결 실시간 구독. Firestore 구독은 한 번 실패하면 끝나므로, [다시 시도]는 처음부터 다시 구독한다.
  void _subscribe() {
    for (final s in _subs) {
      s.cancel();
    }
    _failed = false;
    final classes = context.read<ClassService>();
    _subs
      ..clear()
      ..add(classes.watchClass(_room.id).listen((r) => setState(() => _room = r), onError: _onError))
      ..add(classes.watchOnline(_room.id).listen(_onOnline, onError: _onError));
  }

  void _onError(Object _) => setState(() => _failed = true);

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _offlineTimer?.cancel();
    super.dispose();
  }

  void _onOnline(bool online) {
    _offlineTimer?.cancel();
    setState(() {
      _online = online;
      if (online) _showOffline = false;
    });
    if (!online) {
      _offlineTimer = Timer(kOfflineGrace, () {
        if (mounted && !_online) setState(() => _showOffline = true);
      });
    }
  }

  void _select(StudentTab tab) => setState(() => _tab = tab);

  /// 뒤로 가기 → 확인 바텀시트(S5.leave_confirm) → 이전 화면. 기록은 그대로 남는다(USER_FLOW 4장).
  /// S2에서 왔으면 S2가 이 화면으로 교체됐으므로 S1, S4에서 왔으면 S4로 돌아간다.
  Future<void> _confirmLeave() async {
    final leave = await showModalBottomSheet<bool>(
      context: context,
      builder: (_) => const ConfirmSheet(
        title: '수업에서 나갈까요?',
        message: '기록은 그대로 남아요',
        cancelLabel: '계속 있기',
        confirmLabel: '나가기',
      ),
    );
    if (leave != true || !mounted) return;
    Navigator.of(context).pop();
  }

  /// 탭별 하단 CTA(xlarge, DESIGN 8장). S5는 없음(버튼이 곧 CTA).
  /// 끝난 수업이면 새 질문을 남길 수 없다 — S7은 안내 문구, S6은 버튼을 숨긴다(S7.class_ended).
  Widget? _bottomCta(bool ended) {
    final Widget? child = switch (_tab) {
      StudentTab.inClass => null,
      StudentTab.myMoments => ended ? null : _askButton('질문 남기기'),
      StudentTab.questions => ended
          ? Text(
              '수업이 끝나 새 질문은 남길 수 없어요',
              style: AppText.body2.copyWith(color: AppColors.inkSecondary),
              textAlign: TextAlign.center,
            )
          : _askButton('질문 쓰기'),
    };
    if (child == null) return null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.bottomCtaMargin,
        AppSpacing.s8,
        AppLayout.bottomCtaMargin,
        AppLayout.bottomCtaMargin,
      ),
      child: child,
    );
  }

  /// S6 [질문 남기기]와 S7 [질문 쓰기]는 같은 질문 시트를 연다(IA D5).
  Widget _askButton(String label) => AppButton(
        label: label,
        size: AppButtonSize.xlarge,
        expand: true,
        onPressed: () => openQuestionSheet(context, classId: _room.id, authorId: widget.studentId),
      );

  @override
  Widget build(BuildContext context) {
    final ended = _room.status == ClassStatus.ended;
    // 수업이 끝나면 ‘수업 중’ 탭을 뺀다. 지금 S5를 보고 있었다면 S5는 그대로 두고(‘수업이 끝났어요’ + [내 기록 보기]),
    // 탭 바에서는 아무 탭도 선택되지 않은 채로 보인다(S5.class_ended).
    final tabs = [
      if (!ended) StudentTab.inClass,
      StudentTab.myMoments,
      StudentTab.questions,
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        // S5·S6은 학생 블록 색, S7은 블록 없음(DESIGN 8장).
        appBar: AppBar(backgroundColor: _tab == StudentTab.questions ? null : AppColors.blockStudent),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OfflineBanner(visible: _showOffline),
            Expanded(
              child: IndexedStack(
                index: _tab.index,
                children: [
                  _MissTab(
                    room: _room,
                    studentId: widget.studentId,
                    clock: widget.clock,
                    offline: _showOffline,
                    roomFailed: _failed,
                    onRetryRoom: () => setState(_subscribe),
                    onShowMyMoments: () => _select(StudentTab.myMoments),
                  ),
                  MyMissesScreen(room: _room, studentId: widget.studentId, online: _online),
                  QuestionBoardScreen(room: _room, studentId: widget.studentId),
                ],
              ),
            ),
          ],
        ),
        // 탭 바 바로 위에 탭별 하단 CTA(S6 [질문 남기기], S7 [질문 쓰기]). bottomNavigationBar 안에 두어야
        // 토스트가 CTA를 가리지 않고 그 위에 뜬다(DESIGN 7.10 ‘하단 CTA 위 16’).
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?_bottomCta(ended),
            ClassTabBar(
              items: [
                for (final tab in tabs)
                  ClassTabItem(
                    label: _tabLabel(tab),
                    icon: _tabIcon(tab),
                    selected: tab == _tab,
                    onTap: () => _select(tab),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// S5 수업 중 탭: 가운데 [놓쳤어요] + 아래 인원 문구.
class _MissTab extends StatefulWidget {
  const _MissTab({
    required this.room,
    required this.studentId,
    required this.clock,
    required this.offline,
    required this.roomFailed,
    required this.onRetryRoom,
    required this.onShowMyMoments,
  });

  final ClassRoom room;
  final String studentId;
  final DateTime Function() clock;

  /// 끊김 띠가 떠 있는가. 띠와 문구가 함께 나오고 함께 사라지게 같은 값을 쓴다.
  final bool offline;

  /// 틀의 수업 정보 구독이 실패했는가와, 그 구독을 다시 시작하는 함수(S5.error).
  final bool roomFailed;
  final VoidCallback onRetryRoom;

  /// 수업이 끝났을 때 [내 기록 보기]를 누르면 S6 탭으로.
  final VoidCallback onShowMyMoments;

  @override
  State<_MissTab> createState() => _MissTabState();
}

class _MissTabState extends State<_MissTab> {
  /// 남은 초·분 구간이 바뀌는 걸 화면에 반영하려고 1초마다 다시 그린다.
  static const Duration _tick = Duration(seconds: 1);

  List<MissRecord> _records = const [];

  /// 기록 구독이 실패함(S5.error).
  bool _failed = false;

  /// 이 시각까지 버튼이 잠긴다(R1). null이면 잠기지 않음.
  DateTime? _cooldownUntil;

  /// 방금 남긴 기록. 이 기록을 누른 지 [kMissUndoWindow]가 지나기 전까지 [방금 기록 취소]를 보여 준다.
  MissRecord? _undoable;

  StreamSubscription<List<MissRecord>>? _sub;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _subscribe();
    _ticker = Timer.periodic(_tick, (_) => setState(() {}));
  }

  /// 이 수업의 모든 기록을 실시간으로 받는다(인원 문구용). 화면이 사라지면 dispose에서 끊는다.
  void _subscribe() {
    _sub?.cancel();
    _failed = false;
    _sub = context.read<MissService>().watchMisses(widget.room.id).listen(
          (list) => setState(() => _records = list),
          onError: (Object _) => setState(() => _failed = true),
        );
  }

  /// [다시 시도]: 실패한 구독만 다시 시작한다.
  void _retry() {
    if (widget.roomFailed) widget.onRetryRoom();
    if (_failed) setState(_subscribe);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _press() async {
    final now = widget.clock();
    HapticFeedback.mediumImpact(); // 햅틱 한 번(N2 — 소리·진동 패턴 없음)
    // 저장 응답을 기다리지 않고 바로 잠근다 — 연타로 두 번 저장되는 것을 막는다(R1).
    setState(() {
      _cooldownUntil = now.add(kMissCooldown);
      _undoable = null;
    });
    try {
      final result = await context.read<MissService>().recordMiss(
            classId: widget.room.id,
            studentId: widget.studentId,
            slide: widget.room.currentSlide, // 교수님이 넘긴 현재 슬라이드(R3)
            at: now,
          );
      // 서버 응답은 기다리지 않는다(ARCHITECTURE 6.2, Q28 ②) — 끊겨 있어도 바로 ‘기록됨’.
      // 서버가 나중에 거절했을 때만 알려 준다(거절된 기록은 저장소가 목록에서 되돌린다).
      unawaited(result.sent.catchError(_recordFailed));
      if (mounted) setState(() => _undoable = result.record);
    } catch (e) {
      _recordFailed(e);
    }
  }

  void _recordFailed(Object error) {
    if (!mounted) return;
    // 끊긴 동안 누른 기록이 수업이 끝난 뒤에 닿아 거절됨(REVIEW R4). 다시 누를 수 없으니 끝났다고만 알린다.
    if (error is ClassEndedException) {
      setState(() => _undoable = null);
      showAppToast(context, '수업이 끝나서 저장하지 못했어요');
      return;
    }
    // 저장 실패면 잠금을 풀어 다시 누를 수 있게
    setState(() {
      _cooldownUntil = null;
      _undoable = null;
    });
    showAppToast(context, '기록하지 못했어요. 다시 눌러 주세요');
  }

  /// [방금 기록 취소]: 기록을 지우고 버튼 잠금도 푼다. 서버 응답은 기다리지 않고(Q28 ②), 거절될 때만 알린다.
  void _undo(MissRecord record) {
    setState(() {
      _cooldownUntil = null;
      _undoable = null;
    });
    showAppToast(context, '기록을 취소했어요');
    unawaited(context.read<MissService>().cancelMiss(classId: widget.room.id, missId: record.id).catchError((Object _) {
      if (mounted) showAppToast(context, '기록을 취소하지 못했어요');
    }));
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final now = widget.clock();
    final minute = minuteOf(now);
    final left = _cooldownUntil?.difference(now) ?? Duration.zero;
    final inCooldown = left > Duration.zero;
    final ended = room.status == ClassStatus.ended;

    final state = ended
        ? MissButtonState.ended
        : (inCooldown ? MissButtonState.cooldown : MissButtonState.ready);
    // 남은 초는 올림(29.2초 → 30초). 0초가 보이는 순간 없이 바로 ready로 돌아간다.
    final secondsLeft = (left.inMilliseconds / 1000).ceil();

    // P5: 이번 1분 구간에 내가 눌렀을 때만 인원 문구를 보여 준다. 끝난 수업에서는 보이지 않는다.
    final iPressed = _records.any((r) => r.studentId == widget.studentId && minuteOf(r.createdAt) == minute);
    final studentsNow = studentsInMinute(_records, minute);
    // 끊긴 동안 눌러 아직 못 보낸 내 기록이 있으면 인원 대신 이 문구(S5.offline_queued) — 사라진 줄 알고 걱정하지 않게.
    final queued = widget.offline && _records.any((r) => r.studentId == widget.studentId && r.pending);
    final message = ended
        ? null
        : queued
            ? '연결되면 보낼게요'
            : countMessage(studentsNow: studentsNow, iPressedThisMinute: iPressed);

    // 취소할 수 있는 기록: 수업 중이고, 누른 지 10초가 안 됐을 때만.
    final undoable = _undoable;
    final canUndo = !ended && undoable != null && now.isBefore(undoable.createdAt.add(kMissUndoWindow));

    final semantics = switch (state) {
      MissButtonState.cooldown => '기록됨, $secondsLeft초 후 다시 누를 수 있어요',
      MissButtonState.ended => '수업이 끝났어요',
      MissButtonState.ready => message == null ? '놓쳤어요' : '놓쳤어요. $message',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 얇은 머리: 수업명 + 슬라이드 번호만(DESIGN 8장).
        TopHeader(
          compact: true,
          blockColor: AppColors.blockStudent,
          eyebrow: '학생 모드',
          title: '${room.title} · 슬라이드 ${room.currentSlide}',
        ),
        // 끝난 수업에서는 더 받을 실시간 정보가 없으니 알리지 않는다.
        if (!ended && (widget.roomFailed || _failed)) _RealtimeError(onRetry: _retry),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppLayout.screenPaddingX),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MissButton(
                    state: state,
                    onPressed: _press,
                    cooldownLeft: inCooldown ? left.inMilliseconds / kMissCooldown.inMilliseconds : 0,
                    secondsLeft: secondsLeft,
                    semanticsLabel: semantics,
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  // 숫자가 바뀌면 부드럽게 바뀐다(DESIGN 7.2). 동작 줄이기면 바로 바뀐다.
                  AnimatedSwitcher(
                    duration: MediaQuery.of(context).disableAnimations ? Duration.zero : AppMotion.countChange,
                    child: _CountMessage(
                      key: ValueKey(message),
                      message: message,
                      bigNumber: !queued && studentsNow >= 2 ? studentsNow : null,
                    ),
                  ),
                  // 버튼이 나타나고 사라질 때 [놓쳤어요]가 위아래로 움직이지 않게 자리를 늘 비워 둔다.
                  if (!ended)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: AppSize.minTouchTarget),
                      child: canUndo
                          ? TextButton(
                              onPressed: () => _undo(undoable),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.inkSecondary,
                                minimumSize: const Size.square(AppSize.minTouchTarget),
                              ),
                              child: const Text('방금 기록 취소'),
                            )
                          : null,
                    ),
                  // S5.class_ended: 버튼 자리에 ‘수업이 끝났어요’(MissButton) + [내 기록 보기].
                  if (ended) ...[
                    const SizedBox(height: AppSpacing.s16),
                    AppButton(
                      label: '내 기록 보기',
                      size: AppButtonSize.medium,
                      variant: AppButtonVariant.weak,
                      onPressed: widget.onShowMyMoments,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 실시간 구독이 실패했을 때 머리 아래 안내 한 줄(S5.error). 가운데 [놓쳤어요]는 그대로 누를 수 있다.
class _RealtimeError extends StatelessWidget {
  const _RealtimeError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.screenPaddingX, vertical: AppSpacing.s12),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text('실시간 정보를 불러오지 못했어요', style: AppText.body2.copyWith(color: AppColors.ink)),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          AppButton(label: '다시 시도', size: AppButtonSize.medium, variant: AppButtonVariant.weak, onPressed: onRetry),
        ],
      ),
    );
  }
}

/// 버튼 아래 문구(P5). 2명 이상이면 숫자만 display 크기(DESIGN 7.2).
class _CountMessage extends StatelessWidget {
  const _CountMessage({super.key, required this.message, required this.bigNumber});
  final String? message;

  /// 크게 보여 줄 인원. null이면 문구만 보여 준다.
  final int? bigNumber;

  @override
  Widget build(BuildContext context) {
    final m = message;
    if (m == null) return const SizedBox.shrink();
    final base = AppText.body1.copyWith(color: AppColors.ink);
    if (bigNumber == null) return Text(m, style: base, textAlign: TextAlign.center);
    return Text.rich(
      TextSpan(style: base, children: [
        const TextSpan(text: '지금 '),
        TextSpan(text: '$bigNumber', style: AppText.tabular(AppText.display).copyWith(color: AppColors.ink)),
        const TextSpan(text: '명이 함께 놓쳤어요'),
      ]),
      semanticsLabel: m,
      textAlign: TextAlign.center,
    );
  }
}

/// 탭 이름(DESIGN 7.13).
String _tabLabel(StudentTab tab) => switch (tab) {
      StudentTab.inClass => '수업 중',
      StudentTab.myMoments => '내 기록',
      StudentTab.questions => '질문',
    };

/// 탭 아이콘(DESIGN 7.13).
IconData _tabIcon(StudentTab tab) => switch (tab) {
      StudentTab.inClass => Icons.touch_app_outlined,
      StudentTab.myMoments => Icons.bookmark_border,
      StudentTab.questions => Icons.forum_outlined,
    };
