// ─────────────────────────────────────────────────────────────
// create_class_screen.dart — S3 수업방 만들기 (담당: 이은재)
//
// 교수님이 수업 이름을 쓰고 6자리 코드를 받는 화면이에요(PRD F2). 두 단계로 바뀌어요.
//   ① 이름 쓰기: 큰 글자 입력칸(hero). 비어 있으면 [수업방 만들기]가 꺼져 있어요. 최대 30자(P1).
//   ② 코드 받기: 6자리 코드를 크게 보여 주고 [복사]. [수업 시작]을 누르면 S8 대시보드로 “교체”(N1).
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
// services.dart: 클립보드(복사하기) 기능이 들어 있는 Flutter 기본 라이브러리예요.
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/models.dart';
import '../services/services.dart';
import '../theme/app_button_size.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/app_toast.dart';
import '../widgets/top_header.dart';
import 'dashboard_screen.dart';

class CreateClassScreen extends StatefulWidget {
  const CreateClassScreen({super.key, required this.ownerId});

  /// S1에서 받은 교수님의 익명 ID.
  final String ownerId;

  @override
  State<CreateClassScreen> createState() => _CreateClassScreenState();
}

class _CreateClassScreenState extends State<CreateClassScreen> {
  /// 수업 이름 입력칸의 글자를 담는 리모컨.
  final _name = TextEditingController();

  /// 만드는 중인가(S3.creating). true면 버튼에 점 3개, 입력칸 잠김.
  bool _creating = false;

  /// 만들어진 수업. null이면 ① 이름 쓰기 단계, 값이 있으면 ② 코드 받기 단계예요.
  ClassRoom? _room;

  /// 만들기 실패 문구.
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// 앞뒤 공백을 뺀 이름이 있어야 만들 수 있어요(S3.name_typing “앞뒤 공백 제거 후 판단”).
  bool get _canCreate => _name.text.trim().isNotEmpty && !_creating;

  Future<void> _create() async {
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final room = await context.read<ClassService>().createClass(title: _name.text, ownerId: widget.ownerId);
      if (!mounted) return;
      setState(() => _room = room);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = '수업방을 만들지 못했어요. 다시 시도해 주세요');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: _room!.code));
    if (!mounted) return;
    showAppToast(context, '코드를 복사했어요');
  }

  void _start() =>
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => DashboardScreen(initialRoom: _room!)));

  @override
  Widget build(BuildContext context) {
    final room = _room;
    return Scaffold(
      appBar: AppBar(backgroundColor: AppColors.blockProfessor),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 머리까지 함께 스크롤 — 키보드가 올라와 화면이 낮아져도 넘치지 않아요(N6).
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TopHeader(
                    blockColor: AppColors.blockProfessor,
                    eyebrow: '교수 모드',
                    title: '수업방 만들기',
                    subtitle: room == null ? '수업 이름을 쓰면 코드가 생겨요' : '학생들에게 이 코드를 보여 주세요',
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppLayout.screenPaddingX,
                      AppLayout.sectionGap,
                      AppLayout.screenPaddingX,
                      AppSpacing.s16,
                    ),
                    child: room == null ? _buildNameStep() : _CodeReady(room: room, onCopy: _copyCode),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.screenPaddingX,
                0,
                AppLayout.screenPaddingX,
                AppLayout.bottomCtaMargin,
              ),
              // 화면당 fill 버튼은 하나(DESIGN 7.1) — 단계마다 하나만 보여요.
              child: room == null
                  ? AppButton(
                      label: '수업방 만들기',
                      expand: true,
                      loading: _creating,
                      onPressed: _canCreate ? _create : null,
                    )
                  : AppButton(label: '수업 시작', expand: true, onPressed: _start),
            ),
          ),
        ],
      ),
    );
  }

  /// ① 이름 쓰기 단계.
  Widget _buildNameStep() {
    final atLimit = _name.text.length >= kMaxClassTitleLength;
    return AppTextField(
      controller: _name,
      variant: AppTextFieldVariant.hero,
      label: '수업 이름',
      // TODO(은재): 안내 예시 수업 이름을 우리 학과 과목명으로 바꿔 보세요.
      hint: '앱프로그래밍',
      maxLength: kMaxClassTitleLength,
      enabled: !_creating,
      autofocus: true,
      errorText: _error,
      // 30자에 닿으면 안내(S3.name_typing).
      helperText: atLimit ? '$kMaxClassTitleLength자까지 쓸 수 있어요' : null,
      // 글자가 바뀔 때마다 화면을 다시 그려서 버튼을 켜고 끄고, 30자 안내를 갱신해요.
      onChanged: (_) {
        // 입력을 고치면 오류 문구를 지우고 화면을 다시 그려요.
        setState(() {
          _error = null;
        });
      },
      onSubmitted: (value) {
        // 이미 수업방을 만들고 있으면 한 번 더 요청하지 않아요.
        if (_creating) return;

        // 앞뒤 공백을 지운 뒤 글자가 하나도 없는지 확인해요.
        if (value.trim().isEmpty) {
          setState(() {
            _error = '수업 이름을 입력해 주세요';
          });
          return; // 여기서 끝내서 아래의 _create()를 실행하지 않아요.
        }

        _create();
      },
    );
  }
}

/// ② 코드 받기 단계: 수업 이름 + 6자리 코드(크게, 고정폭) + [복사] (S3.code_ready).
class _CodeReady extends StatelessWidget {
  const _CodeReady({required this.room, required this.onCopy});
  final ClassRoom room;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(room.title, style: AppText.title3.copyWith(color: AppColors.ink)),
        const SizedBox(height: AppSpacing.s16),
        Row(
          children: [
            // 숫자는 고정폭(tabular) — 자릿수가 흔들리지 않게(DESIGN 5장).
            Semantics(
              label: '수업 코드 ${room.code.split('').join(' ')}',
              excludeSemantics: true,
              child: Text(room.code, style: AppText.tabular(AppText.display).copyWith(color: AppColors.ink)),
            ),
            const SizedBox(width: AppSpacing.s16),
            AppButton(label: '복사', size: AppButtonSize.small, variant: AppButtonVariant.weak, onPressed: onCopy),
          ],
        ),
      ],
    );
  }
}
