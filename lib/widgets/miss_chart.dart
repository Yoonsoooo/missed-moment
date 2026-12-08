// ─────────────────────────────────────────────────────────────
// miss_chart.dart — 1분 단위 놓친 학생 수 막대그래프 (담당: 최윤수 — S8 전용 위젯. AGENTS 3장의 담당 확정 전 임시)
//
// DESIGN.md 7.11: 막대 폭 12·위 모서리 6, 평소 chart-base(회색), 급증이면 chart-peak(주황) + 숫자 라벨.
// 축선·격자선 없음. x축 라벨은 5분 간격만.
// 막대 높이 = 놓친 **학생 수**(누른 횟수 아님, R1). 급증 기준은 P6(miss_rules.dart isSpike).
// ─────────────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../services/miss_rules.dart';
import '../services/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

class MissChart extends StatelessWidget {
  const MissChart({super.key, required this.bars, required this.participants});

  /// 시간 순 막대(빈 구간 포함, miss_rules.dart timeline()).
  final List<MinuteBucket> bars;

  /// 참여 인원 — 급증 기준(P6)에 쓴다.
  final int participants;

  /// 그래프 높이와 x축 라벨 칸.
  static const double _height = 200;
  static const double _labelSpace = 28;

  /// x축 라벨 간격(분).
  static const int _labelEveryMinutes = 5;

  @override
  Widget build(BuildContext context) {
    final maxStudents = bars.fold<int>(0, (m, b) => math.max(m, b.students));
    // 막대가 너무 꽉 차지 않게, 급증 기준(최소 3명)보다 조금 위까지 y축을 연다.
    final maxY = math.max(maxStudents, kSpikeMinStudents) + 1.0;
    final peak = peakBucket(bars);

    return Semantics(
      label: peak == null
          ? '1분 단위 놓친 학생 수 그래프. 최근 $kChartMinutes분 동안 기록 없음'
          : '1분 단위 놓친 학생 수 그래프. 가장 많은 구간 ${hhmm(peak.minute)}, ${peak.students}명',
      child: SizedBox(
        height: _height,
        child: BarChart(
          BarChartData(
            maxY: maxY,
            alignment: BarChartAlignment.spaceAround,
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              topTitles: const AxisTitles(),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: _labelSpace,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i >= bars.length || bars[i].minute.minute % _labelEveryMinutes != 0) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      child: Text(hhmm(bars[i].minute),
                          style: AppText.tabular(AppText.caption).copyWith(color: AppColors.inkSecondary)),
                    );
                  },
                ),
              ),
            ),
            // 급증 막대 위 숫자 라벨: 툴팁을 투명 바탕으로 항상 띄우는 방식으로 그린다.
            barTouchData: BarTouchData(
              enabled: false,
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => Colors.transparent,
                tooltipPadding: EdgeInsets.zero,
                tooltipMargin: AppSpacing.s4,
                getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                  '${rod.toY.toInt()}명',
                  AppText.tabular(AppText.eyebrow).copyWith(color: AppColors.primaryText),
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < bars.length; i++)
                _group(i, bars[i].students, isSpike(bars[i].students, participants)),
            ],
          ),
        ),
      ),
    );
  }

  BarChartGroupData _group(int x, int students, bool spike) => BarChartGroupData(
        x: x,
        showingTooltipIndicators: spike ? const [0] : const [],
        barRods: [
          BarChartRodData(
            toY: students.toDouble(),
            width: AppSize.chartBarWidth,
            color: spike ? AppColors.chartPeak : AppColors.chartBase,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSize.chartBarRadius)),
          ),
        ],
      );
}
