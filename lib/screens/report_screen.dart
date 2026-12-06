// ─────────────────────────────────────────────────────────────
// report_screen.dart — S9 요약 리포트 (담당: 최윤수)
//
// TEMP: 지금은 ‘빈 틀’이다(2026-11-30 사용자 결정). S8에서 [수업 종료]·[리포트 보기]로
//       오는 이동 흐름(USER_FLOW 4장)을 먼저 완성하려고 수업 이름과 안내만 보여 준다.
//       내용(많이 놓친 3구간·공감 많은 질문 — P8·P9)은 ARCHITECTURE 9장 4번 순서에서 채운다.
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import '../services/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/top_header.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.room, this.inProgress = false});

  final ClassRoom room;

  /// 수업 진행 중에 [리포트 보기]로 들어왔는가(S9.in_progress). false면 수업 종료 뒤.
  final bool inProgress;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: AppColors.blockProfessor),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TopHeader(
              blockColor: AppColors.blockProfessor,
              eyebrow: '요약 리포트',
              title: room.title,
              subtitle: inProgress ? '수업 진행 중 · 지금까지의 내용이에요' : '수업이 끝났어요',
            ),
            Padding(
              padding: const EdgeInsets.all(AppLayout.screenPaddingX),
              // TEMP: 단계 9-4에서 결론 카드·3구간 목록·질문 목록으로 바꾼다.
              child: Text(
                '리포트는 준비 중이에요',
                style: AppText.body1.copyWith(color: AppColors.inkSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
