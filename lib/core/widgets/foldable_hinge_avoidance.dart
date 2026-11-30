import 'package:flutter/material.dart';

import '../../app/theme/app_breakpoints.dart';
import '../utils/foldable_helper.dart';

/// 折叠屏响应式包装组件
/// - 合上（iPhone Duo 外屏）：右侧竖状态栏占用侧边安全区，内容在该侧让开
///   （判断依据为 viewPadding 侧边 inset ≥ [AppBreakpoints.verticalBarMinInset]）
/// - 展开或大屏：应用最大宽度约束 [maxContentWidth] 并水平居中
/// - Android 竖向铰链/折痕：内容只保留在较宽的一侧，不跨越中缝
class FoldableHingeAvoidance extends StatelessWidget {
  final Widget child;

  /// 最大内容宽度约束，默认为 [AppBreakpoints.maxContentWidth]
  final double maxContentWidth;

  const FoldableHingeAvoidance({super.key, required this.child, this.maxContentWidth = AppBreakpoints.maxContentWidth});

  @override
  Widget build(BuildContext context) {
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final screenWidth = MediaQuery.sizeOf(context).width;

    // iPhone Duo 合上时的竖状态栏：某一侧 inset 足够大即让开该侧
    final leftInset = viewPadding.left >= AppBreakpoints.verticalBarMinInset ? viewPadding.left : 0.0;
    final rightInset = viewPadding.right >= AppBreakpoints.verticalBarMinInset ? viewPadding.right : 0.0;

    Widget content = Padding(
      padding: EdgeInsets.only(left: leftInset, right: rightInset),
      child: child,
    );

    // Android 竖向铰链：保留较宽的一侧
    final split = FoldableHelper.getVerticalSplitFeature(context);
    if (split != null) {
      final leftWidth = split.bounds.left;
      final rightWidth = screenWidth - split.bounds.right;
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
}
