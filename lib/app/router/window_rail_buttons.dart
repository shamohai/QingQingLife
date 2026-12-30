import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart' show RouteMatchBase, ShellRouteMatch;
import 'package:iphone_duo/iphone_duo.dart';

import '../../features/points/mall/presentation/utils/butler_mini_program_launcher.dart';
import '../router/route_names.dart';
import '../../core/widgets/side_action_rail.dart';
import 'app_router.dart';

/// 窗口级的右侧竖栏按钮，叠在 Navigator 之上，贴合 iPhone Duo 竖栏。
///
/// - 所有页面（Tab 根页面、二级、三级页面）在竖栏存在时都显示「管家服务」。
/// - 服务中心 Tab 及其全部子页面（预约详情、报名、活动详情等）额外显示「预约记录」。
/// - 非 Tab 根页面（二级、三级页面）在竖栏顶部显示「返回」按钮。
/// - Tab 根页面时按钮位于竖栏 Tab 栏上方；其他页面没有 Tab 栏，贴在同一基准高度。
///
/// 本组件位于 Navigator 之上，没有 Overlay 祖先，所以用 Stack + Positioned 绘制，
/// 不使用 OverlayPortal。
class WindowRailButtons extends ConsumerWidget {
  const WindowRailButtons({super.key, required this.child});

  final Widget child;

  /// 竖栏 Tab 栏的默认样式（与 DuoNavigationShell 使用的 SideTabBarStyle 默认值一致）
  static const _tabStyle = SideTabBarStyle();

  /// Tab 栏的 Tab 数量（首页、积分商城、特色商城、服务预约、我的），需与 app_router.dart 的 _tabLabels 保持一致
  static const _tabCount = 5;

  /// 按钮与 Tab 栏之间的间距
  static const _gapAboveTabBar = 12.0;

  /// 按 SideTabBarStyle 默认值换算的 Tab 栏高度
  static double get _tabBarHeight => _tabCount * _tabStyle.itemSize + (_tabCount - 1) * _tabStyle.spacing + _tabStyle.padding * 2;

  static const _tabRoots = {RouteNames.home, RouteNames.points, RouteNames.shop, RouteNames.service, RouteNames.profile};

  /// 登录、绑定手机号页不展示「管家服务」按钮
  static const _authRoutes = {RouteNames.login, RouteNames.phoneBind};

  /// 取路由栈最深的叶子页面路径。
  ///
  /// go_router 的 Shell 内页面，外层列表里最后一个 match 是 [ShellRouteMatch]，
  /// 它的 matchedLocation 停在 Shell 的基础路径（如 `/service`），真正的页面在
  /// `matches` 里递归；不递归会把这些子页面误判成 Tab 根页面。
  static String _leafLocation(List<RouteMatchBase> matches) {
    if (matches.isEmpty) return '';
    RouteMatchBase current = matches.last;
    while (current is ShellRouteMatch && current.matches.isNotEmpty) {
      current = current.matches.last;
    }
    return current.matchedLocation;
  }

  /// 去掉末尾多余的 `/`（根路径 `/` 除外），保证 `/service/` 与 `/service` 判断一致
  static String _normalizeLocation(String location) {
    if (location.length > 1 && location.endsWith('/')) {
      return location.substring(0, location.length - 1);
    }
    return location;
  }

  /// 「预约记录」：服务中心 Tab 及其全部子页面（预约详情、报名、活动详情等）显示
  static bool _showsRecordsButton(String location) {
    return location == RouteNames.service || location.startsWith('${RouteNames.service}/');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouter);
    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) {
        // 取最顶层页面的真实路径：Shell 内的页面（如服务中心的三级页）最外层 match 会停在 Shell 的基础路径，
        // 必须递归取 ShellRouteMatch 里最深的 leaf，才能区分「Tab 根页面」和「Shell 内的子页面」
        final matches = router.routerDelegate.currentConfiguration.matches;
        final location = _normalizeLocation(_leafLocation(matches));
        final edge = context.barEdge;
        final show = edge != null && onScreen(context);
        final isTabRoot = _tabRoots.contains(location);
        final isServiceRoot = _showsRecordsButton(location);
        final isAuthPage = _authRoutes.contains(location);

        // 竖栏按玻璃物理侧（BarEdge.left / right）定位，不写死右侧
        final isLeft = edge == BarEdge.left;
        final columnWidth = isLeft ? context.windowInsets.left : context.windowInsets.right;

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
              // 保持 iphone_duo 默认的 44（Apple 最小点击目标）
              iconSize: 20,
              // 颜色与管家服务一致，由 _railButtonColor 决定（浅色藏青、暗色半透明黑底）
              backgroundColor: railButtonColor(context),
              foregroundColor: Colors.white,
            ),
          if (!isAuthPage)
            SideToolbarButton(
              icon: Image.asset('assets/images/points/icon-service.png', width: 20, height: 20, color: Colors.white),
              tooltip: '管家服务',
              onPressed: () {
                final navContext = rootNavigatorKey.currentContext;
                if (navContext != null) launchButlerMiniProgram(navContext, ref);
              },
              iconSize: 20,
              backgroundColor: railButtonColor(context),
              foregroundColor: Colors.white,
            ),
        ];

        return Stack(
          fit: StackFit.expand,
          children: [
            child,
            if (show)
              Positioned(
                left: isLeft ? 0 : null,
                right: isLeft ? null : 0,
                width: columnWidth,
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
                left: isLeft ? 0 : null,
                right: isLeft ? null : 0,
                width: columnWidth,
                top: SideActionRail.railTopOf(context),
                child: Center(
                  child: SideToolbarButton(
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    tooltip: '返回',
                    // 能返回则出栈；否则（如直接深链进入）回到首页，避免按钮无效
                    onPressed: () => router.canPop() ? router.pop() : router.go(RouteNames.home),
                    iconSize: 20,
                    backgroundColor: railButtonColor(context),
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
