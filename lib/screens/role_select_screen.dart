// ─────────────────────────────────────────────────────────────
// role_select_screen.dart — S1 시작 · 역할 선택 (담당: 이은재)
//
// 앱을 켜면 처음 보이는 화면이에요(PRD F1).
//   1) 화면이 열리면 익명 로그인을 해요(이름·학번을 묻지 않음, N1).
//   2) 큰 카드 두 장 중 하나를 눌러 역할을 골라요(입력하지 않고 고르기 — DESIGN 9장).
//      학생 → S2 수업 참여 / 교수님 → S3 수업방 만들기
//   3) 로그인에 실패하면 “다시 시도” 버튼을 보여 줘요(SCREEN_STATES S1.unauthorized).
// [내 수업 목록](S4)은 Vertical Slice 범위 밖이라 단계 9에서 붙여요(USER_FLOW 5장).
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
// provider: 앱 맨 위(main.dart)에서 넣어 준 서비스를 화면 어디서든 꺼내 쓰게 해 주는 패키지예요.
import 'package:provider/provider.dart';

import '../services/services.dart';
import '../theme/app_button_size.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/app_button.dart';
import '../widgets/pressable.dart';
import '../widgets/top_header.dart';
import 'create_class_screen.dart';
import 'join_class_screen.dart';

class RoleSelectScreen extends StatefulWidget {
  const RoleSelectScreen({super.key});

  @override
  State<RoleSelectScreen> createState() => _RoleSelectScreenState();
}

class _RoleSelectScreenState extends State<RoleSelectScreen> {
  /// 로그인한 익명 ID. 로그인이 끝나기 전에는 null이라 카드를 누를 수 없어요.
  String? _uid;

  /// 로그인에 실패했는가. true면 “다시 시도” 안내를 보여 줘요.
  bool _failed = false;

  // initState: 화면이 처음 만들어질 때 딱 한 번 불려요. 여기서 로그인을 시작해요.
  @override
  void initState() {
    super.initState();
    _signIn();
  }

  // async / await: 시간이 걸리는 일(로그인)을 기다렸다가 다음 줄을 실행해요.
  // 기다리는 동안 화면은 멈추지 않아요.
  Future<void> _signIn() async {
    setState(() => _failed = false);
    try {
      // context.read<AuthService>(): main.dart에서 넣어 둔 로그인 서비스를 꺼내요.
      final uid = await context.read<AuthService>().signInAnonymously();
      // mounted: 기다리는 동안 사용자가 화면을 떠났으면 false. 떠난 화면은 고치지 않아요.
      if (!mounted) return;
      setState(() => _uid = uid);
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  // Navigator.push: 새 화면을 지금 화면 위에 쌓아요. 뒤로 가기를 누르면 이 화면으로 돌아와요(USER_FLOW 4장).
  void _goStudent() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => JoinClassScreen(studentId: _uid!)));

  void _goProfessor() =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => CreateClassScreen(ownerId: _uid!)));

  @override
  Widget build(BuildContext context) {
    final ready = _uid != null;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Expanded + SingleChildScrollView: 머리까지 함께 스크롤돼서, 화면이 낮거나
          // 글씨를 크게 키워도(200%) 넘치지 않아요(N6).
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 앱의 가치를 먼저 한 줄로 보여 줘요(DESIGN 8장, 9장 “가치 먼저”).
                  const TopHeader(blockColor: AppColors.blockNeutral, eyebrow: '놓친순간', title: '놓친 순간을 버튼 하나로 남겨요'),
                  Padding(
                    padding: const EdgeInsets.all(AppLayout.screenPaddingX),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_failed) ...[_SignInError(onRetry: _signIn), const SizedBox(height: AppSpacing.s24)],
                        _RoleCard(
                          title: '학생으로 참여',
                          // TODO(은재): 카드 설명 문구를 해요체로 더 짧게 다듬어 보세요(DESIGN 9장 — 한 줄 20자 안팎).
                          description: '교수님이 알려준 코드로 들어가요',
                          icon: Icons.school_outlined,
                          onTap: ready ? _goStudent : null,
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        _RoleCard(
                          title: '교수님으로 수업방 만들기',
                          description: '코드를 만들어 학생들에게 보여 줘요',
                          icon: Icons.co_present_outlined,
                          onTap: ready ? _goProfessor : null,
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        // 익명 안심 문구(PRD N1, DESIGN 3장 원칙 4).
                        Text(
                          '이름은 저장되지 않아요',
                          textAlign: TextAlign.center,
                          style: AppText.caption.copyWith(color: AppColors.inkSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 역할 카드 한 장. 카드 전체가 버튼이에요(DESIGN 8장 “카드 전체가 버튼”).
class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.title, required this.description, required this.icon, required this.onTap});
  final String title;
  final String description;
  final IconData icon;

  /// null이면 아직 로그인 전이라 누를 수 없어요(흐리게 보여요).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title. $description',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        // Opacity: 투명도. 로그인 전에는 반쯤 흐리게 보여요.
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          // 카드: 흰 바탕 + 1px 선 + 모서리 20 + 안쪽 20, 그림자 없음(DESIGN 7.9).
          child: Container(
            padding: const EdgeInsets.all(AppLayout.cardPadding),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.hairline, width: AppSize.borderThin),
            ),
            child: Row(
              children: [
                Icon(icon, size: AppSize.listLeading, color: AppColors.ink),
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppText.title3.copyWith(color: AppColors.ink)),
                      const SizedBox(height: AppSpacing.s4),
                      Text(description, style: AppText.body2.copyWith(color: AppColors.inkSecondary)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.inkSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 로그인 실패 안내 + [다시 시도] (SCREEN_STATES S1.unauthorized).
class _SignInError extends StatelessWidget {
  const _SignInError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('연결을 확인하고 다시 시도해 주세요', style: AppText.body1.copyWith(color: AppColors.danger)),
        const SizedBox(height: AppSpacing.s12),
        AppButton(label: '다시 시도', onPressed: onRetry, size: AppButtonSize.large),
      ],
    );
  }
}
