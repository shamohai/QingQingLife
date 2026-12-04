import 'package:flutter/material.dart';

import '../../app/theme/app_breakpoints.dart';

/// 让内容避开 iPhone Duo 竖栏（侧边 inset），判定经由 [AppBreakpoints.sideBarInset]。
///
/// 竖栏不存在时原样返回 [child]。
///
/// 判定完全基于「此处还剩多少侧边安全区」：
/// - 尚未被消耗（页面级、或位于 `EdgeBleedArea` 内）→ 由本组件补上让位；
/// - 已被外层 `SafeArea` 消耗 → [AppBreakpoints.sideBarInset] 读到 0，本组件不介入。
///
/// 让位后会把右侧 padding 从子树移除，并下发 [_RightBarInsetConsumed] 标记，
/// 内层 `SafeArea` 与 [insetOf] 因此不会对同一竖栏再让一次。
///
/// 嵌套使用只会缩进一次。
class RightBarInsetPadding extends StatelessWidget {
  const RightBarInsetPadding({super.key, required this.child});

  final Widget child;

  /// 是否在祖先 Widget 树中已被 [RightBarInsetPadding] 让开过右侧竖栏。
  static bool hasConsumed(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_RightBarInsetConsumed>() != null;
  }

  /// 当前还需要让开的右侧竖栏宽度，用于 `Positioned` 定位或宽度计算。
  ///
  /// 已处于让位过的树内（含外层 `SafeArea` 已让开的情况）时返回 0，
  /// 页面无需再自行让开，避免叠加成双倍缩进。
  static double insetOf(BuildContext context) {
    if (hasConsumed(context)) return 0;
    return AppBreakpoints.sideBarInset(context, right: true);
  }

  @override
  Widget build(BuildContext context) {
    // 祖先已让开竖栏：内层不再重复缩进
    if (context.dependOnInheritedWidgetOfExactType<_RightBarInsetConsumed>() != null) return child;
    final inset = AppBreakpoints.sideBarInset(context, right: true);
    // 无竖栏，或侧边安全区已被外层 SafeArea 消耗
    if (inset == 0) return child;
    return _RightBarInsetConsumed(
      child: Padding(
        padding: EdgeInsets.only(right: inset),
        // 让位后从子树移除右侧 padding：内层 SafeArea 不会按同一竖栏再让一次
        child: MediaQuery.removePadding(context: context, removeRight: true, child: child),
      ),
    );
  }
}

/// 标记“竖栏已让开”，供 [RightBarInsetPadding] 与 [RightBarInsetPadding.insetOf] 判断是否重复缩进。
class _RightBarInsetConsumed extends InheritedWidget {
  const _RightBarInsetConsumed({required super.child});

  @override
  bool updateShouldNotify(_RightBarInsetConsumed oldWidget) => false;
}
