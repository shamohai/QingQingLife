import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

/// 让内容避开 iPhone Duo 竖栏（侧边 inset），基于 iphone_duo 的 [EdgeBleed]。
///
/// 竖栏不存在时原样返回 [child]。内容需要与文字对齐时，请在列表内改用 `EdgeBleed.padding`。
class RightBarInsetPadding extends StatelessWidget {
  const RightBarInsetPadding({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final sides = EdgeBleed.sides(context);
    if (sides.right == 0) return child;
    return Padding(
      padding: EdgeInsets.only(right: sides.right),
      child: child,
    );
  }
}
