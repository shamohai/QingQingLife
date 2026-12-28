import 'package:flutter/widgets.dart';
import 'package:iphone_duo/iphone_duo.dart';

/// 青轻生活响应式屏幕断点规范（基于 Material 3 Adaptive 断点标准）
///
/// 数值与 iphone_duo 官方 [DuoBreakpoints] / [WindowClass] 保持一致，直接复用其常量。
abstract final class AppBreakpoints {
  /// 紧凑屏上限断点（手机竖屏 / 折叠屏折叠态），即 [DuoBreakpoints.medium]
  static const double compact = DuoBreakpoints.medium;

  /// 中等屏上限断点（折叠屏展开态 / 小平板），即 [DuoBreakpoints.expanded]
  static const double medium = DuoBreakpoints.expanded;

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

  /// 是否为阔直板手机（竖直持握、屏幕比常规狭长手机更宽，如 16:10、16:9、3:2 等）。
  ///
  /// 用于给首页热门兑换、每月权益、积分商城热门商品与分类列表分配介于普通手机与大屏展开态之间的适当尺寸。
  ///
  /// 注意：这里 **不能** 用 `size.shortestSide >= AppBreakpoints.compact` 作为上限。
  /// 16:10 模拟器（如 1320×2120 物理、dpr 2.0 → 660×1060dp）宽度 660 已越过 600，
  /// 会连同平板一起被排除，导致阔直板分支永远不生效。
  /// 上限改由 [TwoPane.fits]（宽度 ≥ 840 的展开态）承担，600–840 这一段正是阔直板要覆盖的区间。
  static bool isWideSlabPhone(BuildContext context) {
    // 折叠屏展开态 / 平板横屏等大屏走 expanded 尺寸，优先排除
    if (TwoPane.fits(context)) return false;

    final size = MediaQuery.sizeOf(context);

    // 1. 仅竖屏
    if (size.height < size.width) return false;

    // 2. 竖屏高宽比，分两档：
    //    - 宽度 ≥ 400：高宽比 < 1.75，涵盖 16:10 = 1.60、华为 Pura X View / 星芒 O1 Pro = 1.69、3:2 = 1.50；
    //      16:9 = 1.78 与现代 19.5:9 ≈ 2.17、20:9 ≈ 2.22 均不命中，按普通手机展示
    //    - 宽度 < 400（如 360 宽的小屏）：高宽比 < 1.7，只放行 16:10 这类更宽的屏（如 360×579，1.61），
    //      排除 360×640 的 16:9 老机型（1.78）。老机型放大卡片后右侧文字与按钮会更挤
    final ratio = size.height / size.width;
    if (size.width < 400) return ratio < 1.7;
    return ratio < 1.75;
  }
}

/// [BuildContext] 快捷扩展
extension AppBreakpointsX on BuildContext {
  /// 快捷判断当前上下文是否处于阔直板手机形态
  bool get isWideSlabPhone => AppBreakpoints.isWideSlabPhone(this);
}
