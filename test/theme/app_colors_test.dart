// ─────────────────────────────────────────────────────────────
// app_colors_test.dart — 색 토큰 테스트
//
// 확인하는 것:
//   1) 색 값이 DESIGN.md에 적힌 값과 같은가
//   2) 실제로 함께 쓰는 "글자색 + 바탕색" 조합이 접근성 대비 기준을 넘는가
//
// C1~C6 표시가 붙은 테스트:
//   2026-11-11 단계 3에서 재 보니 기준에 못 미치던 조합이에요.
//   사용자 확인으로 색을 바꿨고(DESIGN 10.1), 이제 모두 통과해야 해요.
//   다시 실패하면 색을 되돌리지 말고 원인을 찾아 주세요. 테스트를 지우지 마세요(AGENTS.md 10장).
//
// 실행: flutter test test/theme
// ─────────────────────────────────────────────────────────────

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/theme/app_colors.dart';

import 'contrast.dart';

/// 대비 검사 한 줄: 글자(또는 그림)색, 바탕색, 기준, 쓰임.
class _Pair {
  const _Pair(this.fg, this.bg, this.min, this.use);
  final Color fg;
  final Color bg;
  final double min;
  final String use;
}

void main() {
  group('색 값이 DESIGN.md와 같다', () {
    test('브랜드·글자·표면 색', () {
      expect(AppColors.primary, const Color(0xFFE8672A));
      expect(AppColors.onPrimary, const Color(0xFF14213D));
      expect(AppColors.ink, const Color(0xFF14213D));
      expect(AppColors.canvas, const Color(0xFFF7F6F2));
      expect(AppColors.surface, const Color(0xFFFFFFFF));
      expect(AppColors.blockStudent, const Color(0xFFFBE3D6));
      expect(AppColors.blockProfessor, const Color(0xFFE3ECFB));
    });

    test('급증 막대는 행동 색과 같은 주황 하나만 쓴다', () {
      expect(AppColors.chartPeak, AppColors.primary);
    });

    test('대비 보정 C1~C6 값 (DESIGN 10.1)', () {
      expect(AppColors.primaryText, const Color(0xFFA63F14)); // C1
      expect(AppColors.danger, const Color(0xFFD22030)); // C3 TDS red700
      expect(AppColors.success, const Color(0xFF027648)); // C4 TDS green900
      expect(AppColors.chartBase, const Color(0xFF8B95A1)); // C5 TDS grey500
      expect(AppColors.inputBorder, const Color(0xFF6B7684)); // C6 TDS grey600
    });
  });

  group('대비 기준 (WCAG 2.1, DESIGN 10장)', () {
    const pairs = <_Pair>[
      // ── 통과해야 하는 조합 ──
      _Pair(AppColors.onPrimary, AppColors.primary, 4.5, '주황 버튼 위 남색 글자'),
      _Pair(AppColors.primaryText, AppColors.surface, 4.5, '흰 바탕 주황 글자·링크'),
      _Pair(AppColors.primaryText, AppColors.canvas, 4.5, '화면 바탕 주황 글자'),
      _Pair(AppColors.primaryText, AppColors.primaryWeak, 4.5, 'weak 버튼 글자'),
      _Pair(AppColors.ink, AppColors.canvas, 4.5, '본문'),
      _Pair(AppColors.ink, AppColors.blockStudent, 4.5, '학생 블록 제목'),
      _Pair(AppColors.ink, AppColors.blockProfessor, 4.5, '교수 블록 제목'),
      _Pair(AppColors.inkSecondary, AppColors.canvas, 4.5, '보조 설명'),
      _Pair(AppColors.inkSecondary, AppColors.blockStudent, 4.5, '학생 블록 보조 설명'),
      _Pair(AppColors.inkSecondary, AppColors.blockProfessor, 4.5, '교수 블록 보조 설명'),
      _Pair(AppColors.inkSecondary, AppColors.surfaceMuted, 4.5, '익명 배지 글자'),
      _Pair(AppColors.onBlockInk, AppColors.blockInk, 4.5, '결론 카드 흰 글자'),
      _Pair(AppColors.surface, AppColors.ink, 4.5, '토스트 흰 글자'),
      _Pair(AppColors.primary, AppColors.canvas, 3.0, '놓쳤어요 원 vs 화면 바탕(그림 요소)'),
      _Pair(AppColors.chartPeak, AppColors.surface, 3.0, '급증 막대 vs 카드(그림 요소)'),
      _Pair(AppColors.primary, AppColors.surface, 3.0, '포커스 테두리 2px(그림 요소)'),

      // ── 2026-11-11 대비 보정으로 통과하게 된 조합 (C번호는 DESIGN.md 10.1) ──
      _Pair(AppColors.primaryText, AppColors.blockStudent, 4.5, 'C1 학생 블록 eyebrow·급증 배지'),
      _Pair(AppColors.primaryText, AppColors.blockProfessor, 4.5, 'C1 교수 블록 eyebrow'),
      _Pair(AppColors.inkSecondary, AppColors.surface, 4.5, 'C2 시간·캡션 글자(카드) — ink-secondary 사용'),
      _Pair(AppColors.inkSecondary, AppColors.canvas, 4.5, 'C2 시간·캡션 글자(화면) — ink-secondary 사용'),
      _Pair(AppColors.danger, AppColors.surface, 4.5, 'C3 오류 글자(입력칸)'),
      _Pair(AppColors.danger, AppColors.canvas, 4.5, 'C3 오류 글자(화면)'),
      _Pair(AppColors.onDanger, AppColors.danger, 4.5, 'C3 danger 버튼 흰 글자'),
      _Pair(AppColors.success, AppColors.surface, 4.5, 'C4 기록됨 글자(카드)'),
      _Pair(AppColors.success, AppColors.canvas, 4.5, 'C4 기록됨 글자(화면)'),
      _Pair(AppColors.chartBase, AppColors.surface, 3.0, 'C5 평소 막대 vs 카드'),
      _Pair(AppColors.inputBorder, AppColors.surface, 3.0, 'C6 입력칸 테두리 vs 입력칸 안'),
      _Pair(AppColors.inputBorder, AppColors.canvas, 3.0, 'C6 입력칸 테두리 vs 화면 바탕'),
    ];

    for (final p in pairs) {
      test('${p.use} ≥ ${p.min}:1', () {
        final ratio = contrastRatio(p.fg, p.bg);
        expect(
          ratio,
          greaterThanOrEqualTo(p.min),
          reason: '${p.use}: ${ratio.toStringAsFixed(2)}:1',
        );
      });
    }

    test('C2: ink-tertiary는 어떤 바탕 위에서도 글자 기준(4.5)에 못 미친다 — 그래서 글자에 쓰지 않는다', () {
      // 이 테스트는 "왜 글자에 inkTertiary를 쓰면 안 되는지"를 기록해 둔 거예요.
      for (final bg in [AppColors.surface, AppColors.canvas]) {
        expect(contrastRatio(AppColors.inkTertiary, bg), lessThan(4.5));
      }
    });
  });
}
