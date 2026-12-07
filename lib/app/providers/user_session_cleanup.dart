import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/session_provider.dart';
import '../../features/cart/presentation/providers/cart_page_provider.dart';
import '../../features/home/presentation/providers/home_static_data_provider.dart';
import '../../features/member/presentation/providers/coupon_list_provider.dart';
import '../../features/member/presentation/providers/integrated_coupon_list_provider.dart';
import '../../features/member/presentation/providers/locked_red_packet_provider.dart';
import '../../features/member/presentation/providers/member_addresses_provider.dart';
import '../../features/member/presentation/providers/member_level_provider.dart';
import '../../features/member/presentation/providers/member_sign_in_provider.dart';
import '../../features/member/presentation/providers/service_coupon_list_provider.dart';
import '../../features/member/presentation/providers/user_profile_provider.dart';
import '../../features/notification/presentation/providers/notification_list_provider.dart';
import '../../features/order/presentation/providers/all_orders_provider.dart';
import '../../features/order/presentation/providers/invoice_center_provider.dart';
import '../../features/points/mall/presentation/providers/credit_product_list_provider.dart';
import '../../features/points/presentation/providers/points_detail_provider.dart';
import '../../features/service/presentation/providers/offline_activity_record_provider.dart';
import '../../features/service/presentation/providers/reservation_record_provider.dart';
import '../../features/service/presentation/providers/service_cart_provider.dart';
import '../../features/service/presentation/providers/service_provider.dart';

/// 用户会话结束（主动退出登录 / HTTP 401 失效 / 注销账号）时，
/// 统一清理所有与账号相关的 Provider 缓存。
///
/// 为什么需要它：
/// - `ref.keepAlive()` 的 Provider 生命周期跟随进程，退出登录不会自动销毁；
/// - Tab 壳层的页面常驻，页面级 Provider 在切换账号后仍然存活。
///
/// 缺少这一步，换账号登录后会看到上一个账号的订单、优惠券、地址、预约记录。
///
/// 只在 `authenticated → unauthenticated` 时触发：
/// 冷启动恢复会话（loading → unauthenticated）不应该产生额外的清理动作。
///
/// 使用方式：在 `App` 根部 `ref.watch(userSessionCleanupProvider)` 保持其存活。
final userSessionCleanupProvider = Provider<void>((ref) {
  ref.listen<SessionState>(sessionProvider, (previous, next) {
    final sessionEnded = previous == SessionState.authenticated && next == SessionState.unauthenticated;
    if (sessionEnded) _invalidateUserScopedProviders(ref);
  });
});

/// 账号维度缓存清单。
///
/// 新增“按账号缓存”的 Provider 时请同步加入这里，否则换账号会残留旧数据。
void _invalidateUserScopedProviders(Ref ref) {
  ref
    // 用户资料 / 会员
    ..invalidate(userProfileProvider)
    ..invalidate(memberUidProvider)
    ..invalidate(memberLevelProvider)
    ..invalidate(memberSignInProvider)
    ..invalidate(memberAddressesProvider)
    // 卡券与红包
    ..invalidate(couponListProvider)
    ..invalidate(integratedCouponListProvider)
    ..invalidate(serviceCouponListProvider)
    ..invalidate(lockedRedPacketListProvider)
    // 订单 / 发票
    ..invalidate(allOrdersProvider)
    ..invalidate(invoiceCenterProvider)
    // 积分
    ..invalidate(pointsDetailProvider)
    ..invalidate(creditProductListProvider)
    ..invalidate(allCreditProductListProvider)
    // 服务中心（keepAlive）
    ..invalidate(shareCartTemplateProvider)
    ..invalidate(reservationServiceListProvider)
    ..invalidate(zhiyouhuiActivityListProvider)
    ..invalidate(offlineActivityListProvider)
    ..invalidate(myReservationListProvider)
    ..invalidate(myOfflineActivityRecordProvider)
    ..invalidate(serviceCartProvider)
    // 购物车 / 通知 / 首页（首页每月权益与账号相关）
    ..invalidate(cartPageProvider)
    ..invalidate(notificationListProvider)
    ..invalidate(homeStaticDataProvider);
}
