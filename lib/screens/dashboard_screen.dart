// ─────────────────────────────────────────────────────────────
// dashboard_screen.dart — S8 실시간 대시보드 (담당: 최윤수)
//
// 교수님이 1분 단위로 몇 명이 놓쳤는지 실시간으로 보고, 슬라이드를 넘기고, 수업을 끝내는 화면(PRD F5·F8, R3).
//   - 수업 코드는 위쪽 오른쪽에 항상(D3, DESIGN 7.15) — 늦게 온 학생용.
//   - 막대 = 고정 1분 구간의 놓친 학생 수(R1·Q5), 급증 막대는 주황 + 숫자(P6).
//   - 결론 한 줄: “지금 슬라이드 N에서 가장 많이 놓쳤어요”(DESIGN 7.11, P9의 구간 슬라이드).
//   - 하단 [이전 슬라이드](weak) / [다음 슬라이드](fill) — 학생 화면 슬라이드 번호가 실시간으로 바뀐다(S8.slide_changed).
//   - 위 오른쪽 글자 버튼 [리포트 보기] · [수업 종료](눈에 덜 띄게, 확인 바텀시트 — D2, DESIGN 7.15).
//   - 급증 배너(X1, S8.spike_banner)와 배너 끄기(그래프 아래 글자 버튼 — 학우 피드백 FB1), 끊김 띠·마지막 업데이트·슬라이드 버튼 막기(S8.disconnected, P4).
//   - 실시간 구독이 실패하면 그래프 자리에 안내와 [다시 시도](S8.error, REVIEW R7).
//   - 뒤로 가기는 확인 바텀시트 뒤 S1로(S8.leave_confirm, USER_FLOW 4장). 나가도 수업은 계속된다.
// 상태 목록: SCREEN_STATES.yaml S8.
//
// 확인 바텀시트(DESIGN 7.10)와 오프라인 띠(DESIGN 7.14)는 은재 담당 공통 위젯 ConfirmSheet·OfflineBanner를 쓴다
// (PR #9, 2026-12-06 — 그 전에 이 파일에 있던 임시 위젯을 바꿔 끼움).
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
import '../widgets/confirm_sheet.dart';
import '../widgets/miss_chart.dart';
import '../widgets/offline_banner.dart';
import '../widgets/top_header.dart';
import 'report_screen.dart';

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

  /// 이 수업의 기록과 참여 인원. null이면 아직 처음 값을 받지 못함 — 0으로 치면 그래프가 ‘놓친 학생 없음’으로 보이거나
  /// 급증을 잘못 판단한다(REVIEW R7·R9).
  List<MissRecord>? _records;
  int? _participants;

  /// 실시간 구독이 실패함(S8.error). [다시 시도]를 누르면 풀린다.
  bool _failed = false;

  /// 서버와 연결돼 있는가(watchOnline). 끊김 띠는 [kOfflineGrace]만큼 이어질 때만 띄운다.
  bool _online = true;
  bool _showOffline = false;
  Timer? _offlineTimer;

  /// 연결돼 있을 때 마지막으로 기록을 받은 시각 — 끊기면 ‘마지막 업데이트 09:24’로 보여 준다.
  DateTime? _lastUpdate;

  /// 지금 떠 있는 급증 배너의 구간. null이면 배너 없음.
  MinuteBucket? _spike;

  /// 급증 배너를 띄울지(FB1). 교수님이 그래프 아래 버튼으로 끄고 켠다. 꺼도 그래프의 주황 막대는 그대로다.
  /// 이 화면을 여는 동안만 기억한다 — 다음 수업에서 꺼진 줄 모르고 놓치지 않게.
  bool _spikeAlerts = true;

  /// 배너를 이미 띄운 구간 — 같은 구간에서는 한 번만 띄운다(S8.spike_banner).
  DateTime? _spikeShownMinute;
  Timer? _spikeTimer;

  /// 종료 저장(endClass)을 기다리는 중인가. 이때는 바깥 누르기·뒤로 가기로 확인 시트가 닫히지 않게 한다 —
  /// 닫혀 버리면 수업은 끝났는데 화면은 S8에 남는다(S8.ending).
  bool _ending = false;

  final List<StreamSubscription<Object?>> _subs = [];
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _subscribe();
    _ticker = Timer.periodic(_tick, (_) => setState(() {}));
  }

  /// 실시간 구독 4개: 수업 정보, 참여 인원(급증 기준), 기록(그래프), 서버 연결. Firestore에서는 snapshots().
  /// Firestore 구독은 한 번 실패하면 끝나므로, [다시 시도]는 이 함수로 처음부터 다시 구독한다.
  void _subscribe() {
    for (final s in _subs) {
      s.cancel();
    }
    _failed = false;
    final classes = context.read<ClassService>();
    final misses = context.read<MissService>();
    _subs
      ..clear()
      ..add(classes.watchClass(_room.id).listen((r) => setState(() => _room = r), onError: _onError))
      ..add(classes.watchParticipantCount(_room.id).listen(_onParticipants, onError: _onError))
      ..add(misses.watchMisses(_room.id).listen(_onRecords, onError: _onError))
      ..add(classes.watchOnline(_room.id).listen(_onOnline, onError: _onError));
  }

  void _onError(Object _) => setState(() => _failed = true);

  void _onParticipants(int count) {
    setState(() {
      _participants = count;
      _checkSpike(); // 기록이 인원보다 먼저 왔으면 이제 판단할 수 있다(REVIEW R9)
    });
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _ticker?.cancel();
    _offlineTimer?.cancel();
    _spikeTimer?.cancel();
    super.dispose();
  }

  void _onRecords(List<MissRecord> list) {
    setState(() {
      _records = list;
      if (_online) _lastUpdate = widget.clock();
      _checkSpike();
    });
  }

  /// 끊기면 [kOfflineGrace] 뒤에도 끊겨 있을 때만 띠를 띄운다. 다시 연결되면 바로 내린다(DESIGN 7.14).
  void _onOnline(bool online) {
    _offlineTimer?.cancel();
    setState(() {
      _online = online;
      if (online) {
        _showOffline = false;
        _lastUpdate = widget.clock();
      }
    });
    if (!online) {
      _offlineTimer = Timer(kOfflineGrace, () {
        if (mounted && !_online) setState(() => _showOffline = true);
      });
    }
  }

  /// 지금 1분 구간이 급증 기준(P6) 이상이면 배너를 띄운다. 같은 구간에서는 한 번만.
  /// 배너가 떠 있는 동안 인원이 늘면 숫자만 바꾼다. 10초 뒤 저절로 접힌다(DESIGN 7.10).
  /// 참여 인원을 모르면 판단하지 않는다 — 0명으로 치면 40명 수업에서 3명만 눌러도 뜬다(REVIEW R9).
  void _checkSpike() {
    final records = _records;
    final participants = _participants;
    if (!_spikeAlerts || records == null || participants == null) return;
    final minute = minuteOf(widget.clock());
    final now = bucketize(records.where((r) => minuteOf(r.createdAt) == minute));
    if (now.isEmpty || !isSpike(now.single.students, participants)) return;
    if (_spikeShownMinute == minute) {
      if (_spike != null) _spike = now.single;
      return;
    }
    _spikeShownMinute = minute;
    _spike = now.single;
    _spikeTimer?.cancel();
    _spikeTimer = Timer(AppMotion.spikeBanner, () {
      if (mounted) setState(() => _spike = null);
    });
  }

  void _closeSpike() {
    _spikeTimer?.cancel();
    setState(() => _spike = null);
  }

  void _toggleSpikeAlerts() {
    _spikeTimer?.cancel();
    setState(() {
      _spikeAlerts = !_spikeAlerts;
      _spike = null; // 끄면 떠 있던 배너도 바로 접는다
    });
    showAppToast(context, _spikeAlerts ? '급증 알림을 켰어요' : '급증 알림을 껐어요. 그래프에서 볼 수 있어요');
  }

  /// 슬라이드를 바꾼다. 서버 응답은 기다리지 않고(Q28 ②), 서버가 거절할 때만 알린다.
  /// 화면의 번호는 watchClass 구독으로 바로 바뀐다.
  void _setSlide(int slide) {
    unawaited(context.read<ClassService>().setSlide(classId: _room.id, slide: slide).catchError((Object _) {
      if (mounted) showAppToast(context, '슬라이드를 바꾸지 못했어요. 다시 눌러 주세요');
    }));
  }

  void _openReport() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReportScreen(room: _room, inProgress: true, clock: widget.clock)));
  }

  /// [수업 종료] → 확인 바텀시트(S8.end_confirm) → 종료 저장(S8.ending) → S9로 교체(USER_FLOW 4장).
  /// 저장이 실패하면 바텀시트 안에 오류를 보여 주고 수업은 계속된다(S8.end_error).
  Future<void> _confirmEnd() async {
    final classes = context.read<ClassService>();
    final ended = await showModalBottomSheet<bool>(
      context: context,
      // 끌어서 닫기는 아래 PopScope를 거치지 않고 바로 닫혀서 끈다. 그러면 손잡이도 함께 숨는다(Flutter 기본 동작, DESIGN 7.10 예외).
      enableDrag: false,
      builder: (sheetContext) => PopScope(
        // 바깥 누르기·뒤로 가기는 여기로 온다. 저장을 기다리는 중이 아닐 때만 ‘취소’처럼 닫는다.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !_ending) Navigator.of(sheetContext).pop(false);
        },
        // ConfirmSheet는 위쪽 여백을 손잡이에 맡긴다. 이 시트만 손잡이가 없어서 여기서 여백을 준다(DESIGN 7.10 예외).
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s24),
          child: ConfirmSheet(
            title: '수업을 종료할까요?',
            message: '학생들은 더 기록할 수 없어요',
            cancelLabel: '취소',
            confirmLabel: '종료하기',
            onConfirm: () async {
              _ending = true;
              try {
                await classes.endClass(_room.id);
              } finally {
                _ending = false;
              }
            },
            errorMessage: '수업을 종료하지 못했어요. 다시 시도해 주세요',
          ),
        ),
      ),
    );
    if (ended != true || !mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ReportScreen(room: _room.copyWith(status: ClassStatus.ended), clock: widget.clock)),
    );
  }

  /// 뒤로 가기 → 확인 바텀시트(S8.leave_confirm) → 이전 화면. 나가도 수업은 종료되지 않는다.
  /// S3에서 왔으면 S3가 이 화면으로 교체됐으므로 S1, S4에서 왔으면 S4로 돌아간다(USER_FLOW 4장).
  /// 기다리는 일이 없으니 바깥 누르기·끌기로 닫아도 된다(‘계속 있기’와 같음).
  Future<void> _confirmLeave() async {
    // 바탕색·윗모서리 28·손잡이 36×4는 앱 테마(AppTheme.bottomSheetTheme)가 이미 정해 둔다.
    final leave = await showModalBottomSheet<bool>(
      context: context,
      builder: (_) => const ConfirmSheet(
        title: '대시보드에서 나갈까요?',
        message: '수업은 종료되지 않아요',
        cancelLabel: '계속 있기',
        confirmLabel: '나가기',
      ),
    );
    if (leave != true || !mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.clock();
    // 폰 시계가 크게 틀린 학생의 기록은 그래프에서 뺀다(REVIEW R5).
    final records = _records;
    final participants = _participants;
    final bars = records == null || participants == null
        ? null
        : timeline(bucketize(plausibleRecords(records, classStart: _room.createdAt, now: now)), now);
    final ended = _room.status == ClassStatus.ended;
    // P4: 끊겨 있으면 슬라이드 버튼을 막는다 — 눌러도 학생에게 전달되지 않아 번호가 어긋난다.
    final canChangeSlide = !ended && !_showOffline;
    final slide = _room.currentSlide;

    // PopScope: 뒤로 가기를 바로 처리하지 않고 확인 바텀시트를 먼저 띄운다(N2).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.blockProfessor,
          // 위 오른쪽 글자 버튼(DESIGN 7.15). [수업 종료]는 ink-secondary로 덜 눈에 띄게.
          actions: [
            TextButton(onPressed: _openReport, child: const Text('리포트 보기')),
            if (!ended)
              TextButton(
                onPressed: _confirmEnd,
                style: TextButton.styleFrom(foregroundColor: AppColors.inkSecondary),
                child: const Text('수업 종료'),
              ),
            const SizedBox(width: AppSpacing.s8),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OfflineBanner(visible: _showOffline),
            // 머리까지 함께 스크롤 — 화면이 낮거나 글씨가 커도 넘치지 않게(N6).
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TopHeader(
                      blockColor: AppColors.blockProfessor,
                      eyebrow: '교수 모드',
                      title: _room.title,
                      subtitle: participants == null ? '슬라이드 $slide' : '슬라이드 $slide · 참여 $participants명',
                      trailing: _ClassCode(code: _room.code),
                    ),
                    if (_spike != null) _SpikeBanner(bucket: _spike!, onClose: _closeSpike),
                    Padding(
                      padding: const EdgeInsets.all(AppLayout.screenPaddingX),
                      child: _ChartCard(
                        bars: bars,
                        participants: participants ?? 0,
                        onRetry: _failed ? () => setState(_subscribe) : null,
                        lastUpdate: _showOffline ? _lastUpdate : null,
                      ),
                    ),
                    if (!ended)
                      Center(
                        child: TextButton.icon(
                          onPressed: _toggleSpikeAlerts,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.inkSecondary,
                            minimumSize: const Size.square(AppSize.minTouchTarget),
                          ),
                          icon: Icon(_spikeAlerts ? Icons.notifications_off_outlined : Icons.notifications_outlined),
                          label: Text(_spikeAlerts ? '급증 알림 끄기' : '급증 알림 켜기'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        // 하단 이중 CTA: 왼쪽 weak · 오른쪽 fill, 사이 8(DESIGN 7.1). 화면의 fill은 [다음 슬라이드] 하나.
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppLayout.bottomCtaMargin,
              AppSpacing.s8,
              AppLayout.bottomCtaMargin,
              AppLayout.bottomCtaMargin,
            ),
            child: Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: '이전 슬라이드',
                    variant: AppButtonVariant.weak,
                    expand: true,
                    // 슬라이드 1에서는 비활성(S8.slide_changed).
                    onPressed: canChangeSlide && slide > kMinSlide ? () => _setSlide(slide - 1) : null,
                  ),
                ),
                const SizedBox(width: AppLayout.dualButtonGap),
                Expanded(
                  child: AppButton(
                    label: '다음 슬라이드',
                    expand: true,
                    onPressed: canChangeSlide && slide < kMaxSlide ? () => _setSlide(slide + 1) : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 그래프 카드: 흰 바탕 + 1px 선 + 모서리 20, 그림자 없음(DESIGN 7.9).
/// 끊겨 있으면 맨 위에 ‘마지막 업데이트 09:24’(S8.disconnected).
class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.bars, required this.participants, this.onRetry, this.lastUpdate});

  /// 최근 15분 막대. 비어 있으면 이 수업에 기록이 하나도 없다. null이면 아직 받지 못함.
  final List<MinuteBucket>? bars;
  final int participants;

  /// 있으면 실시간 구독이 실패한 것 — 멈춘 그래프 대신 안내와 [다시 시도]를 보여 준다(S8.error).
  final VoidCallback? onRetry;
  final DateTime? lastUpdate;

  @override
  Widget build(BuildContext context) {
    final bars = this.bars;
    final onRetry = this.onRetry;
    // 막대 중 가장 많이 놓친 구간. null이면 최근 15분에 기록이 없다.
    final peak = peakBucket(bars ?? const []);
    return Container(
      padding: const EdgeInsets.all(AppLayout.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.hairline, width: AppSize.borderThin),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (lastUpdate != null) ...[
            Text(
              '마지막 업데이트 ${hhmm(lastUpdate!)}',
              style: AppText.tabular(AppText.caption).copyWith(color: AppColors.inkSecondary),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          // 그래프는 최근 15분만 보여 준다. 기록이 하나도 없는 것(S8.empty)과 최근 15분만 조용한 것을 나눠서 말한다.
          if (onRetry != null)
            _ChartArea(child: _ErrorState(onRetry: onRetry))
          else if (bars == null)
            const _ChartArea()
          else if (bars.isEmpty)
            _ChartArea(
              child: Text('아직 놓친 학생이 없어요', style: AppText.body1.copyWith(color: AppColors.inkSecondary)),
            )
          else if (peak == null) ...[
            Text(
              '최근 $kChartMinutes분 동안 놓친 학생이 없어요',
              style: AppText.title3.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.s20),
            MissChart(bars: bars, participants: participants),
          ] else ...[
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
            MissChart(bars: bars, participants: participants),
          ],
        ],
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

/// 그래프가 없을 때 그 자리(S8.empty·S8.error, 처음 값을 받기 전). 큰 글씨에서 잘리지 않게 최소 높이로 둔다.
class _ChartArea extends StatelessWidget {
  const _ChartArea({this.child});
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.emptyStateCircle * 2, minWidth: double.infinity),
      alignment: Alignment.center,
      child: child,
    );
  }
}

/// 실시간 구독이 실패했을 때(S8.error).
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '실시간 정보를 불러오지 못했어요',
          style: AppText.body1.copyWith(color: AppColors.ink),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.s16),
        AppButton(label: '다시 시도', size: AppButtonSize.medium, variant: AppButtonVariant.weak, onPressed: onRetry),
      ],
    );
  }
}

/// 급증 배너(DESIGN 7.10, S8.spike_banner): 학생 블록 색 바탕, 모서리 12, 왼쪽 주황 점, 오른쪽 닫기.
/// 소리·진동 없음(N2). 화면 읽기 프로그램이 바로 읽도록 liveRegion으로 둔다.
class _SpikeBanner extends StatelessWidget {
  const _SpikeBanner({required this.bucket, required this.onClose});

  final MinuteBucket bucket;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final text = '슬라이드 ${bucket.topSlide}에서 ${bucket.students}명이 놓쳤어요';
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppLayout.screenPaddingX, AppSpacing.s16, AppLayout.screenPaddingX, 0),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.only(left: AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.blockStudent,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              Container(
                width: AppSpacing.s8,
                height: AppSpacing.s8,
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(child: Text(text, style: AppText.body1Strong.copyWith(color: AppColors.ink))),
              // 아이콘 버튼은 기본 터치 영역 48×48(N6), 화면 읽기용 이름은 tooltip.
              IconButton(
                onPressed: onClose,
                tooltip: '배너 닫기',
                icon: const Icon(Icons.close, color: AppColors.inkSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
