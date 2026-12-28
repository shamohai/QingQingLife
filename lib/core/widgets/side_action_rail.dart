import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../app/theme/app_colors.dart';

/// 右侧竖栏中的一个操作按钮。
class SideRailAction {
  const SideRailAction({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
}

/// 右侧竖栏按钮的统一底色：浅色模式用藏青色（AppColors.primary），暗色模式用半透明黑底。
///
/// 返回、分享、管家服务、预约记录等竖栏按钮都应使用它，保证同一竖列颜色一致。
Color railButtonColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark ? const Color(0x4D000000) : AppColors.primary;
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

  /// 竖栏按钮组的推荐起始高度。
  ///
  /// `SideToolbar.topOf` 只避开 iOS 上报的遮挡区：
  /// - 折叠态：实测位置正好，保持 [SideToolbar.topOf] 的默认间隙；
  /// - 展开态：状态图标区更高，额外补 [_expandedExtraTop]，避免返回按钮被 Wi-Fi 图标压住。
  static double railTopOf(BuildContext context) {
    final top = SideToolbar.topOf(context);
    final expanded = context.windowSize.width >= DuoBreakpoints.medium;
    return expanded ? top + _expandedExtraTop : top;
  }

  /// 展开态在默认间隙之外额外补的高度。
  static const double _expandedExtraTop = 12;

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
            // 保持 iphone_duo 默认的 44（Apple 最小点击目标），不要改小
            iconSize: 20,
            backgroundColor: railButtonColor(context),
            foregroundColor: Colors.white,
          ),
      ],
      child: child,
    );
  }
}
