import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../features/points/mall/presentation/utils/butler_mini_program_launcher.dart';
import '../router/route_names.dart';
import '../theme/app_colors.dart';
import 'app_router.dart';

/// 窗口级的右侧竖栏按钮（管家服务），叠在 Navigator 之上，贴合 iPhone Duo 竖栏。
///
/// 只在竖栏存在、且当前位于首页 / 积分商城 / 服务中心 Tab 时显示；
/// 其他路由（商品详情等）继续使用各自页面内的 SideToolbar。
///
/// 注意：本组件位于 Navigator 之上，没有 Overlay 祖先，因此不用 OverlayPortal，
/// 直接用 Stack + Positioned 绘制。
class WindowRailButtons extends ConsumerWidget {
  const WindowRailButtons({super.key, required this.child});

  final Widget child;

  static const _railTabs = [RouteNames.home, RouteNames.points, RouteNames.service];

  static bool _isRailTab(String location) => _railTabs.any((tab) => location == tab || location.startsWith('$tab/'));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouter);
    return ListenableBuilder(
      listenable: router.routeInformationProvider,
      builder: (context, _) {
        final location = router.routeInformationProvider.value.uri.path;
        final edge = context.barEdge;
        final show = edge != null && _isRailTab(location) && onScreen(context);
        final isService = location == RouteNames.service || location.startsWith('${RouteNames.service}/');
        final railButtons = <Widget>[
          if (isService)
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
            onPressed: () => launchButlerMiniProgram(context, ref),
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
            if (show)
              Positioned(
                right: 0,
                width: context.windowInsets.right,
                top: SideToolbar.topOf(context),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, button) in railButtons.indexed) ...[if (i > 0) const SizedBox(height: 8), button],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
