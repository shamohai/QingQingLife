import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/deeplink/app_link.dart';
import '../../core/analytics/umeng_analytics.dart';
import '../../core/providers/session_provider.dart';
import 'auth_redirect.dart';

import 'package:iphone_duo/iphone_duo.dart';

import 'main_shell_scope.dart';
import 'swipe_back_page.dart';
import 'tab_page_view.dart';

import '../../features/home/presentation/pages/home_page.dart';
import '../../features/shop/presentation/pages/shop_page.dart';
import '../../features/points/mall/presentation/pages/points_mall_page.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/member/presentation/pages/profile_page.dart';
import '../../features/member/presentation/pages/member_level_page.dart';
import '../../features/member/presentation/pages/member_sign_in_page.dart';
import '../../features/member/presentation/pages/personal_info_page.dart';
import '../../features/member/presentation/pages/personal_info_edit_page.dart';
import '../../features/member/presentation/pages/about_us_page.dart';
import '../../features/member/presentation/pages/scan_record_page.dart';
import '../../features/member/presentation/pages/account_deletion_page.dart';
import '../../features/member/presentation/pages/address_list_page.dart';
import '../../features/member/presentation/pages/address_form_page.dart';
import '../../features/member/presentation/pages/coupon_list_page.dart';
import '../../features/member/presentation/pages/integrated_coupon_list_page.dart';
import '../../features/member/presentation/pages/cash_coupon_share_receive_page.dart';
import '../../features/member/presentation/pages/locked_red_packet_list_page.dart';
import '../../features/member/presentation/pages/service_coupon_list_page.dart';
import '../../features/member/presentation/pages/service_coupon_receive_page.dart';
import '../../core/deeplink/link_dispatch_page.dart';
import '../../features/member/presentation/pages/service_coupon_use_page.dart';
import '../../features/member/data/models/service_coupon_model.dart';
import '../../features/member/domain/repositories/member_repository.dart';
import '../../features/notification/presentation/pages/notification_list_page.dart';
import '../../features/service/presentation/pages/service_page.dart';
import '../../features/service/presentation/pages/service_cart_page.dart';
import '../../features/service/presentation/pages/service_records_page.dart';
import '../../features/service/presentation/pages/reservation_service_detail_page.dart';
import '../../features/service/presentation/pages/friend_detail_page.dart';
import '../../features/service/presentation/pages/activity_detail_page.dart';
import '../../features/service/presentation/pages/service_activity_booking_form_page.dart';
import '../../features/service/presentation/pages/service_friend_booking_form_page.dart';
import '../../features/service/presentation/pages/service_booking_form_page.dart';
import '../../features/service/presentation/pages/service_booking_success_page.dart';
import '../../features/service/presentation/pages/service_booking_record_detail_page.dart';
import '../../features/service/presentation/pages/service_template_detail_page.dart';
import '../../features/service/presentation/pages/service_customer_contact_page.dart';
import '../../features/service/domain/models/reservation_service_detail_model.dart';
import '../../features/service/domain/models/offline_activity_detail_model.dart';
import '../../features/product/presentation/pages/product_detail_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/phone_bind_page.dart';
import '../../features/points/mall/presentation/pages/service_product_detail_page.dart';
import '../../features/points/mall/presentation/pages/confirm_order_page.dart';
import '../../features/points/mall/presentation/pages/all_products_page.dart';
import '../../features/points/mall/presentation/pages/points_payment_success_page.dart';
import '../../core/presentation/pages/activity_webview_page.dart';
import '../../core/presentation/pages/webview_page.dart';
import '../../features/order/presentation/pages/service_coupon_confirm_order_page.dart';
import '../../features/points/presentation/pages/points_detail_page.dart';
import '../../features/order/presentation/pages/all_orders_page.dart';
import '../../features/order/presentation/pages/confirm_order_page.dart' as mall_order;
import '../../features/order/presentation/widgets/confirm_order/confirm_order_invoice_info_page.dart';
import '../../features/order/presentation/models/confirm_order_invoice_draft.dart';
import '../../features/order/presentation/pages/invoice_center_page.dart';
import '../../features/order/presentation/pages/invoice_detail_page.dart';
import '../../features/order/presentation/pages/mall_payment_success_page.dart';
import '../../features/order/presentation/pages/order_detail_page.dart';
import 'route_names.dart';
import '../../core/widgets/right_bar_inset_padding.dart';

/// 根 Navigator Key：供 MaterialApp 之外（如 builder 中的全局弹窗）获取可用的 context
final rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = Provider<GoRouter>((ref) {
  const devRoute = String.fromEnvironment('QINGQING_DEV_ROUTE');
  final refreshListenable = _RouterRefreshListenable(ref);
  ref.onDispose(refreshListenable.dispose);
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: devRoute.isNotEmpty ? devRoute : RouteNames.home,
    debugLogDiagnostics: false,
    refreshListenable: refreshListenable,
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('页面未找到')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('抱歉，您访问的页面不存在或已删除'),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: () => context.go(RouteNames.home), child: const Text('返回首页')),
          ],
        ),
      ),
    ),
    redirect: (context, state) async {
      // 链接分发页在路由层直接解析目标，成功则落地目标页面，失败时保留
      // 分发页展示错误态。必须在登录拦截之前执行：外部链接自身的登录要求
      // 由目标路由决定，不应把 `/link/dispatch` 当成受保护页面处理。
      final dispatchTarget = AppLink.dispatchRedirect(state.uri);
      if (dispatchTarget != null) return dispatchTarget;

      final sessionNotifier = ref.read(sessionProvider.notifier);
      await sessionNotifier.ensureInitialized();
      final sessionState = ref.read(sessionProvider);
      if (sessionState == SessionState.authenticated) {
        if (state.uri.path == RouteNames.login) {
          return safeReturnTo(state.uri.queryParameters['from']) ?? RouteNames.profile;
        }
        return null;
      }
      if (!requiresAuthentication(state)) return null;
      return loginLocationFor(state.uri.toString());
    },
    routes: [
      GoRoute(
        path: RouteNames.login,
        pageBuilder: (c, s) => const SwipeBackPage(child: LoginPage()),
      ),
      GoRoute(
        path: RouteNames.phoneBind,
        pageBuilder: (c, s) => const SwipeBackPage(child: PhoneBindPage()),
      ),
      GoRoute(
        path: RouteNames.productDetail,
        pageBuilder: (c, s) => SwipeBackPage(child: ProductDetailPage(productId: s.pathParameters['id']!)),
      ),
      StatefulShellRoute(
        builder: (c, s, ns) => MainShell(navigationShell: ns),
        navigatorContainerBuilder: (c, ns, children) => MainTabPageView(navigationShell: ns, children: children),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.home,
                pageBuilder: (c, s) => const NoTransitionPage(child: HomePage()),
                routes: [
                  GoRoute(
                    path: 'product/:id',
                    pageBuilder: (c, s) => SwipeBackPage(child: ProductDetailPage(productId: s.pathParameters['id']!)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.points,
                pageBuilder: (c, s) => const NoTransitionPage(child: PointsMallPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.shop,
                pageBuilder: (c, s) => const NoTransitionPage(child: ShopPage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.service,
                pageBuilder: (c, s) => const NoTransitionPage(child: ServicePage()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.profile,
                pageBuilder: (c, s) => const NoTransitionPage(child: ProfilePage()),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.memberLevel,
        pageBuilder: (c, s) => SwipeBackPage(child: const MemberLevelPage()),
      ),
      // ── 服务中心的二级、三级页：注册在 Tab 壳层之外，进入后不再显示底部/竖栏 Tab 栏 ──
      GoRoute(
        path: RouteNames.serviceRecords,
        pageBuilder: (c, s) => SwipeBackPage(child: ServiceRecordsPage(activeTab: s.uri.queryParameters['activeTab'] ?? 'reservation')),
      ),
      GoRoute(
        path: RouteNames.serviceBookingSuccess,
        pageBuilder: (c, s) => SwipeBackPage(child: ServiceBookingSuccessPage.fromExtra(s.extra)),
      ),
      GoRoute(
        path: RouteNames.serviceBookingRecordDetail,
        pageBuilder: (c, s) => SwipeBackPage(
          child: ServiceBookingRecordDetailPage(id: s.uri.queryParameters['id'] ?? '', type: s.uri.queryParameters['type'] ?? ''),
        ),
      ),
      GoRoute(
        path: RouteNames.reservationServiceDetail,
        pageBuilder: (c, s) => SwipeBackPage(child: ReservationServiceDetailPage(serviceId: s.pathParameters['id']!)),
      ),
      GoRoute(
        path: RouteNames.friendDetail,
        pageBuilder: (c, s) => SwipeBackPage(child: FriendDetailPage(activityId: s.pathParameters['id']!)),
      ),
      GoRoute(
        path: RouteNames.activityDetail,
        pageBuilder: (c, s) => SwipeBackPage(child: ActivityDetailPage(activityId: s.pathParameters['id']!)),
      ),
      // 活动 / 挚友会报名表单：与预约报名一致走 GoRouter，
      // 详情数据通过 extra 传递（详情页已持有完整对象，不再重复请求）。
      GoRoute(
        path: RouteNames.serviceActivityBookingForm,
        pageBuilder: (c, s) => SwipeBackPage(child: ServiceActivityBookingFormPage(detail: s.extra as OfflineActivityDetail)),
      ),
      GoRoute(
        path: RouteNames.serviceFriendBookingForm,
        pageBuilder: (c, s) => SwipeBackPage(child: ServiceFriendBookingFormPage(detail: s.extra as OfflineActivityDetail)),
      ),
      GoRoute(
        name: 'serviceBookingForm',
        path: RouteNames.serviceBookingForm,
        pageBuilder: (c, s) {
          final detail = s.extra as ReservationServiceDetail?;
          return SwipeBackPage(child: ServiceBookingFormPage(detail: detail!));
        },
      ),
      GoRoute(
        path: RouteNames.serviceTemplateDetail,
        pageBuilder: (c, s) => SwipeBackPage(
          child: ServiceTemplateDetailPage(
            templateId: int.tryParse(s.pathParameters['id']!) ?? 0,
            userServiceId: int.tryParse(s.pathParameters['userServiceId']!) ?? 0,
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.memberServiceTemplateDetail,
        pageBuilder: (c, s) => SwipeBackPage(child: _buildServiceTemplateDetailPage(s)),
      ),
      GoRoute(
        path: RouteNames.memberSignIn,
        pageBuilder: (c, s) => const SwipeBackPage(child: MemberSignInPage()),
      ),
      GoRoute(
        path: RouteNames.personalInfo,
        pageBuilder: (c, s) => const SwipeBackPage(child: PersonalInfoPage()),
        routes: [
          GoRoute(
            path: 'edit',
            pageBuilder: (c, s) => const SwipeBackPage(child: PersonalInfoEditPage()),
          ),
          GoRoute(
            path: 'account-deletion',
            pageBuilder: (c, s) => const SwipeBackPage(child: AccountDeletionPage()),
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.aboutUs,
        pageBuilder: (c, s) => const SwipeBackPage(child: AboutUsPage()),
      ),
      GoRoute(
        path: RouteNames.scanRecord,
        pageBuilder: (c, s) => const SwipeBackPage(child: ScanRecordPage()),
      ),
      GoRoute(
        path: RouteNames.coupons,
        pageBuilder: (c, s) => const SwipeBackPage(child: IntegratedCouponListPage()),
      ),
      GoRoute(
        path: RouteNames.couponList,
        pageBuilder: (c, s) => const SwipeBackPage(child: CouponListPage()),
      ),
      GoRoute(
        path: RouteNames.lockedRedPacketList,
        pageBuilder: (c, s) => const SwipeBackPage(child: LockedRedPacketListPage()),
      ),
      GoRoute(
        path: RouteNames.cashCouponShareReceive,
        pageBuilder: (c, s) => SwipeBackPage(child: CashCouponShareReceivePage(shareCode: s.uri.queryParameters['sharecode'] ?? '')),
      ),
      GoRoute(
        path: RouteNames.serviceCouponList,
        pageBuilder: (c, s) => const SwipeBackPage(child: ServiceCouponListPage()),
      ),
      GoRoute(
        path: RouteNames.serviceCouponUse,
        pageBuilder: (c, s) => SwipeBackPage(child: ServiceCouponUsePage(coupon: s.extra as ServiceCouponInfo)),
      ),
      GoRoute(
        path: RouteNames.serviceCouponReceive,
        pageBuilder: (c, s) {
          final query = s.uri.queryParameters;
          return SwipeBackPage(
            child: ServiceCouponReceivePage(
              shareGroupId: query['sharegroupid'] ?? '',
              serviceCouponId: int.tryParse(query['serviceconponid'] ?? '') ?? 0,
              couponName: query['couponname'] ?? '',
              endTime: DateTime.tryParse(query['endtime'] ?? ''),
              count: int.tryParse(query['count'] ?? '') ?? 1,
            ),
          );
        },
      ),
      GoRoute(
        path: RouteNames.appLinkDispatch,
        // 正常链接已被 redirect 提前跳走，本页只承接非法链接的错误提示。
        pageBuilder: (c, s) => const SwipeBackPage(child: LinkDispatchPage()),
      ),
      GoRoute(
        path: RouteNames.address,
        pageBuilder: (c, s) => const SwipeBackPage(child: AddressListPage()),
      ),
      GoRoute(
        path: RouteNames.addressAdd,
        pageBuilder: (c, s) => const SwipeBackPage(child: AddressFormPage()),
      ),
      GoRoute(
        path: RouteNames.addressEdit,
        pageBuilder: (c, s) => SwipeBackPage(child: AddressFormPage(initial: s.extra is MemberAddress ? s.extra as MemberAddress : null)),
      ),
      GoRoute(
        path: RouteNames.notifications,
        pageBuilder: (c, s) => const SwipeBackPage(child: NotificationListPage()),
      ),
      GoRoute(
        path: RouteNames.customerService,
        pageBuilder: (c, s) {
          return SwipeBackPage(
            child: ServiceCustomerContactPage(
              id: s.uri.queryParameters['id'],
              title: s.uri.queryParameters['title'],
              templateId: int.tryParse(s.uri.queryParameters['templateId'] ?? ''),
            ),
          );
        },
      ),
      GoRoute(
        path: RouteNames.serviceProductDetail,
        pageBuilder: (c, s) {
          final userServiceId = int.tryParse(s.uri.queryParameters['userServiceId'] ?? '');
          return SwipeBackPage(
            child: ServiceProductDetailPage(productId: s.pathParameters['id']!, userServiceId: userServiceId),
          );
        },
      ),
      GoRoute(
        path: RouteNames.confirmOrder,
        pageBuilder: (c, s) {
          final userServiceIdStr = s.uri.queryParameters['userServiceId'];
          final userServiceId = userServiceIdStr != null ? int.tryParse(userServiceIdStr) : null;
          return SwipeBackPage(
            child: ConfirmOrderPage(productId: s.pathParameters['id']!, userServiceId: userServiceId),
          );
        },
      ),
      GoRoute(
        path: RouteNames.serviceCouponConfirmOrder,
        pageBuilder: (c, s) {
          final serviceCouponId = int.tryParse(s.pathParameters['id'] ?? '') ?? 0;
          final initialCount = int.tryParse(s.uri.queryParameters['count'] ?? '') ?? 1;
          return SwipeBackPage(
            child: ServiceCouponConfirmOrderPage(serviceCouponId: serviceCouponId, initialCount: initialCount),
          );
        },
      ),
      GoRoute(
        path: RouteNames.allProducts,
        pageBuilder: (c, s) {
          final categoryId = int.tryParse(s.uri.queryParameters['categoryid'] ?? '') ?? 0;
          return SwipeBackPage(child: AllProductsPage(categoryId: categoryId));
        },
      ),
      GoRoute(
        path: RouteNames.allProductsCategory,
        pageBuilder: (c, s) {
          final categoryId = int.tryParse(s.pathParameters['categoryId'] ?? '') ?? 0;
          return SwipeBackPage(child: AllProductsPage(categoryId: categoryId));
        },
      ),
      GoRoute(
        path: RouteNames.webView,
        pageBuilder: (c, s) {
          final url = s.uri.queryParameters['url'] ?? '';
          final title = s.uri.queryParameters['title'] ?? '活动详情';
          final uri = Uri.tryParse(url);
          if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
            return const SwipeBackPage(
              child: Scaffold(body: Center(child: Text('无效的网页地址'))),
            );
          }
          return SwipeBackPage(
            child: RightBarInsetPadding(
              child: WebViewPage(url: url, title: title),
            ),
          );
        },
      ),
      GoRoute(
        path: RouteNames.activityWebView,
        pageBuilder: (c, s) {
          final url = s.uri.queryParameters['url'] ?? '';
          final activityType = s.uri.queryParameters['activityType'];
          final uri = Uri.tryParse(url);
          if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) {
            return const SwipeBackPage(
              child: Scaffold(body: Center(child: Text('无效的网页地址'))),
            );
          }
          return SwipeBackPage(
            child: RightBarInsetPadding(
              child: ActivityWebViewPage(url: url, activityType: activityType),
            ),
          );
        },
      ),
      GoRoute(
        path: RouteNames.paymentResult,
        pageBuilder: (c, s) => SwipeBackPage(child: PointsPaymentSuccessPage.fromExtra(s.extra)),
      ),
      GoRoute(
        path: RouteNames.cart,
        pageBuilder: (c, s) => const SwipeBackPage(child: CartPage()),
      ),
      GoRoute(
        path: RouteNames.checkout,
        pageBuilder: (c, s) => const SwipeBackPage(child: CartPage()),
      ),
      GoRoute(
        path: RouteNames.mallConfirmOrder,
        pageBuilder: (c, s) => const SwipeBackPage(child: mall_order.ConfirmOrderPage()),
        routes: [
          // 发票信息填写页：保存后把草稿通过 pop 结果返回确认订单页
          GoRoute(
            path: 'invoice-info',
            pageBuilder: (c, s) => SwipeBackPage(child: MallConfirmOrderInvoiceInfoPage(initialValue: s.extra as MallConfirmOrderInvoiceDraft?)),
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.mallPaymentSuccess,
        pageBuilder: (c, s) => SwipeBackPage(child: MallPaymentSuccessPage.fromExtra(s.extra)),
      ),
      GoRoute(
        path: RouteNames.serviceCart,
        pageBuilder: (c, s) {
          final templateId = int.tryParse(s.uri.queryParameters['templateId'] ?? '') ?? 0;
          final cartId = int.tryParse(s.uri.queryParameters['cartId'] ?? '') ?? 0;
          final headImg = s.uri.queryParameters['headImg'];
          final cartCode = s.uri.queryParameters['cartCode'];
          final userServiceId = int.tryParse(s.uri.queryParameters['userServiceId'] ?? '') ?? 0;
          return SwipeBackPage(
            child: ServiceCartPage(templateId: templateId, cartId: cartId, headImg: headImg, cartCode: cartCode, userServiceId: userServiceId),
          );
        },
      ),
      GoRoute(
        path: RouteNames.pointsDetail,
        pageBuilder: (c, s) => const SwipeBackPage(child: PointsDetailPage()),
      ),
      GoRoute(
        path: RouteNames.pointsRules,
        pageBuilder: (c, s) => SwipeBackPage(
          child: RightBarInsetPadding(
            child: WebViewPage(url: RouteNames.pointsRulesUrl, title: '积分规则'),
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.tianyoudeValueInstruction,
        pageBuilder: (c, s) => SwipeBackPage(
          child: RightBarInsetPadding(
            child: WebViewPage(url: RouteNames.tianyoudeValueInstructionUrl, title: '天佑德值说明'),
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.orders,
        pageBuilder: (c, s) => SwipeBackPage(child: AllOrdersPage(initialStatus: s.uri.queryParameters['status'])),
      ),
      GoRoute(
        path: RouteNames.invoiceCenter,
        pageBuilder: (c, s) => const SwipeBackPage(child: InvoiceCenterPage()),
        routes: [
          GoRoute(
            path: 'detail/:id',
            pageBuilder: (c, s) => SwipeBackPage(child: InvoiceDetailPage(invoiceId: s.pathParameters['id']!)),
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.orderDetail,
        pageBuilder: (c, s) => SwipeBackPage(child: OrderDetailPage(orderId: s.pathParameters['id']!)),
      ),
    ],
  );
  final analytics = ref.read(umengAnalyticsProvider);
  void trackCurrentPage() {
    final configuration = router.routerDelegate.currentConfiguration;
    if (configuration.isEmpty) return;
    analytics.trackPage(pageName: _activeRouteFullPath(configuration), pageKey: configuration.last.pageKey.value);
  }

  router.routerDelegate.addListener(trackCurrentPage);
  trackCurrentPage();
  ref.onDispose(() {
    router.routerDelegate.removeListener(trackCurrentPage);
    router.dispose();
  });
  return router;
});

String _activeRouteFullPath(RouteMatchList configuration) {
  final imperativeMatches = _findImperativeMatches(configuration.matches);
  return imperativeMatches == null ? configuration.fullPath : _activeRouteFullPath(imperativeMatches);
}

RouteMatchList? _findImperativeMatches(List<RouteMatchBase> matches) {
  for (final match in matches.reversed) {
    if (match is ImperativeRouteMatch) {
      return _findImperativeMatches(match.matches.matches) ?? match.matches;
    }
    if (match is ShellRouteMatch) {
      final nestedMatches = _findImperativeMatches(match.matches);
      if (nestedMatches != null) return nestedMatches;
    }
  }
  return null;
}

class _RouterRefreshListenable extends ChangeNotifier {
  _RouterRefreshListenable(Ref ref) {
    ref.listen<SessionState>(sessionProvider, (previous, next) {
      // 只有退出登录（进入 unauthenticated）才需要刷新路由，以重新校验受保护页面。
      // 登录过程中的 loading / authenticated 不刷新：
      // - 登录成功后由登录页自己 pop / go 回到来源页；
      // - loading 会触发异步 redirect，其结果可能在登录页 pop 之后才应用，
      //   用过期的 /login 位置重建栈，导致登录页被再次创建并停留在栈顶。
      if (next == SessionState.unauthenticated) notifyListeners();
    });
  }
}

/// 底部 Tab 主框架
Widget _buildServiceTemplateDetailPage(GoRouterState state) {
  final templateId = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
  final userServiceId = int.tryParse(state.uri.queryParameters['userServiceId'] ?? '') ?? 0;
  return ServiceTemplateDetailPage(templateId: templateId, userServiceId: userServiceId);
}

class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const MainShell({super.key, required this.navigationShell});
  // 再次点击当前 Tab 回到该分支首页；切换到其他 Tab 时保留其已保存的导航栈
  void _goBranch(int index) => navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);

  static const _tabAssets = [
    (selected: 'assets/icon/tab_home_selected.png', unselected: 'assets/icon/tab_home_unselected.png'),
    (selected: 'assets/icon/tab_points_selected.png', unselected: 'assets/icon/tab_points_unselected.png'),
    (selected: 'assets/icon/tab_shop_selected.png', unselected: 'assets/icon/tab_shop_unselected.png'),
    (selected: 'assets/icon/tab_service_selected.png', unselected: 'assets/icon/tab_service_unselected.png'),
    (selected: 'assets/icon/tab_profile_selected.png', unselected: 'assets/icon/tab_profile_unselected.png'),
  ];
  static const _tabLabels = ['首页', '积分商城', '特色商城', '服务预约', '我的'];

  @override
  Widget build(BuildContext context) {
    final idx = navigationShell.currentIndex;
    // iphone_duo：合上/展开横屏时自动切换为右侧竖栏，其余为底部导航。Tab 页面状态由 navigationShell 保持。
    return DuoNavigationShell(
      selectedIndex: idx,
      onDestinationSelected: _goBranch,
      destinations: [
        for (int i = 0; i < _tabLabels.length; i++)
          DuoDestination(
            icon: Image.asset(_tabAssets[i].unselected, width: 22, height: 22),
            selectedIcon: Image.asset(_tabAssets[i].selected, width: 22, height: 22),
            label: _tabLabels[i],
          ),
      ],
      bottomStyle: NavigationBarThemeData(
        height: 54,
        backgroundColor: Colors.white,
        indicatorColor: Colors.transparent,
        labelPadding: EdgeInsets.zero,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(fontSize: 12, color: Color(0xFF213775), fontWeight: FontWeight.w500);
          }
          return const TextStyle(fontSize: 12, color: Color(0xFF656565));
        }),
      ),
      // 竖栏存在时，Tab 内容让出右侧竖栏宽度。
      // RightBarInsetPadding 会缩进并移除子树的右侧 padding，页面内的 SafeArea
      // 与 insetOf 因此不会对同一竖栏再让一次。
      body: RightBarInsetPadding(child: MainShellScope(hasBottomNavigation: true, child: navigationShell)),
    );
  }
}
