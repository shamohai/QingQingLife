import 'package:flutter/material.dart';

import '../../app/theme/app_breakpoints.dart';

/// 让内容避开 iPhone Duo 合上时的右侧竖状态栏。
///
/// 仅在右侧 viewPadding ≥ [AppBreakpoints.sideBarInset] 判定为竖栏时生效，
/// 普通设备与展开态下原样返回子组件，不增加任何额外布局。
///
/// 用于正文、底部固定按钮栏等需要让开竖栏的区域；背景层（如全屏头图）不应包裹。
class RightBarInsetPadding extends StatelessWidget {
  const RightBarInsetPadding({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final inset = AppBreakpoints.sideBarInset(context, right: true);
    if (inset == 0) return child;
    return Padding(
      padding: EdgeInsets.only(right: inset),
      child: child,
    );
  }
}
