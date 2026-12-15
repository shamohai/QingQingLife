import 'package:go_router/go_router.dart';

import 'route_names.dart';

/// 路由栈位置工具：深链落地与登录回跳共用。
///
/// go_router 的 `currentConfiguration.uri` 只反映声明式匹配，不包含 `push`
/// 压入的页面；要判断「当前是哪一页」必须基于 matches 递归下钻 Shell，
/// 取最深的叶子。Shell 内页面的最外层 match 会停在 Shell 的基础路径
/// （如 `/service`），不递归会把子页面误判成 Tab 根页面。
abstract final class RouteLocation {
  /// 主 Tab 分支：Tab 根页面，以及首页分支下的子页（如 `/home/product/1`）。
  ///
  /// 这些位置只能用 `go` 切换分支；`push` 到壳层之外会得到没有 Tab 栏的
  /// 壳层页面，并打乱 Tab 的状态保持。
  static bool isTabBranch(String location) {
    final path = _pathOf(location);
    return path == RouteNames.home ||
        path == RouteNames.points ||
        path == RouteNames.service ||
        path == RouteNames.profile ||
        path.startsWith('${RouteNames.home}/');
  }

  /// 匹配栈当前是否停在未匹配的错误页。
  ///
  /// 冷启动时平台默认路由（`/`）可能把匹配栈置成错误态：此时再 `push`
  /// 目标页，go_router 会保留已有的 error，目标页永远渲染成「页面未找到」。
  /// 必须先把栈恢复到有效地址（`go`），错误才会被清掉。
  static bool isErrored(GoRouter router) => router.routerDelegate.currentConfiguration.error != null;

  /// 栈顶页面的完整 location（含 query）；栈为空时返回 null。
  ///
  /// Shell 内页面取最深的叶子；`push` 压入的页面不在 `currentConfiguration.uri`
  /// 里，要读它自己的 matchList。
  static String? currentLocation(GoRouter router) {
    final matches = router.routerDelegate.currentConfiguration.matches;
    if (matches.isEmpty) return null;
    final top = matches.last;
    if (top is ImperativeRouteMatch) return top.matches.uri.toString();
    return _deepest(matches);
  }

  /// [location] 是否就是当前栈顶页面（路径与 query 都相同）。
  ///
  /// 用于深链去重：完全一致才忽略，避免同一个分享链接被反复打开后在栈里叠出
  /// 多个相同页面；query 不同（例如不同活动的 `/activity/webview?url=`）仍按
  /// 不同页面处理。
  static bool isCurrentPage(GoRouter router, String location) => currentLocation(router) == location.trim();

  /// 用户进入登录流程之前真正停留的页面路径。
  ///
  /// 登录页与绑定手机号页只是过场，可能连续两层叠在栈顶，逐层向下跳过它们，
  /// 取第一个真实页面。栈中没有更下层时返回 null。
  static String? originPath(GoRouter router) {
    final matches = router.routerDelegate.currentConfiguration.matches;
    for (var end = matches.length; end > 0; end--) {
      final location = _deepest(matches.sublist(0, end));
      if (location == null || location == RouteNames.login || location == RouteNames.phoneBind) continue;
      return location;
    }
    return null;
  }

  /// 两个 location 是否指向同一页面；只比较路径，query 差异不算换页。
  static bool samePage(String? a, String? b) {
    if (a == null || b == null) return false;
    return _pathOf(a) == _pathOf(b);
  }

  static String _pathOf(String location) => Uri.tryParse(location.trim())?.path ?? location.trim();

  static String? _deepest(List<RouteMatchBase> matches) {
    if (matches.isEmpty) return null;
    RouteMatchBase current = matches.last;
    while (current is ShellRouteMatch && current.matches.isNotEmpty) {
      current = current.matches.last;
    }
    return current.matchedLocation;
  }
}
