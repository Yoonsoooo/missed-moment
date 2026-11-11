// ─────────────────────────────────────────────────────────────
// contrast.dart — 두 색의 "명암 대비"를 계산하는 도우미 (테스트 전용)
//
// 왜 필요한가:
//   글자가 바탕과 너무 비슷한 색이면 잘 안 보여요. 국제 접근성 기준(WCAG 2.1)은
//   보통 글자 4.5:1, 큰 글자·버튼 테두리·그래프 막대 같은 그림 요소 3:1 이상을 요구해요.
//   DESIGN.md 10장도 이 기준을 지키기로 했어요.
//
// 계산 방법(WCAG 공식):
//   1) 색마다 "밝기(상대 휘도)"를 0~1로 구함 — Flutter의 computeLuminance()가 해 줘요
//   2) (밝은 쪽 + 0.05) ÷ (어두운 쪽 + 0.05)
// ─────────────────────────────────────────────────────────────

import 'package:flutter/painting.dart';

/// 두 색의 대비 비율. 1(완전히 같음) ~ 21(검정과 흰색).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}
