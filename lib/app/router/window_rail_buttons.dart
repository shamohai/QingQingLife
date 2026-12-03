import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../features/points/mall/presentation/utils/butler_mini_program_launcher.dart';
import '../router/route_names.dart';
import 'app_router.dart';

/// 窗口级的右侧竖栏按钮，叠在 Navigator 之上，贴合 iPhone Duo 竖栏。
///
/// - 所有页面（Tab 根页面、二级、三级页面）在竖栏存在时都显示「管家服务」。
/// - 服务中心 Tab 根页面额外显示「预约记录」。
/// - Tab 根页面时按钮位于竖栏 Tab 栏上方；其他页面没有 Tab 栏，贴在同一基准高度。
///
/// 本组件位于 Navigator 之上，没有 Overlay 祖先，所以用 Stack + Positioned 绘制，
/// 不使用 OverlayPortal。
class WindowRailButtons extends ConsumerWidget {
  const WindowRailButtons({super.key, required this.child});

  final Widget child;

  /// 竖栏 Tab 栏的默认样式（与 DuoNavigationShell 使用的 SideTabBarStyle 默认值一致）
  static const _tabStyle = SideTabBarStyle();

  /// Tab 栏的 Tab 数量（首页、积分商城、服务中心、我的）
  static const _tabCount = 4;

  /// 按钮与 Tab 栏之间的间距
  static const _gapAboveTabBar = 12.0;

  /// 按 SideTabBarStyle 默认值换算的 Tab 栏高度
  static double get _tabBarHeight => _tabCount * _tabStyle.itemSize + (_tabCount - 1) * _tabStyle.spacing + _tabStyle.padding * 2;

  static const _tabRoots = {RouteNames.home, RouteNames.points, RouteNames.service, RouteNames.profile};

  /// 「预约记录」只在服务中心、预约服务详情、立即报名页显示
  static bool _showsRecordsButton(String location) {
    if (location == RouteNames.service) return true;
    if (location.startsWith('/service/reservation/')) return true;
    return RegExp(r'^/service/project/[^/]+/book$').hasMatch(location);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouter);
    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) {
        // 取最顶层路由的 matchedLocation：push 进来的页面是 ImperativeRouteMatch，uri 不会反映它
        final matches = router.routerDelegate.currentConfiguration.matches;
        final location = matches.isEmpty ? '' : matches.last.matchedLocation;
        final show = context.barEdge != null && onScreen(context);
        final isTabRoot = _tabRoots.contains(location);
        final isServiceRoot = _showsRecordsButton(location);

        // 基准高度与 Tab 栏底部对齐（安全区 + bottomGap）；Tab 根页面再抬高到 Tab 栏上方
        final baseBottom = context.windowInsets.bottom + _tabStyle.bottomGap;
        // 管家服务位置统一：所有页面都与「Tab 栏上方」对齐（无 Tab 栏的页面也留出同样的高度，保证位置一致）
        final bottom = baseBottom + _tabBarHeight + _gapAboveTabBar;

        final railButtons = <Widget>[
          if (isServiceRoot)
            SideToolbarButton(
              icon: const Icon(Icons.assignment_outlined, size: 20, color: Colors.white),
              tooltip: '预约记录',
              onPressed: () => router.push(RouteNames.serviceRecords),
              size: 36,
              iconSize: 20,
              // 与积分商品详情的分享按钮同色（半透明黑底），暗黑模式下也能看清
              backgroundColor: const Color(0x4D000000),
              foregroundColor: Colors.white,
            ),
          SideToolbarButton(
            icon: Image.asset('assets/images/points/icon-service.png', width: 20, height: 20, color: Colors.white),
            tooltip: '管家服务',
            onPressed: () {
              final navContext = rootNavigatorKey.currentContext;
              if (navContext != null) launchButlerMiniProgram(navContext, ref);
            },
            size: 36,
            iconSize: 20,
            backgroundColor: const Color(0x4D000000),
            foregroundColor: Colors.white,
          ),
        ];

        return Stack(
          fit: StackFit.expand,
          children: [
            child,
            if (show)
              Positioned(
                right: 0,
                width: context.windowInsets.right,
                bottom: bottom,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, button) in railButtons.indexed) ...[if (i > 0) const SizedBox(height: 8), button],
                  ],
                ),
              ),
            // 二级、三级页面：竖栏顶部返回按钮，位置与商品详情页原返回按钮一致（系统遮挡区下方）
            if (show && !isTabRoot)
              Positioned(
                right: 0,
                width: context.windowInsets.right,
                top: SideToolbar.topOf(context),
                child: Center(
                  child: SideToolbarButton(
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    tooltip: '返回',
                    // 能返回则出栈；否则（如直接深链进入）回到首页，避免按钮无效
                    onPressed: () => router.canPop() ? router.pop() : router.go(RouteNames.home),
                    size: 36,
                    iconSize: 20,
                    backgroundColor: const Color(0x4D000000),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
