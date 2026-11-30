import 'dart:ui';

import 'package:flutter/widgets.dart';

/// 折叠屏与双屏（Surface Duo / Galaxy Z Fold 等）硬件特性识别工具
/// 仅依赖 Flutter 原生 MediaQuery.displayFeatures，不引入第三方包。
abstract final class FoldableHelper {
  /// 获取竖向分割的硬件特性（物理铰链 hinge 或屏幕折痕 fold）。
  /// 只订阅 displayFeatures，避免其他 MediaQuery 字段变化触发无关重建。
  /// 没有竖向分割特性时返回 null（例如 iPhone、普通手机与平板）。
  static DisplayFeature? getVerticalSplitFeature(BuildContext context) {
    for (final feature in MediaQuery.displayFeaturesOf(context)) {
      final isSplitType = feature.type == DisplayFeatureType.hinge || feature.type == DisplayFeatureType.fold;
      // 竖向分割：区域宽度大于 0（水平分割的 fold 高度不处理）
      if (isSplitType && feature.bounds.width > 0) {
        return feature;
      }
    }
    return null;
  }
}
