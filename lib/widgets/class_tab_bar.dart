// 학생 수업 화면 아래에 수업 중, 내 기록, 질문 탭을 보여 줘요.
// 어떤 탭이 보이고 선택되는지는 이 위젯을 사용하는 화면에서 정해요.

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// 탭 하나에 표시할 이름, 아이콘, 선택 상태와 누를 때 할 일이에요.
class ClassTabItem {
  const ClassTabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
}

/// DESIGN.md 7.13 규격대로 학생 수업의 하단 탭 바를 그려요.
class ClassTabBar extends StatelessWidget {
  const ClassTabBar({super.key, required this.items});

  /// 화면이 전달하는 탭이에요. 수업이 끝나면 두 개만 받을 수 있어요.
  final List<ClassTabItem> items;

  static const double _minBarHeight = 56;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.hairline, width: AppSize.borderThin),
          ),
        ),
        // SafeArea는 휴대폰 하단의 홈 표시줄에 탭이 겹치지 않게 해요.
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minBarHeight),
            child: Row(
              children: [
                for (final item in items) Expanded(child: _buildTab(item)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(ClassTabItem item) {
    final color = item.selected ? AppColors.ink : AppColors.inkSecondary;
    return Semantics(
      container: true,
      button: true,
      selected: item.selected,
      label: '${item.label} 탭',
      // 화면 읽기 기능으로 눌러도 손으로 누를 때와 같은 일을 해요.
      onTap: item.onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: item.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s4,
              vertical: AppSpacing.s6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.icon, size: AppSpacing.s24, color: color),
                Text(
                  item.label,
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(
                    color: color,
                    fontWeight: item.selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}