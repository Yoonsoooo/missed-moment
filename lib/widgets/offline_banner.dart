// 인터넷 연결이 끊겼을 때 화면 위에 안내 띠를 보여 줘요.
// 띠를 표시할지는 이 위젯을 사용하는 화면에서 정해요.

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// 연결이 끊겼다는 문구를 남색 띠에 그려요.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.visible});

  /// true면 띠를 보여 주고, false면 공간을 차지하지 않아요.
  final bool visible;

  static const _resizeDuration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    // 휴대폰에서 '동작 줄이기'를 켰는지 알아봐요.
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return AnimatedSize(
      duration: reduceMotion ? Duration.zero : _resizeDuration,
      alignment: Alignment.topCenter,
      child: visible
          ? Semantics(
              // 화면 읽어 주기 기능이 새로 나타난 안내를 읽을 수 있게 해요.
              liveRegion: true,
              child: Container(
                // DESIGN.md 7.14: 기본 높이는 32예요.
                // 큰 글씨가 잘리지 않도록 최소 높이로 정해요.
                constraints: const BoxConstraints(minHeight: AppSpacing.s32),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s4,
                ),
                color: AppColors.ink,
                alignment: Alignment.center,
                child: Text(
                  '인터넷 연결이 끊겼어요',
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(color: AppColors.onBlockInk),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}