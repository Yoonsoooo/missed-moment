// ─────────────────────────────────────────────────────────────
// my_classes_screen.dart — S4 내 수업 목록 (담당: 최윤수)
//
// 내가 학생으로 참여했거나 교수님으로 만든 수업을 최근 순으로 보여 주는 화면(PRD F9, IA S4).
//   - S1 [내 수업 목록]에서 push로 연다(USER_FLOW 4장). 그 버튼은 S1(은재 담당)에 은재가 넣는다(2026-12-06 사용자 결정).
//   - 줄마다 수업 이름, 날짜, 배지 ‘학생’/‘교수’, ‘진행 중’/‘종료’(S4.success).
//   - 수업 상태는 목록 문서에 없어서(교수님이 종료할 때 학생 목록 문서를 고칠 권한이 없음, ARCHITECTURE 3.1)
//     줄마다 watchClass로 따로 받는다. 상태를 받기 전에는 상태 배지가 없고 줄을 눌러도 가지 않는다.
//   - 줄을 누르면 역할·상태에 따라 간다(IA D4, USER_FLOW 3.4):
//       학생+진행 중 → S5, 학생+종료 → S6, 교수+진행 중 → S8, 교수+종료 → S9. 모두 push라 뒤로 가면 S4.
//   - 모드 블록 없음(DESIGN 8장 — 학생·교수 공통 화면).
// 상태 목록: SCREEN_STATES.yaml S4 (loading·success·empty·error·offline).
//   offline(G1)은 수동 확인: Firestore가 기기에 저장해 둔 마지막 목록을 그대로 보여 준다.
// 목록 한 줄·배지·빈 상태·스켈레톤은 은재 공통 위젯(lib/widgets — ListRow·AppBadge·EmptyState·AppSkeleton)을 쓴다(DECISIONS W1).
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
import '../widgets/empty_state.dart';
import '../widgets/list_row.dart';
import '../widgets/top_header.dart';
import 'dashboard_screen.dart';
import 'in_class_screen.dart';
import 'report_screen.dart';

class MyClassesScreen extends StatefulWidget {
  const MyClassesScreen({super.key, required this.uid});

  /// 내 익명 ID(S1에서 로그인한 값). 이 ID의 `users/{uid}/classes`를 읽는다(A4).
  final String uid;

  @override
  State<MyClassesScreen> createState() => _MyClassesScreenState();
}

class _MyClassesScreenState extends State<MyClassesScreen> {
  /// 내 수업 목록(최근 순). null이면 아직 처음 값을 받지 못함(S4.loading).
  List<MyClassEntry>? _entries;

  /// 불러오지 못함(S4.error).
  bool _failed = false;

  /// 0.3초가 지나도 처음 값이 없으면 스켈레톤을 보여 준다(DESIGN 7.12).
  bool _showSkeleton = false;
  Timer? _skeletonTimer;

  StreamSubscription<List<MyClassEntry>>? _sub;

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

  /// 목록 실시간 구독. [다시 시도]도 이 함수를 다시 부른다.
  void _subscribe() {
    _sub?.cancel();
    _skeletonTimer?.cancel();
    _failed = false;
    _skeletonTimer = Timer(AppMotion.loadingDelay, () {
      if (mounted && _entries == null) setState(() => _showSkeleton = true);
    });
    _sub = context.read<ClassService>().watchMyClasses(widget.uid).listen(
          (list) => setState(() => _entries = list),
          onError: (Object _) {
            if (!mounted) return;
            _skeletonTimer?.cancel();
            setState(() => _failed = true);
          },
        );
  }

  /// 역할·상태별로 간다(IA D4). push라서 뒤로 가면 이 화면으로 돌아온다(USER_FLOW 4장).
  void _open(MyClassEntry entry, ClassRoom room) {
    final ended = room.status == ClassStatus.ended;
    final Widget screen = switch (entry.role) {
      ClassRole.student => InClassScreen(
          initialRoom: room,
          studentId: widget.uid,
          // 끝난 수업이면 ‘수업 중’ 탭이 없으니 S6(내 기록)부터 보여 준다.
          initialTab: ended ? StudentTab.myMoments : StudentTab.inClass,
        ),
      ClassRole.professor => ended ? ReportScreen(room: room) : DashboardScreen(initialRoom: room),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        children: [
          // S4는 모드 블록 없음(DESIGN 8장).
          const TopHeader(eyebrow: '내 수업', title: '내 수업 목록', subtitle: '참여하거나 만든 수업이에요'),
          if (_failed)
            _ErrorState(onRetry: () => setState(_subscribe))
          else if (entries == null)
            (_showSkeleton ? const AppSkeleton(shape: AppSkeletonShape.listRow) : const SizedBox.shrink())
          else if (entries.isEmpty)
            const EmptyState(
              icon: Icons.class_outlined,
              title: '아직 수업이 없어요',
              message: '코드로 참여하거나 수업방을 만들어 보세요',
            )
          else
            for (final e in entries) _ClassRow(key: ValueKey(e.classId), entry: e, onOpen: (room) => _open(e, room)),
        ],
      ),
    );
  }
}

/// 수업 한 줄. 수업 상태(진행 중·종료)는 이 줄이 watchClass로 따로 받는다(ARCHITECTURE 3.1).
class _ClassRow extends StatefulWidget {
  const _ClassRow({super.key, required this.entry, required this.onOpen});

  final MyClassEntry entry;

  /// 상태를 받은 뒤 줄을 누르면 부른다.
  final void Function(ClassRoom room) onOpen;

  @override
  State<_ClassRow> createState() => _ClassRowState();
}

class _ClassRowState extends State<_ClassRow> {
  /// 이 줄 수업의 최신 정보. null이면 아직 못 받음 — 상태 배지 없이 보이고 눌러도 가지 않는다.
  ClassRoom? _room;
  StreamSubscription<ClassRoom>? _sub;

  @override
  void initState() {
    super.initState();
    // 한 줄을 못 읽어도 목록 전체를 오류로 만들지 않는다(그 줄만 상태 배지 없이 남음).
    _sub = context.read<ClassService>().watchClass(widget.entry.classId).listen(
          (room) => setState(() => _room = room),
          onError: (Object _) {},
        );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final room = _room;
    final student = entry.role == ClassRole.student;
    return ListRow(
      // 왼쪽 칸은 역할 아이콘(S1 역할 카드와 같은 아이콘), 바탕은 그 모드의 블록 색.
      leadingColor: student ? AppColors.blockStudent : AppColors.blockProfessor,
      leading: Icon(
        student ? Icons.school_outlined : Icons.co_present_outlined,
        size: AppSpacing.s24,
        color: AppColors.ink,
      ),
      title: entry.title,
      subtitle: dateLabel(entry.joinedAt),
      // ListRow는 배지 자리 하나를 받아서, 역할·상태 배지 두 개를 Wrap으로 묶어 넘긴다.
      badge: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s4,
        children: [
          AppBadge(label: student ? '학생' : '교수'),
          if (room != null) AppBadge(label: room.status == ClassStatus.live ? '진행 중' : '종료'),
        ],
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.inkSecondary),
      onTap: room == null ? null : () => widget.onOpen(room),
    );
  }
}

/// ‘12월 6일 09:30’ — 참여·개설한 날짜와 시각(S4 줄 보조 글자).
String dateLabel(DateTime t) => '${t.month}월 ${t.day}일 ${hhmm(t)}';

/// 불러오지 못했을 때(S4.error).
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppLayout.screenPaddingX),
      child: Column(
        children: [
          Text('목록을 불러오지 못했어요', style: AppText.body1.copyWith(color: AppColors.ink)),
          const SizedBox(height: AppSpacing.s16),
          AppButton(label: '다시 시도', size: AppButtonSize.medium, variant: AppButtonVariant.weak, onPressed: onRetry),
        ],
      ),
    );
  }
}
