import 'package:flutter/material.dart';

import '../../app/theme/app_breakpoints.dart';
import '../../app/theme/app_spacing.dart';

/// 为 Header / BottomBar 在 iPhone Duo 右侧竖栏模式下（Case 1 & Case 2）提供与 Body 边距对齐的容器包装。
///
/// - 当处于 iPhone Duo 侧边栏模式（[AppBreakpoints.hasRightSidebar] 为 true）时：
///   自动在左右施加与页面 Body 一致的边距（默认 [AppSpacing.compactPageMargin] = 10dp），
///   避免 Header / BottomBar 横向通栏比 Body 卡片宽出一块；
/// - 当处于普通手机或 Case 3（状态栏转至顶部）下：
///   原样渲染 [child]，维持 0 边距全宽通栏体验。
///
/// 判定来自 iphone_duo 的 `BarEdgeScope`，不依赖 `MediaQuery.padding`，
/// 因此本组件放在 `SafeArea` 之内也有效。
///
/// 左右是否还需要让开竖栏由外层 `RightBarInsetPadding` 负责（它让位后容器已止于竖栏左侧），
/// 本组件只负责与 Body 对齐的那部分边距；两者配合时 `RightBarInsetPadding` 必须在外层。
///
/// 页面 Body 边距不是 [AppSpacing.compactPageMargin] 时，需通过 [horizontalMargin] 传入实际值。
class DuoBarInset extends StatelessWidget {
  const DuoBarInset({
    super.key,
    required this.child,
    this.horizontalMargin = AppSpacing.compactPageMargin,
    this.borderRadius,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;

  /// 水平边距，默认 [AppSpacing.compactPageMargin] (10.0)，应与所在页面的 Body 边距一致。
  final double horizontalMargin;

  /// 可选的圆角，使端点呈现与 Body 卡片对齐的圆角感。
  ///
  /// 注意：传入后会用 [ClipRRect] 裁切，[child] 向外溢出的阴影会被一并裁掉。
  final BorderRadiusGeometry? borderRadius;

  /// 裁切行为，默认 [Clip.antiAlias]。
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    // 嵌套使用时只内缩一次，避免 Header 内部再次按 Body 边距收紧
    if (context.dependOnInheritedWidgetOfExactType<_DuoBarInsetApplied>() != null) {
      return child;
    }
    if (!AppBreakpoints.hasRightSidebar(context)) {
      return child;
    }

    Widget content = child;
    if (borderRadius != null) {
      content = ClipRRect(borderRadius: borderRadius!, clipBehavior: clipBehavior, child: content);
    }

    return _DuoBarInsetApplied(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalMargin),
        child: content,
      ),
    );
  }
}

/// 标记“本子树已按 Body 边距内缩”，供嵌套的 [DuoBarInset] 判断是否重复缩进。
class _DuoBarInsetApplied extends InheritedWidget {
  const _DuoBarInsetApplied({required super.child});

  @override
  bool updateShouldNotify(_DuoBarInsetApplied oldWidget) => false;
}
