// ─────────────────────────────────────────────────────────────
// dashboard_screen.dart — S8 실시간 대시보드 (담당: 최윤수)
//
// 교수님이 1분 단위로 몇 명이 놓쳤는지 실시간으로 보고, 슬라이드를 넘기고, 수업을 끝내는 화면(PRD F5·F8, R3).
//   - 수업 코드는 위쪽 오른쪽에 항상(D3, DESIGN 7.15) — 늦게 온 학생용.
//   - 막대 = 고정 1분 구간의 놓친 학생 수(R1·Q5), 급증 막대는 주황 + 숫자(P6).
//   - 결론 한 줄: “지금 슬라이드 N에서 가장 많이 놓쳤어요”(DESIGN 7.11, P9의 구간 슬라이드).
//   - 하단 [이전 슬라이드](weak) / [다음 슬라이드](fill) — 학생 화면 슬라이드 번호가 실시간으로 바뀐다(S8.slide_changed).
//   - 위 오른쪽 글자 버튼 [리포트 보기] · [수업 종료](눈에 덜 띄게, 확인 바텀시트 — D2, DESIGN 7.15).
//   - 급증 배너(X1, S8.spike_banner), 끊김 띠·마지막 업데이트·슬라이드 버튼 막기(S8.disconnected, P4).
//   - 뒤로 가기는 확인 바텀시트 뒤 S1로(S8.leave_confirm, USER_FLOW 4장). 나가도 수업은 계속된다.
// 상태 목록: SCREEN_STATES.yaml S8.
//
// TEMP(은재 위젯): 바텀시트 틀(DESIGN 7.10)과 오프라인 띠(DESIGN 7.14)는 은재 담당 공통 위젯인데 아직 없어서
//   이 파일 안에 임시 위젯(_ConfirmSheet, _OfflineBand)으로 만들었다(2026-11-30 사용자 결정).
//   은재가 lib/widgets에 만들면 그것으로 바꿔 끼우고 임시 위젯은 지운다.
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
import '../widgets/miss_chart.dart';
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
  List<MissRecord> _records = const [];
  int _participants = 0;

  /// 서버와 연결돼 있는가(watchOnline). 끊김 띠는 [kOfflineGrace]만큼 이어질 때만 띄운다.
  bool _online = true;
  bool _showOffline = false;
  Timer? _offlineTimer;

  /// 연결돼 있을 때 마지막으로 기록을 받은 시각 — 끊기면 ‘마지막 업데이트 09:24’로 보여 준다.
  DateTime? _lastUpdate;

  /// 지금 떠 있는 급증 배너의 구간. null이면 배너 없음.
  MinuteBucket? _spike;

  /// 배너를 이미 띄운 구간 — 같은 구간에서는 한 번만 띄운다(S8.spike_banner).
  DateTime? _spikeShownMinute;
  Timer? _spikeTimer;

  final List<StreamSubscription<Object?>> _subs = [];
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    final classes = context.read<ClassService>();
    final misses = context.read<MissService>();
    // 실시간 구독 4개: 수업 정보, 참여 인원(급증 기준), 기록(그래프), 서버 연결. Firestore에서는 snapshots().
    _subs.add(classes.watchClass(_room.id).listen((r) => setState(() => _room = r)));
    _subs.add(classes.watchParticipantCount(_room.id).listen((n) => setState(() => _participants = n)));
    _subs.add(misses.watchMisses(_room.id).listen(_onRecords));
    _subs.add(classes.watchOnline(_room.id).listen(_onOnline));
    _ticker = Timer.periodic(_tick, (_) => setState(() {}));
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
  void _checkSpike() {
    final minute = minuteOf(widget.clock());
    final now = bucketize(_records.where((r) => minuteOf(r.createdAt) == minute));
    if (now.isEmpty || !isSpike(now.single.students, _participants)) return;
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

  /// 슬라이드를 바꾼다. 서버 응답은 기다리지 않고(Q28 ②), 서버가 거절할 때만 알린다.
  /// 화면의 번호는 watchClass 구독으로 바로 바뀐다.
  void _setSlide(int slide) {
    unawaited(context.read<ClassService>().setSlide(classId: _room.id, slide: slide).catchError((Object _) {
      if (mounted) showAppToast(context, '슬라이드를 바꾸지 못했어요. 다시 눌러 주세요');
    }));
  }

  void _openReport() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReportScreen(room: _room, inProgress: true)));
  }

  /// [수업 종료] → 확인 바텀시트(S8.end_confirm) → 종료 저장(S8.ending) → S9로 교체(USER_FLOW 4장).
  /// 저장이 실패하면 바텀시트 안에 오류를 보여 주고 수업은 계속된다(S8.end_error).
  Future<void> _confirmEnd() async {
    final classes = context.read<ClassService>();
    final ended = await _showConfirmSheet(
      title: '수업을 종료할까요?',
      message: '학생들은 더 기록할 수 없어요',
      cancelLabel: '취소',
      confirmLabel: '종료하기',
      onConfirm: () => classes.endClass(_room.id),
      errorMessage: '수업을 종료하지 못했어요. 다시 시도해 주세요',
    );
    if (ended != true || !mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ReportScreen(room: _room.copyWith(status: ClassStatus.ended))),
    );
  }

  /// 뒤로 가기 → 확인 바텀시트(S8.leave_confirm) → S1. 나가도 수업은 종료되지 않는다.
  Future<void> _confirmLeave() async {
    final leave = await _showConfirmSheet(
      title: '대시보드에서 나갈까요?',
      message: '수업은 종료되지 않아요',
      cancelLabel: '계속 있기',
      confirmLabel: '나가기',
    );
    if (leave != true || !mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<bool?> _showConfirmSheet({
    required String title,
    required String message,
    required String cancelLabel,
    required String confirmLabel,
    Future<void> Function()? onConfirm,
    String? errorMessage,
  }) {
    // 바탕색·윗모서리 28·손잡이 36×4는 앱 테마(AppTheme.bottomSheetTheme)가 이미 정해 둔다.
    return showModalBottomSheet<bool>(
      context: context,
      builder: (_) => _ConfirmSheet(
        title: title,
        message: message,
        cancelLabel: cancelLabel,
        confirmLabel: confirmLabel,
        onConfirm: onConfirm,
        errorMessage: errorMessage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bars = timeline(bucketize(_records), widget.clock());
    final peak = peakBucket(bars);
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
            if (_showOffline) const _OfflineBand(),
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
                      subtitle: '슬라이드 $slide · 참여 $_participants명',
                      trailing: _ClassCode(code: _room.code),
                    ),
                    if (_spike != null) _SpikeBanner(bucket: _spike!, onClose: _closeSpike),
                    Padding(
                      padding: const EdgeInsets.all(AppLayout.screenPaddingX),
                      child: _ChartCard(
                        bars: bars,
                        peak: peak,
                        participants: _participants,
                        lastUpdate: _showOffline ? _lastUpdate : null,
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
  const _ChartCard({required this.bars, required this.peak, required this.participants, this.lastUpdate});

  final List<MinuteBucket> bars;
  final MinuteBucket? peak;
  final int participants;
  final DateTime? lastUpdate;

  @override
  Widget build(BuildContext context) {
    final peak = this.peak;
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
          if (peak == null)
            const _EmptyChart()
          else ...[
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

/// TEMP(은재 위젯): 오프라인 띠(DESIGN 7.14) — 높이 32, 남색 바탕, 흰 caption. 은재 `OfflineBanner`가 생기면 바꿈.
class _OfflineBand extends StatelessWidget {
  const _OfflineBand();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        height: AppSpacing.s32,
        color: AppColors.ink,
        alignment: Alignment.center,
        child: Text('인터넷 연결이 끊겼어요', style: AppText.caption.copyWith(color: AppColors.onBlockInk)),
      ),
    );
  }
}

/// TEMP(은재 위젯): 확인 바텀시트(DESIGN 7.10) — 제목 title2, 하단 large 이중 버튼(손잡이·모서리는 테마).
/// 은재 바텀시트 틀이 생기면 바꿈.
/// [onConfirm]이 있으면 누른 뒤 그 일을 기다리며 버튼에 점 3개 로딩(S8.ending),
/// 실패하면 [errorMessage]를 시트 안에 보여 주고 그대로 둔다(S8.end_error). 성공하거나 [onConfirm]이 없으면 true로 닫힌다.
class _ConfirmSheet extends StatefulWidget {
  const _ConfirmSheet({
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
  final Future<void> Function()? onConfirm;
  final String? errorMessage;

  @override
  State<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<_ConfirmSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    final action = widget.onConfirm;
    if (action == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) Navigator.of(context).pop(true);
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
