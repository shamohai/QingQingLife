import 'dart:ui' show DisplayFeature, DisplayFeatureType;

import 'package:flutter/material.dart';

import '../../app/router/main_shell_scope.dart';
import '../../app/theme/app_breakpoints.dart';

/// 折叠屏响应式包装组件，统一处理以下三件事：
///
/// - 侧边竖状态栏（iPhone Duo 合上）：左右任一侧占用 inset ≥ 阈值时，内容让开该侧。
///   判断统一经由 [AppBreakpoints.sideBarInset]。
/// - Android 竖向铰链/折痕：内容只保留在较宽的一侧，不跨越中缝。
/// - 大屏：应用最大宽度 [maxContentWidth] 并水平居中。
class FoldableHingeAvoidance extends StatelessWidget {
  const FoldableHingeAvoidance({super.key, required this.child, this.maxContentWidth = AppBreakpoints.maxContentWidth});

  final Widget child;

  /// 最大内容宽度约束，默认为 [AppBreakpoints.maxContentWidth]
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    // 竖栏模式下 Tab 内容区已让出竖栏宽度（MainShellScope），这里不再重复扣除
    final inVerticalShell = MainShellScope.hasVerticalBarOf(context);
    final leftInset = inVerticalShell ? 0.0 : AppBreakpoints.sideBarInset(context, right: false);
    final rightInset = inVerticalShell ? 0.0 : AppBreakpoints.sideBarInset(context, right: true);

    Widget content = Padding(
      padding: EdgeInsets.only(left: leftInset, right: rightInset),
      child: child,
    );

    final split = _verticalSplitFeature(context);
    if (split != null) {
      final screenWidth = MediaQuery.sizeOf(context).width;
      final leftWidth = split.bounds.left;
      final rightWidth = screenWidth - split.bounds.right;
      // 保留较宽的一侧：左侧较宽时，右侧留出中缝及右屏空间；反之亦然
      content = Padding(
        padding: leftWidth >= rightWidth ? EdgeInsets.only(right: screenWidth - split.bounds.left) : EdgeInsets.only(left: split.bounds.right),
        child: content,
      );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth),
        child: content,
      ),
    );
  }

  /// 竖向分割的硬件特性（铰链 hinge 或折痕 fold）。
  /// 只订阅 displayFeatures，避免其他 MediaQuery 字段变化触发无关重建。
  /// 水平分割的 fold（高度有值）不处理。没有时返回 null。
  static DisplayFeature? _verticalSplitFeature(BuildContext context) {
    for (final feature in MediaQuery.displayFeaturesOf(context)) {
      final isSplitType = feature.type == DisplayFeatureType.hinge || feature.type == DisplayFeatureType.fold;
      if (isSplitType && feature.bounds.width > 0) {
        return feature;
      }
    }
    return null;
  }
}
