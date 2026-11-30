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

  /// 根据可用宽度返回网格列数。宽度应取父容器实际约束（LayoutBuilder 的 maxWidth）。
  static int getGridCrossAxisCountByWidth(double width, {int compactCount = 2, int mediumCount = 3, int expandedCount = 4}) {
    if (width < compact) return compactCount;
    if (width < medium) return mediumCount;
    return expandedCount;
  }
}
