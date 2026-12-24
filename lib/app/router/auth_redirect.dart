import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'route_location.dart';
import 'route_names.dart';

/// 构造登录页地址，并通过 `from` 保存登录后要返回的应用内路由。
///
/// 用法：在公开页面的受限操作入口调用：
/// ```dart
/// context.push(loginLocationFor(GoRouterState.of(context).uri.toString()));
/// ```
/// 登录成功后使用 [safeReturnTo] 校验 `from`，再恢复原有路由栈。
String loginLocationFor(String returnTo) {
  return Uri(path: RouteNames.login, queryParameters: {'from': returnTo}).toString();
}

/// 登录 / 绑定手机号完成后的落位方式。
enum LoginLanding {
  /// 下层就是来源页：出栈回到原页面，保留它的状态与导航栈。
  pop,

  /// 深链被登录拦截：下层不是来源页，重置到首页后把来源页压在上面。
  /// 既补上了目标页，又让目标页有上一页可退（返回回首页）。
  resetAndPush,

  /// 没有任何可回退的层级：直接跳到来源页或"我的"。
  navigate,
}

/// 选择登录完成后的落位方式。
///
/// - 从页面 push 进入登录时，登录页（及绑定手机号页）叠在原页面之上，
///   下层就是来源页，pop 即可恢复原栈，不重建页面、不丢状态。
/// - 深链直接落地受保护页面时，路由层会 redirect 到登录页，栈底是首页而不是
///   来源页；此时若只 pop 会停在首页、目标页永远打不开，所以要先重置到首页
///   再把来源页压上来，保证目标页可达且返回有去处。
LoginLanding loginLanding({required bool hasReturnTo, required bool originIsReturnTo, required bool canPop}) {
  if (hasReturnTo && !originIsReturnTo) return LoginLanding.resetAndPush;
  if (canPop) return LoginLanding.pop;
  return LoginLanding.navigate;
}

/// 登录或绑定手机号成功后落位，登录页与绑定手机号页共用。
///
/// 两个页面可能同时收到登录成功通知，本方法按当前路由栈计算落位方式，
/// 重复执行的结果一致，不依赖调用顺序。
void landAfterLogin(BuildContext context) {
  final router = GoRouter.of(context);
  final returnTo = safeReturnTo(GoRouterState.of(context).uri.queryParameters['from']);
  final landing = loginLanding(
    hasReturnTo: returnTo != null,
    originIsReturnTo: RouteLocation.samePage(RouteLocation.originPath(router), returnTo),
    canPop: context.canPop(),
  );

  if (landing == LoginLanding.resetAndPush && returnTo != null) {
    _resetHomeThenPush(router, returnTo);
    return;
  }
  if (landing == LoginLanding.pop) {
    context.pop();
    return;
  }
  context.go(returnTo ?? RouteNames.profile);
}

/// 正在等待首页重置生效、之后要压入的目标页，用于并发调用去重。
String? _pendingResetPushTarget;

/// 先重置到首页，等首页真正生效后再把来源页压上来。
///
/// `go` 与 `push` 连续调用时，全局 `redirect`（含异步会话初始化）尚未把 `go`
/// 应用到路由栈，`push` 会基于仍停在登录页的旧栈压入，导致目标页下层仍是
/// 登录页、返回又回到登录页。登录页与绑定手机号页可能同时触发落位，这里按
/// 目标页去重，并在首页生效后只压入一次。
void _resetHomeThenPush(GoRouter router, String returnTo, {int attempt = 0, bool started = false}) {
  if (RouteLocation.samePage(RouteLocation.currentLocation(router), returnTo)) return;
  if (started) {
    if (_pendingResetPushTarget != returnTo) return;
  } else {
    if (_pendingResetPushTarget == returnTo) return;
    _pendingResetPushTarget = returnTo;
    router.go(RouteNames.home);
  }

  WidgetsBinding.instance.addPostFrameCallback((_) {
    final current = RouteLocation.currentLocation(router);
    if (RouteLocation.samePage(current, returnTo)) {
      if (_pendingResetPushTarget == returnTo) _pendingResetPushTarget = null;
      return;
    }
    final stillOnAuth =
        RouteLocation.samePage(current, RouteNames.login) || RouteLocation.samePage(current, RouteNames.phoneBind);
    if (stillOnAuth && attempt < 10) {
      _resetHomeThenPush(router, returnTo, attempt: attempt + 1, started: true);
      return;
    }
    if (_pendingResetPushTarget == returnTo) _pendingResetPushTarget = null;
    router.push(returnTo);
  });
}

/// 校验登录后的回跳地址，只允许应用内的绝对路径。
///
/// 外部 URL、协议相对地址、空值以及登录/绑定手机号页面都会被拒绝，
/// 避免开放重定向和登录页之间循环跳转。失败时调用方应使用默认页面。
/// 页面登录成功时读取 `GoRouterState.of(context).uri.queryParameters['from']`，
/// 传入本方法校验；对于 push 登录应优先 pop 恢复原导航栈。
String? safeReturnTo(String? candidate) {
  if (candidate == null || candidate.isEmpty) return null;

  final uri = Uri.tryParse(candidate);
  if (uri == null || uri.hasScheme || uri.hasAuthority || !uri.path.startsWith('/') || uri.path.startsWith('//')) {
    return null;
  }
  if (uri.path == RouteNames.login || uri.path == RouteNames.phoneBind) return null;

  return uri.toString();
}

/// 根据当前 GoRouter 路由状态判断整页是否需要登录。
///
/// 由 [appRouter] 的全局 redirect 调用；页面通常不需要直接调用它。
/// 公开详情页若只有某个操作要求登录，不要把详情页路径加入下面的受保护列表，
/// 应在操作回调里单独引导登录并保存当前路由，例如积分商品详情的“立即兑换”。
bool requiresAuthentication(GoRouterState state) => isProtectedPath(state.uri.path);

/// 判断路径是否命中需要登录的路由模板。
///
/// 使用方法：新增需要登录的页面时，先在 `app_router.dart` 注册路由，
/// 再把路由模板加入 `protectedPatterns`。例如静态路径加入 `/aaaa/bbbb`；
/// 动态路径加入 `/aaaa/:id`。匹配按路径段进行，`:id` 仅匹配对应的一段；
/// 查询参数不影响匹配。不要只按 `/member` 等前缀拦截，以免保护同组公开页面。
///
/// 示例：
/// ```dart
/// // 页面本身必须登录：在 protectedPatterns 中添加 '/account/private'。
/// // 页面可公开，但操作要求登录：不添加页面路径，在操作中调用：
/// context.push(loginLocationFor(GoRouterState.of(context).uri.toString()));
/// ```
bool isProtectedPath(String path) {
  final pathSegments = Uri(path: path).pathSegments;

  // 页面级登录白名单（准确说是“需要登录的路由模板”）：
  // - 静态路由直接填写完整路径，如 `/aaaa/bbbb`。
  // - 动态路由用 `:参数名` 表示单个路径段，如 `/aaaa/:id`。
  // - 查询参数不写在这里，例如 `/orders?status=paid` 只匹配 `/orders`。
  // - 仅对整页都不适合访客访问的页面配置；公开页面里的登录操作应在操作处鉴权。
  // 新增路由后，通常只需在此集合添加对应路径模板，无需在页面里重复写整页拦截。
  const protectedPatterns = <String>{
    RouteNames.memberSignIn,
    RouteNames.personalInfo,
    '${RouteNames.personalInfo}/edit',
    '${RouteNames.personalInfo}/account-deletion',
    RouteNames.serviceRecords,
    RouteNames.serviceCart,
    RouteNames.serviceBookingForm,
    RouteNames.serviceActivityBookingForm, // 活动报名填写信息
    RouteNames.serviceFriendBookingForm, // 挚友报名填写信息
    RouteNames.customerService, // 客服联系页
    RouteNames.pointsDetail,
    RouteNames.notifications,
    '/points/service/:id/confirm',
    '/points/service/:id/coupon-order',
    RouteNames.orders,
    '${RouteNames.orders}/:id',
    '${RouteNames.orders}/invoices',
    '${RouteNames.orders}/invoices/detail/:id',
    RouteNames.address,
    '${RouteNames.address}/add',
    '${RouteNames.address}/edit',
    RouteNames.coupons,
    '${RouteNames.coupons}/list',
    '${RouteNames.coupons}/red-packet',
    RouteNames.cashCouponShareReceive,
    '${RouteNames.coupons}/service',
    RouteNames.serviceCouponReceive,
    '${RouteNames.coupons}/service/use',
    RouteNames.memberLevel,
    RouteNames.scanRecord, // 开瓶记录依赖用户扫码数据
    RouteNames.activityWebView,
  };

  return protectedPatterns.any((pattern) {
    final patternSegments = Uri(path: pattern).pathSegments;
    if (patternSegments.length != pathSegments.length) return false;
    for (var i = 0; i < patternSegments.length; i++) {
      if (patternSegments[i].startsWith(':')) continue;
      if (patternSegments[i] != pathSegments[i]) return false;
    }
    return true;
  });
}
