/// 计算地址选择类底部弹层的高度。
///
/// 高度随内容自适应：可见内容区最小占屏幕高度的 50%（另加底部系统导航栏高度 [bottomInset]，
/// 避免系统栏吃掉 50% 配额导致肉眼看着不足一半），最大占 80%（且不超过顶部安全区以下可用高度），
/// 超出后由弹层内部列表滚动。
double resolveAdaptiveSheetHeight({
  required double screenHeight,
  required double topInset,
  required double contentHeight,
  double bottomInset = 0,
  double minRatio = 0.5,
  double maxRatio = 0.8,
  double topGap = 16,
}) {
  final screenMax = screenHeight * maxRatio;
  final availableMax = screenHeight - topInset - topGap;
  final maxHeight = screenMax < availableMax ? screenMax : availableMax;
  final upper = maxHeight < 0 ? 0.0 : maxHeight;
  final minHeight = screenHeight * minRatio + bottomInset;
  final lower = minHeight < upper ? minHeight : upper;
  if (contentHeight < lower) return lower;
  if (contentHeight > upper) return upper;
  return contentHeight;
}
