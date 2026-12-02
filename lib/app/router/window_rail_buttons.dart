import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../features/points/mall/presentation/utils/butler_mini_program_launcher.dart';
import '../router/route_names.dart';
import '../theme/app_colors.dart';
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

  /// [DIAG-临时] 系统遮挡区（时间、WiFi 等）列表，逐个列出 active 与 frame，定位完成后删除
  static String _occlusionText(BuildContext context) {
    final regions = DuoDevice.regionsOf(context).occlusions;
    if (regions.isEmpty) return 'occ: none';
    final b = StringBuffer('occ(${regions.length}):');
    for (final r in regions) {
      final f = r.frame;
      b.write(
        '\n ${r.isActive ? "on" : "off"} L${f.left.toStringAsFixed(0)} T${f.top.toStringAsFixed(0)} R${f.right.toStringAsFixed(0)} B${f.bottom.toStringAsFixed(0)}',
      );
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouter);
    return ListenableBuilder(
      listenable: Listenable.merge([router.routeInformationProvider, router.routerDelegate, routeStackRevision]),
      builder: (context, _) {
        // 使用 delegate 的当前配置：Tab 切换（goBranch）不会更新 routeInformationProvider，读它会得到旧路径
        final location = router.routerDelegate.currentConfiguration.uri.path;
        final show = context.barEdge != null && onScreen(context);
        final isTabRoot = _tabRoots.contains(location);
        final isServiceRoot = location == RouteNames.service;
        // [DIAG-临时] 返回按钮与底栏来源诊断
        final diagCanPop = router.canPop();
        final diagShell = router.routerDelegate.currentConfiguration.matches.any((m) => m is ShellRouteMatch);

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
              backgroundColor: AppColors.primary,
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
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
        ];

        return Stack(
          fit: StackFit.expand,
          children: [
            child,
            // [DIAG-临时] 度量浮层：窗口、竖栏、Tab 栏计算值与按钮位置，定位完成后删除
            Positioned(
              left: 4,
              top: 4,
              child: IgnorePointer(
                child: Container(
                  color: const Color(0xCC000000),
                  padding: const EdgeInsets.all(4),
                  child: Text(
                    'loc=$location tab=$isTabRoot canPop=$diagCanPop shell=$diagShell\n'
                    'barEdge=${context.barEdge} scope=${BarEdgeScope.maybeOf(context)?.edge}\n'
                    'win=${context.windowSize.width.toStringAsFixed(0)}x${context.windowSize.height.toStringAsFixed(0)} '
                    'onScreen=${onScreen(context)}\n'
                    'insets L${context.windowInsets.left.toStringAsFixed(0)} '
                    'R${context.windowInsets.right.toStringAsFixed(0)} '
                    'T${context.windowInsets.top.toStringAsFixed(0)} '
                    'B${context.windowInsets.bottom.toStringAsFixed(0)}\n'
                    'railW=${context.windowInsets.right.toStringAsFixed(0)} '
                    'topOf=${SideToolbar.topOf(context).toStringAsFixed(0)}\n'
                    'tabBarH(calc)=${_tabBarHeight.toStringAsFixed(0)} bottomGap=${_tabStyle.bottomGap.toStringAsFixed(0)}\n'
                    'btnBottom=${bottom.toStringAsFixed(0)}\n'
                    '${_occlusionText(context)}',
                    style: const TextStyle(color: Colors.white, fontSize: 10, height: 1.3),
                  ),
                ),
              ),
            ),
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
