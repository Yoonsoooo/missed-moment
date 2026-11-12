// ─────────────────────────────────────────────────────────────
// dashboard_screen.dart — S8 실시간 대시보드 (담당: 최윤수)
//
// 교수님이 1분 단위로 몇 명이 놓쳤는지 실시간으로 보는 화면(PRD F5).
//   - 수업 코드는 위쪽 오른쪽에 항상(D3, DESIGN 7.15) — 늦게 온 학생용.
//   - 막대 = 고정 1분 구간의 놓친 학생 수(R1·Q5), 급증 막대는 주황 + 숫자(P6).
//   - 결론 한 줄: “지금 슬라이드 N에서 가장 많이 놓쳤어요”(DESIGN 7.11, P9의 구간 슬라이드).
// Vertical Slice 범위: S8.empty·live(그래프만). 슬라이드 넘기기·수업 종료·급증 배너·리포트는 단계 9.
// ─────────────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/miss_rules.dart';
import '../services/models.dart';
import '../services/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/miss_chart.dart';
import '../widgets/top_header.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.initialRoom, this.clock = DateTime.now});

  final ClassRoom initialRoom;

  /// 지금 시각을 주는 함수(테스트에서 바꿔 끼움).
  final DateTime Function() clock;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// 기록이 없던 분도 빈 막대로 흘러가게 하려고 주기적으로 다시 그린다.
  static const Duration _tick = Duration(seconds: 1);

  late ClassRoom _room = widget.initialRoom;
  List<MissRecord> _records = const [];
  int _participants = 0;

  final List<StreamSubscription<Object?>> _subs = [];
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    final classes = context.read<ClassService>();
    final misses = context.read<MissService>();
    // 실시간 구독 3개: 수업 정보, 참여 인원(급증 기준), 기록(그래프). Firestore에서는 snapshots().
    _subs.add(classes.watchClass(_room.id).listen((r) => setState(() => _room = r)));
    _subs.add(classes.watchParticipantCount(_room.id).listen((n) => setState(() => _participants = n)));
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

  @override
  Widget build(BuildContext context) {
    final bars = timeline(bucketize(_records), widget.clock());
    final peak = peakBucket(bars);

    return Scaffold(
      appBar: AppBar(backgroundColor: AppColors.blockProfessor),
      // 머리까지 함께 스크롤 — 화면이 낮거나 글씨가 커도 넘치지 않게(N6).
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TopHeader(
              blockColor: AppColors.blockProfessor,
              eyebrow: '교수 모드',
              title: _room.title,
              subtitle: '슬라이드 ${_room.currentSlide} · 참여 $_participants명',
              trailing: _ClassCode(code: _room.code),
            ),
            Padding(
              padding: const EdgeInsets.all(AppLayout.screenPaddingX),
              // 그래프 카드: 흰 바탕 + 1px 선 + 모서리 20, 그림자 없음(DESIGN 7.9).
              child: Container(
                padding: const EdgeInsets.all(AppLayout.cardPadding),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.hairline, width: AppSize.borderThin),
                ),
                child: peak == null
                    ? const _EmptyChart()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '지금 슬라이드 ${peak.topSlide}에서 가장 많이 놓쳤어요',
                            style: AppText.title3.copyWith(color: AppColors.ink),
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Text(
                            '${hhmm(peak.minute)} · ${peak.students}명',
                            style: AppText.tabular(AppText.body2).copyWith(color: AppColors.inkSecondary),
                          ),
                          const SizedBox(height: AppSpacing.s20),
                          MissChart(bars: bars, participants: _participants),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 위쪽 오른쪽 수업 코드(DESIGN 7.15: title3 고정폭 숫자).
class _ClassCode extends StatelessWidget {
  const _ClassCode({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '수업 코드 ${code.split('').join(' ')}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('수업 코드', style: AppText.caption.copyWith(color: AppColors.inkSecondary)),
          Text(code, style: AppText.tabular(AppText.title3).copyWith(color: AppColors.ink)),
        ],
      ),
    );
  }
}

/// 아직 기록이 없을 때(S8.empty).
class _EmptyChart extends StatelessWidget {
  const _EmptyChart();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSize.emptyStateCircle * 2,
      child: Center(
        child: Text('아직 놓친 학생이 없어요', style: AppText.body1.copyWith(color: AppColors.inkSecondary)),
      ),
    );
  }
}
