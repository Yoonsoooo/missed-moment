// ─────────────────────────────────────────────────────────────
// in_class_screen.dart — S5 수업 중 화면 (담당: 최윤수)
//
// 학생이 ‘놓쳤어요’를 누르는 화면(PRD F4).
//   - 누르면 햅틱 한 번 + 시각·현재 슬라이드로 기록(R2) → 30초 잠김(R1, kMissCooldown).
//   - 버튼 아래 인원 문구는 P5 규칙(miss_rules.dart countMessage).
//   - 교수님이 슬라이드를 넘기면 머리의 슬라이드 번호가 실시간으로 바뀐다(R3, watchClass).
// Vertical Slice 범위: S5.ready·recorded·cooldown. 하단 탭(D1)·오프라인 대기·나가기 확인은 단계 9.
// ─────────────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/miss_rules.dart';
import '../services/models.dart';
import '../services/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_effects.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/app_toast.dart';
import '../widgets/miss_button.dart';
import '../widgets/top_header.dart';

class InClassScreen extends StatefulWidget {
  const InClassScreen({super.key, required this.initialRoom, required this.studentId, this.clock = DateTime.now});

  /// S2에서 받은 수업. 이후 값은 watchClass로 계속 갱신된다.
  final ClassRoom initialRoom;
  final String studentId;

  /// 지금 시각을 주는 함수. 테스트에서 시간을 고정하려고 바꿔 끼울 수 있게 했다.
  final DateTime Function() clock;

  @override
  State<InClassScreen> createState() => _InClassScreenState();
}

class _InClassScreenState extends State<InClassScreen> {
  /// 남은 초·분 구간이 바뀌는 걸 화면에 반영하려고 1초마다 다시 그린다.
  static const Duration _tick = Duration(seconds: 1);

  late ClassRoom _room = widget.initialRoom;
  List<MissRecord> _records = const [];

  /// 이 시각까지 버튼이 잠긴다(R1). null이면 잠기지 않음.
  DateTime? _cooldownUntil;

  final List<StreamSubscription<Object?>> _subs = [];
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    final classes = context.read<ClassService>();
    final misses = context.read<MissService>();
    // 실시간 구독: 수업(슬라이드·상태)과 이 수업의 모든 기록. 화면이 사라지면 dispose에서 끊는다.
    _subs.add(classes.watchClass(_room.id).listen((r) => setState(() => _room = r)));
    _subs.add(misses.watchMisses(_room.id).listen((list) => setState(() => _records = list)));
    _ticker = Timer.periodic(_tick, (_) => setState(() {}));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _press() async {
    final now = widget.clock();
    HapticFeedback.mediumImpact(); // 햅틱 한 번(N2 — 소리·진동 패턴 없음)
    // 저장 응답을 기다리지 않고 바로 잠근다 — 연타로 두 번 저장되는 것을 막는다(R1).
    setState(() => _cooldownUntil = now.add(kMissCooldown));
    try {
      final result = await context.read<MissService>().recordMiss(
            classId: _room.id,
            studentId: widget.studentId,
            slide: _room.currentSlide, // 교수님이 넘긴 현재 슬라이드(R3)
            at: now,
          );
      // 서버 응답은 기다리지 않는다(ARCHITECTURE 6.2, Q28 ②) — 끊겨 있어도 바로 ‘기록됨’.
      // 서버가 나중에 거절했을 때만 알려 준다(거절된 기록은 저장소가 목록에서 되돌린다).
      unawaited(result.sent.catchError((Object _) => _recordFailed()));
    } catch (_) {
      _recordFailed();
    }
  }

  void _recordFailed() {
    if (!mounted) return;
    setState(() => _cooldownUntil = null); // 저장 실패면 잠금을 풀어 다시 누를 수 있게
    showAppToast(context, '기록하지 못했어요. 다시 눌러 주세요');
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.clock();
    final minute = minuteOf(now);
    final left = _cooldownUntil?.difference(now) ?? Duration.zero;
    final inCooldown = left > Duration.zero;
    final ended = _room.status == ClassStatus.ended;

    final state = ended
        ? MissButtonState.ended
        : (inCooldown ? MissButtonState.cooldown : MissButtonState.ready);
    // 남은 초는 올림(29.2초 → 30초). 0초가 보이는 순간 없이 바로 ready로 돌아간다.
    final secondsLeft = (left.inMilliseconds / 1000).ceil();

    // P5: 이번 1분 구간에 내가 눌렀을 때만 인원 문구를 보여 준다.
    final iPressed = _records.any((r) => r.studentId == widget.studentId && minuteOf(r.createdAt) == minute);
    final studentsNow = studentsInMinute(_records, minute);
    final message = countMessage(studentsNow: studentsNow, iPressedThisMinute: iPressed);

    final semantics = switch (state) {
      MissButtonState.cooldown => '기록됨, $secondsLeft초 후 다시 누를 수 있어요',
      MissButtonState.ended => '수업이 끝났어요',
      MissButtonState.ready => message == null ? '놓쳤어요' : '놓쳤어요. $message',
    };

    return Scaffold(
      appBar: AppBar(backgroundColor: AppColors.blockStudent),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 얇은 머리: 수업명 + 슬라이드 번호만(DESIGN 8장).
          TopHeader(
            compact: true,
            blockColor: AppColors.blockStudent,
            eyebrow: '학생 모드',
            title: '${_room.title} · 슬라이드 ${_room.currentSlide}',
          ),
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
                      child: _CountMessage(key: ValueKey(message), message: message, students: studentsNow),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 버튼 아래 인원 문구(P5). 2명 이상이면 숫자만 display 크기(DESIGN 7.2).
class _CountMessage extends StatelessWidget {
  const _CountMessage({super.key, required this.message, required this.students});
  final String? message;
  final int students;

  @override
  Widget build(BuildContext context) {
    final m = message;
    if (m == null) return const SizedBox.shrink();
    final base = AppText.body1.copyWith(color: AppColors.ink);
    if (students < 2) return Text(m, style: base, textAlign: TextAlign.center);
    return Text.rich(
      TextSpan(style: base, children: [
        const TextSpan(text: '지금 '),
        TextSpan(text: '$students', style: AppText.tabular(AppText.display).copyWith(color: AppColors.ink)),
        const TextSpan(text: '명이 함께 놓쳤어요'),
      ]),
      semanticsLabel: m,
      textAlign: TextAlign.center,
    );
  }
}
