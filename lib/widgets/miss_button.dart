// ─────────────────────────────────────────────────────────────
// miss_button.dart — ‘놓쳤어요’ 버튼 (담당: 최윤수 — S5 전용 위젯. AGENTS 3장의 담당 확정 전 임시)
//
// 앱의 주인공 버튼(DESIGN.md 7.2, 자체 확장). 모양만 그리고, 기록·타이머 같은 로직은 S5 화면이 가진다.
//   ready    : 지름 220 주황 원 + 그림자(앱에서 그림자는 이것 하나, V4)
//   cooldown : 30초 동안 옅은 주황 + 둘레 링이 줄어듦 + “✓ 기록됨 · 28초”, 눌리지 않음(R1)
//   ended    : 수업이 끝남(D2) — 회색, 눌리지 않음
// Figma 사본: 디자인 시스템 파일의 MissButton 컴포넌트.
// ─────────────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_effects.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'pressable.dart';

enum MissButtonState { ready, cooldown, ended }

class MissButton extends StatelessWidget {
  const MissButton({
    super.key,
    required this.state,
    required this.onPressed,
    this.cooldownLeft = 0,
    this.secondsLeft = 0,
    this.semanticsLabel,
  });

  final MissButtonState state;
  final VoidCallback onPressed;

  /// 쿨다운 남은 비율(1 → 0). 둘레 링 길이가 된다.
  final double cooldownLeft;

  /// 쿨다운 남은 초. “기록됨 · 28초”에 쓴다.
  final int secondsLeft;

  /// 스크린리더 문구(DESIGN 7.2 접근성). 화면이 인원 문구를 포함해 넘긴다.
  final String? semanticsLabel;

  /// 링 두께와 버튼과의 틈. Figma MissButton의 236 틀(220 + 2×8)과 같다.
  static const double _ringThickness = AppSpacing.s4;
  static const double _ringGap = AppSpacing.s4;
  static const double _outer = AppSize.missButtonDiameter + 2 * (_ringThickness + _ringGap);

  @override
  Widget build(BuildContext context) {
    final ready = state == MissButtonState.ready;
    final (Color fill, Color label) = switch (state) {
      MissButtonState.ready => (AppColors.primary, AppColors.onPrimary),
      MissButtonState.cooldown => (AppColors.primaryWeak, AppColors.onPrimary),
      MissButtonState.ended => (AppColors.surfaceMuted, AppColors.inkDisabled),
    };

    final circle = Container(
      width: AppSize.missButtonDiameter,
      height: AppSize.missButtonDiameter,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        boxShadow: ready ? AppShadow.hero : null,
      ),
      child: Text('놓쳤어요', style: AppText.title1.copyWith(color: label)),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          enabled: ready,
          label: semanticsLabel ?? '놓쳤어요',
          // excludeSemantics가 안쪽 Pressable의 ‘누르기’까지 가려서, 화면 읽기 기능용으로 여기에 다시 넣는다(N6, REVIEW R6).
          onTap: ready ? onPressed : null,
          excludeSemantics: true,
          child: SizedBox.square(
            dimension: _outer,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (state == MissButtonState.cooldown)
                  CustomPaint(
                    size: const Size.square(_outer),
                    painter: _RingPainter(progress: cooldownLeft, thickness: _ringThickness),
                  ),
                // 누르면 0.92배로 눌렸다 돌아옴(DESIGN 7.2). 쿨다운·종료 중에는 눌리지 않음.
                Pressable(
                  onTap: ready ? onPressed : null,
                  scale: AppMotion.missPressScale,
                  duration: AppMotion.missPress,
                  child: circle,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        _Status(state: state, secondsLeft: secondsLeft),
      ],
    );
  }
}

/// 버튼 아래 상태 줄. 색만으로 뜻을 전하지 않게 체크 표시 + 글자(DESIGN 4.1).
class _Status extends StatelessWidget {
  const _Status({required this.state, required this.secondsLeft});
  final MissButtonState state;
  final int secondsLeft;

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case MissButtonState.ready:
        // 높이를 비워 두면 상태가 바뀔 때 화면이 덜컹거리지 않는다.
        return SizedBox(height: AppText.body1Strong.fontSize! * AppText.body1Strong.height!);
      case MissButtonState.cooldown:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_rounded, color: AppColors.success, size: AppSpacing.s20),
            const SizedBox(width: AppSpacing.s6),
            Text('기록됨 · $secondsLeft초', style: AppText.tabular(AppText.body1Strong).copyWith(color: AppColors.success)),
          ],
        );
      case MissButtonState.ended:
        return Text('수업이 끝났어요', style: AppText.body1Strong.copyWith(color: AppColors.inkSecondary));
    }
  }
}

/// 쿨다운 링: 12시 방향부터 시계 방향으로, 남은 비율만큼 그린다.
class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.thickness});
  final double progress;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;
    final rect = Offset.zero & size;
    canvas.drawArc(rect.deflate(thickness / 2), -math.pi / 2, 2 * math.pi * progress.clamp(0, 1), false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
