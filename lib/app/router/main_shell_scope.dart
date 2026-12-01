import 'package:flutter/widgets.dart';

/// 主 Tab 框架信息，用于页面判断底部导航是否已经占用了系统安全区。
///
/// MainShell 的底部导航在 body 之外，并且自身使用 SafeArea 处理系统导航栏；
/// Tab 页面不能再重复增加底部安全区，否则会多出一段空白。独立打开的页面
/// 没有这个 Scope 时，才由页面自己处理底部安全区。
///
/// [hasVerticalBar] 表示右侧竖栏模式：Tab 内容区已经让出竖栏宽度，并且子树的
/// MediaQuery 已去掉右侧 padding，因此页面不得再按竖栏宽度缩进；竖栏上已承载的
/// 悬浮按钮也应隐藏。
class MainShellScope extends InheritedWidget {
  const MainShellScope({super.key, required this.hasBottomNavigation, this.hasVerticalBar = false, required super.child});

  final bool hasBottomNavigation;
  final bool hasVerticalBar;

  static bool hasBottomNavigationOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MainShellScope>()?.hasBottomNavigation ?? false;
  }

  static bool hasVerticalBarOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MainShellScope>()?.hasVerticalBar ?? false;
  }

  @override
  bool updateShouldNotify(MainShellScope oldWidget) {
    return hasBottomNavigation != oldWidget.hasBottomNavigation || hasVerticalBar != oldWidget.hasVerticalBar;
  }
}
