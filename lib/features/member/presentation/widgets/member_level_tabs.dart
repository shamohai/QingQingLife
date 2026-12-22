import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../app/theme/app_spacing.dart';
import '../providers/member_level_provider.dart';

/// 会员详情页 - 等级页签（横向滚动 / 宽屏均分）
///
/// 设计稿：人之德/家之德/国之德/天之德/顾问级，
/// 选中项白字加粗 + 白色短横线指示，未选中项半透明白字。
/// 宽屏（折叠屏展开或 iPhone Duo 展开）：间隔均分。
/// 正常手机：横向滚动。
class MemberLevelTabs extends StatelessWidget {
  final List<MemberLevelOption> levels;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const MemberLevelTabs({super.key, required this.levels, required this.selectedIndex, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isExpanded = TwoPane.fits(context) || constraints.maxWidth >= DuoBreakpoints.medium;

        if (isExpanded) {
          return SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: List.generate(levels.length, (index) {
                  return Expanded(
                    child: _LevelTab(name: levels[index].name, selected: index == selectedIndex, onTap: () => onSelect(index)),
                  );
                }),
              ),
            ),
          );
        } else {
          return SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: levels.length,
              separatorBuilder: (_, _) => const SizedBox(width: 24),
              itemBuilder: (context, index) {
                return _LevelTab(name: levels[index].name, selected: index == selectedIndex, onTap: () => onSelect(index));
              },
            ),
          );
        }
      },
    );
  }
}

/// 单个等级页签：文字 + 底部短横线指示，`GestureDetector` 不透明命中整个自身区域。
class _LevelTab extends StatelessWidget {
  final String name;
  final bool selected;
  final VoidCallback onTap;

  const _LevelTab({required this.name, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: selected ? 15 : 14,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              color: selected ? Colors.white : const Color(0xCCFFFFFF),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: 18,
            height: 3,
            decoration: BoxDecoration(color: selected ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(2)),
          ),
        ],
      ),
    );
  }
}
