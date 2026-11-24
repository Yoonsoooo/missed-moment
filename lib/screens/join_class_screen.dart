// ─────────────────────────────────────────────────────────────
// join_class_screen.dart — S2 수업 참여 (담당: 이은재)
//
// 학생이 교수님이 알려준 6자리 코드를 넣고 수업에 들어가는 화면이에요(PRD F3).
//   - 6자리를 다 채우면 자동으로 확인해요. [입장하기]도 같은 일을 해요.
//   - 없는 코드면 칸이 빨개지고 “없는 코드예요. 다시 확인해 주세요”(S2.not_found).
//   - 끝난 수업이면 “이미 끝난 수업이에요. 교수님께 새 코드를 받아 주세요”(P7).
//   - 성공하면 S5 수업 중 화면으로 “교체”해요 — 뒤로 가기를 눌러도 코드 입력으로 돌아오지 않아요(N1).
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/models.dart';
import '../services/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_button.dart';
import '../widgets/code_input.dart';
import '../widgets/top_header.dart';
import 'in_class_screen.dart';

class JoinClassScreen extends StatefulWidget {
  const JoinClassScreen({super.key, required this.studentId});

  /// S1에서 받은 익명 ID. 이름이 아니에요.
  final String studentId;

  @override
  State<JoinClassScreen> createState() => _JoinClassScreenState();
}

class _JoinClassScreenState extends State<JoinClassScreen> {
  /// 지금까지 입력한 숫자. 6자리가 되면 [입장하기]가 켜져요.
  String _code = '';

  /// 확인 중인가(S2.checking). true면 입력이 잠기고 버튼에 점 3개가 보여요.
  bool _checking = false;

  /// 오류 문구. null이면 오류 없음. 숫자를 고치면 다시 null이 돼요.
  String? _error;

  Future<void> _join(String code) async {
    if (_checking) return; // 이미 확인 중이면 두 번 보내지 않아요.
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final result = await context.read<ClassService>().joinClass(code: code, studentId: widget.studentId);
      if (!mounted) return;
      switch (result.outcome) {
        case JoinOutcome.joined:
          // pushReplacement: 지금 화면을 새 화면으로 “바꿔 끼워요”(쌓지 않음, USER_FLOW 4장 N1).
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => InClassScreen(initialRoom: result.classRoom!, studentId: widget.studentId),
            ),
          );
        case JoinOutcome.notFound:
          setState(() => _error = '없는 코드예요. 다시 확인해 주세요');
        case JoinOutcome.ended:
          setState(() => _error = '이미 끝난 수업이에요. 교수님께 새 코드를 받아 주세요');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = '연결을 확인하고 다시 시도해 주세요');
    } finally {
      // finally: 성공하든 실패하든 마지막에 꼭 실행돼요. 확인 중 표시를 끕니다.
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final complete = _code.length == AppSize.classCodeLength;
    return Scaffold(
      // AppBar: 맨 위 뒤로 가기 줄. 색 블록과 이어지게 같은 색으로 칠해요.
      appBar: AppBar(backgroundColor: AppColors.blockStudent),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 머리까지 함께 스크롤 — 키보드가 올라와 화면이 낮아져도 넘치지 않아요(N6).
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const TopHeader(
                    blockColor: AppColors.blockStudent,
                    eyebrow: '학생 모드',
                    title: '수업 참여',
                    subtitle: '교수님이 알려준 코드를 입력하세요',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppLayout.screenPaddingX,
                      AppLayout.sectionGap,
                      AppLayout.screenPaddingX,
                      AppSpacing.s16,
                    ),
                    child: CodeInput(
                      enabled: !_checking,
                      errorText: _error,
                      onChanged: (value) => setState(() {
                        _code = value;
                        _error = null; // 숫자를 고치면 오류 표시가 사라져요(S2.not_found)
                      }),
                      onCompleted: _join, // 6자리를 채우면 자동 확인(F3)
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 하단 CTA: xlarge, 가로 꽉(DESIGN 7.1). 6자리 미만이면 비활성(F3).
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.screenPaddingX,
                0,
                AppLayout.screenPaddingX,
                AppLayout.bottomCtaMargin,
              ),
              child: AppButton(
                label: '입장하기',
                expand: true,
                loading: _checking,
                onPressed: complete ? () => _join(_code) : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
