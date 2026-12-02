import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

/// 右侧竖栏中的一个操作按钮。
class SideRailAction {
  const SideRailAction({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
}

/// 页面的右侧操作列（返回、分享等）。
///
/// 基于 iphone_duo 的 [SideToolbar]：竖栏存在时把按钮放进竖栏，顶部位置由系统 occlusion 计算；
/// 竖栏不存在时原样返回 [child]，不占位。
class SideActionRail extends StatelessWidget {
  const SideActionRail({super.key, required this.actions, required this.child, this.top});

  final List<SideRailAction> actions;

  /// 页面内容；竖栏模式下按钮浮在竖栏中，内容区由 iphone_duo 的 EdgeBleed 系列让开竖栏。
  final Widget child;

  /// 按钮组起始距顶部高度；为 null 时由 iphone_duo 的 SideToolbar.topOf 根据系统 occlusion 计算，
  /// 避开竖栏顶部的时间与 Wifi 状态图标。仅在需要强制覆盖时传入。
  final double? top;

  @override
  Widget build(BuildContext context) {
    return SideToolbar(
      top: top,
      spacing: 8,
      items: [
        for (final action in actions)
          SideToolbarButton(
            icon: Icon(action.icon),
            tooltip: action.tooltip,
            onPressed: action.onTap,
            size: 36,
            iconSize: 20,
            backgroundColor: const Color(0x4D000000),
            foregroundColor: Colors.white,
          ),
      ],
      child: child,
    );
  }
}
