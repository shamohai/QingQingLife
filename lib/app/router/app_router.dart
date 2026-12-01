import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/deeplink/app_link.dart';
import '../../core/analytics/umeng_analytics.dart';
import '../../core/providers/session_provider.dart';
import 'auth_redirect.dart';
import 'main_shell_layout.dart';
import 'main_shell_scope.dart';
import 'swipe_back_page.dart';
import 'tab_page_view.dart';

import '../../features/home/presentation/pages/home_page.dart';
import '../../features/points/mall/presentation/pages/points_mall_page.dart';
import '../../features/points/mall/presentation/widgets/points_floating_buttons.dart';
import '../../features/service/presentation/widgets/service_floating_buttons.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/member/presentation/pages/profile_page.dart';
import '../../features/member/presentation/pages/member_level_page.dart';
import '../../features/member/presentation/pages/member_sign_in_page.dart';
import '../../features/member/presentation/pages/personal_info_page.dart';
import '../../features/member/presentation/pages/personal_info_edit_page.dart';
import '../../features/member/presentation/pages/about_us_page.dart';
import '../../features/member/presentation/pages/account_deletion_page.dart';
import '../../features/member/presentation/pages/address_list_page.dart';
import '../../features/member/presentation/pages/address_form_page.dart';
import '../../features/member/presentation/pages/my_coupons_page.dart';
import '../../features/member/presentation/pages/coupon_list_page.dart';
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
import '../../features/service/presentation/pages/service_booking_form_page.dart';
import '../../features/service/presentation/pages/service_booking_success_page.dart';
import '../../features/service/presentation/pages/service_booking_record_detail_page.dart';
import '../../features/service/presentation/pages/service_template_detail_page.dart';
import '../../features/service/presentation/pages/service_customer_contact_page.dart';
import '../../features/service/domain/models/reservation_service_detail_model.dart';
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
import '../../features/order/presentation/pages/invoice_center_page.dart';
import '../../features/order/presentation/pages/invoice_detail_page.dart';
import '../../features/order/presentation/pages/mall_payment_success_page.dart';
import '../../features/order/presentation/pages/order_detail_page.dart';
import 'route_names.dart';
import '../theme/app_breakpoints.dart';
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
                path: RouteNames.service,
                pageBuilder: (c, s) => const NoTransitionPage(child: ServicePage()),
                routes: [
                  GoRoute(
                    path: 'records',
                    pageBuilder: (c, s) => SwipeBackPage(child: ServiceRecordsPage(activeTab: s.uri.queryParameters['activeTab'] ?? 'reservation')),
                  ),
                  GoRoute(
                    path: 'booking-success',
                    pageBuilder: (c, s) => SwipeBackPage(child: ServiceBookingSuccessPage.fromExtra(s.extra)),
                  ),
                  GoRoute(
                    path: 'booking-record-detail',
                    pageBuilder: (c, s) => SwipeBackPage(
                      child: ServiceBookingRecordDetailPage(id: s.uri.queryParameters['id'] ?? '', type: s.uri.queryParameters['type'] ?? ''),
                    ),
                  ),
                  GoRoute(
                    path: 'reservation/:id',
                    pageBuilder: (c, s) => SwipeBackPage(child: ReservationServiceDetailPage(serviceId: s.pathParameters['id']!)),
                  ),
                  GoRoute(
                    path: 'friend/:id',
                    pageBuilder: (c, s) => SwipeBackPage(child: FriendDetailPage(activityId: s.pathParameters['id']!)),
                  ),
                  GoRoute(
                    path: 'activity/:id',
                    pageBuilder: (c, s) => SwipeBackPage(child: ActivityDetailPage(activityId: s.pathParameters['id']!)),
                  ),
                  GoRoute(
                    name: 'serviceBookingForm',
                    path: 'project/:id/book',
                    pageBuilder: (c, s) {
                      final detail = s.extra as ReservationServiceDetail?;
                      return SwipeBackPage(child: ServiceBookingFormPage(detail: detail!));
                    },
                  ),
                  GoRoute(
                    path: 'template/:id/:userServiceId',
                    pageBuilder: (c, s) => SwipeBackPage(
                      child: ServiceTemplateDetailPage(
                        templateId: int.tryParse(s.pathParameters['id']!) ?? 0,
                        userServiceId: int.tryParse(s.pathParameters['userServiceId']!) ?? 0,
                      ),
                    ),
                  ),
                ],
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
        path: RouteNames.coupons,
        pageBuilder: (c, s) => const SwipeBackPage(child: MyCouponsPage()),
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
          final userServiceId = int.tryParse(s.uri.queryParameters['userServiceId'] ?? '') ?? 0;
          return SwipeBackPage(
            child: ServiceCartPage(templateId: templateId, cartId: cartId, headImg: headImg, userServiceId: userServiceId),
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
  void _goBranch(int index) => navigationShell.goBranch(index, initialLocation: true);

  static const _tabAssets = [
    (selected: 'assets/icon/tab_home_selected.png', unselected: 'assets/icon/tab_home_unselected.png'),
    (selected: 'assets/icon/tab_points_selected.png', unselected: 'assets/icon/tab_points_unselected.png'),
    (selected: 'assets/icon/tab_service_selected.png', unselected: 'assets/icon/tab_service_unselected.png'),
    (selected: 'assets/icon/tab_profile_selected.png', unselected: 'assets/icon/tab_profile_unselected.png'),
  ];
  static const _tabLabels = ['首页', '积分商城', '服务中心', '我的'];

  @override
  Widget build(BuildContext context) {
    final idx = navigationShell.currentIndex;

    // iPhone Duo 合上：导航改为右侧竖栏，底部不再有导航，页面需自行处理底部安全区
    if (MainShellLayoutResolver.of(context) == MainShellLayout.vertical) {
      final barWidth = AppBreakpoints.sideBarInset(context, right: true);
      return Scaffold(
        body: Row(
          children: [
            Expanded(
              child: MainShellScope(
                hasBottomNavigation: false,
                hasVerticalBar: true,
                // 竖栏已让出宽度：去掉右侧 padding，避免页面内 SafeArea 等再次缩进
                child: MediaQuery.removePadding(context: context, removeRight: true, child: navigationShell),
              ),
            ),
            VerticalTabBar(
              width: barWidth,
              currentIndex: idx,
              items: [
                for (int i = 0; i < _tabLabels.length; i++)
                  VerticalTabItem(label: _tabLabels[i], selectedAsset: _tabAssets[i].selected, unselectedAsset: _tabAssets[i].unselected),
              ],
              onTap: _goBranch,
              footer: Column(mainAxisSize: MainAxisSize.min, children: [if (idx == 2) const ServiceRecordsRailButton(), const ButlerServiceRailButton()]),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: MainShellScope(hasBottomNavigation: true, child: navigationShell),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0, -2))],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(
                4,
                (i) => Expanded(
                  child: _TabItem(
                    index: i,
                    selectedAsset: _tabAssets[i].selected,
                    unselectedAsset: _tabAssets[i].unselected,
                    label: ['首页', '积分商城', '服务中心', '我的'][i],
                    isSelected: i == idx,
                    onTap: () => _goBranch(i),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  final int index;
  final String selectedAsset;
  final String unselectedAsset;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _TabItem({
    required this.index,
    required this.selectedAsset,
    required this.unselectedAsset,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(isSelected ? selectedAsset : unselectedAsset, width: 26, height: 26),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w400, color: isSelected ? const Color(0xFF213775) : const Color(0xFF656565)),
          ),
        ],
      ),
    );
  }
}
