import 'package:flutter/widgets.dart';
import 'package:iphone_duo/iphone_duo.dart';

/// 青轻生活响应式屏幕断点规范（基于 Material 3 Adaptive 断点标准）
abstract final class AppBreakpoints {
  /// 紧凑屏上限断点（手机竖屏 / 折叠屏折叠态）
  static const double compact = 600.0;

  /// 中等屏上限断点（折叠屏展开态 / 小平板）
  static const double medium = 840.0;

  /// 大屏最大内容显示宽度（超过后居中，避免无限制水平延伸）
  static const double maxContentWidth = medium;

  /// iPhone Duo 合上时，右侧竖状态栏占用的侧边安全区最小值。
  /// 普通 iPhone 横屏时灵动岛一侧约 59–62pt，低于此值不会误判。
  static const double verticalBarMinInset = 72.0;

  /// 侧边竖状态栏占用的宽度（iPhone Duo 合上）；未达阈值返回 0。
  /// 全项目所有“让开竖栏”的判断统一经由这里，阈值只保留一处。
  static double sideBarInset(BuildContext context, {required bool right}) {
    // 统一以 iphone_duo 的 EdgeBleed 为准（含 EdgeBleedArea 内的取值），阈值只在此处判断一次
    final sides = EdgeBleed.sides(context);
    final inset = right ? sides.right : sides.left;
    return inset >= verticalBarMinInset ? inset : 0.0;
  }

  /// 是否处于 iPhone Duo 右侧竖栏模式（小屏或大屏右侧有竖栏，即 Case 1 与 Case 2）。
  ///
  /// 判定源自 iphone_duo 的 [BarEdgeScope]（`DuoScope` 已在 navigator 之上读取窗口 inset），
  /// 不经过 `MediaQuery.padding`：即使 Header / BottomBar 已被 `SafeArea` 让开，仍能识别竖栏。
  /// 状态栏回到顶部（Case 3）或普通安卓 / 苹果手机返回 false。
  static bool hasRightSidebar(BuildContext context) => context.barEdge == BarEdge.right;

  /// 根据可用宽度返回网格列数。宽度应取父容器实际约束（LayoutBuilder 的 maxWidth）。
  static int getGridCrossAxisCountByWidth(double width, {int compactCount = 2, int mediumCount = 3, int expandedCount = 4}) {
    if (width < compact) return compactCount;
    if (width < medium) return mediumCount;
    return expandedCount;
  }
}
