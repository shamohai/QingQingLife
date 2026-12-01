import 'package:flutter/material.dart';

import '../theme/app_breakpoints.dart';

/// 主框架的导航布局选择。
///
/// - 普通设备、iPhone Duo 展开：底部导航（与改动前一致）。
/// - iPhone Duo 合上：右侧竖状态栏占用侧边 inset（≥ [AppBreakpoints.verticalBarMinInset]），
///   导航改为贴右侧竖向排列，占用该侧缺口宽度，与系统竖状态栏位置一致。
enum MainShellLayout { bottom, vertical }

abstract final class MainShellLayoutResolver {
  static MainShellLayout of(BuildContext context) {
    return AppBreakpoints.sideBarInset(context, right: true) > 0 ? MainShellLayout.vertical : MainShellLayout.bottom;
  }
}

/// 贴右侧的竖向导航栏。每个 Tab 图标在上、文字在下，竖向均匀分布。
class VerticalTabBar extends StatelessWidget {
  const VerticalTabBar({super.key, required this.width, required this.items, required this.currentIndex, required this.onTap, this.footer});

  final double width;
  final List<VerticalTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// 竖栏底部的附加按钮（如预约记录、管家服务），位于 Tab 之下
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(-2, 0))],
      ),
      child: SafeArea(
        left: false,
        right: false,
        child: Column(
          children: [
            for (int i = 0; i < items.length; i++)
              Expanded(
                child: _VerticalTabTile(item: items[i], isSelected: i == currentIndex, onTap: () => onTap(i)),
              ),
            if (footer != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: footer!),
          ],
        ),
      ),
    );
  }
}

class VerticalTabItem {
  const VerticalTabItem({required this.label, required this.selectedAsset, required this.unselectedAsset});

  final String label;
  final String selectedAsset;
  final String unselectedAsset;
}

class _VerticalTabTile extends StatelessWidget {
  const _VerticalTabTile({required this.item, required this.isSelected, required this.onTap});

  final VerticalTabItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(isSelected ? item.selectedAsset : item.unselectedAsset, width: 26, height: 26),
          const SizedBox(height: 3),
          Text(
            item.label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w400, color: isSelected ? const Color(0xFF213775) : const Color(0xFF656565)),
          ),
        ],
      ),
    );
  }
}
