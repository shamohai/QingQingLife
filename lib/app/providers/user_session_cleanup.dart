import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/providers.dart';
import '../../core/providers/session_provider.dart';
import '../../features/cart/presentation/providers/cart_page_provider.dart';
import '../../features/home/presentation/providers/home_monthly_benefit_state_providers.dart';
import '../../features/home/presentation/providers/home_static_data_provider.dart';
import '../../features/home/presentation/providers/home_welfare_provider.dart';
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
/// 注意：主动退出登录会经过 `loading`（`SessionNotifier.logout` 先置为 loading），
/// 因此这里不能直接用 Riverpod 的 `previous`（会变成 loading → unauthenticated），
/// 而是记录“最近一次稳定状态”（忽略 loading）再做判断。
///
/// 同时在 `unauthenticated → authenticated`（重新登录）时刷新首页数据，
/// 让首页“每月权益”等与账号相关的模块按新账号重新加载。
///
/// 使用方式：在 `App` 根部 `ref.watch(userSessionCleanupProvider)` 保持其存活。
final userSessionCleanupProvider = Provider<void>((ref) {
  // null 表示尚未经历过稳定状态（冷启动恢复中），此时不做任何动作。
  SessionState? lastSettled;

  ref.listen<SessionState>(sessionProvider, (_, next) {
    if (next == SessionState.loading) return;

    final previous = lastSettled;
    lastSettled = next;
    if (previous == null) return;

    final sessionEnded = previous == SessionState.authenticated && next == SessionState.unauthenticated;
    final sessionStarted = previous == SessionState.unauthenticated && next == SessionState.authenticated;

    if (sessionEnded) {
      _invalidateUserScopedProviders(ref);
      unawaited(_clearHomeWelfareFetchDate(ref));
    } else if (sessionStarted) {
      // 登录时也要清理账号维度缓存，确保服务预约、挚友会、线下活动、购酒享服务等
      // 按新账号重新拉取数据（logout 时已清理，但 keepAlive 的 Provider 可能残留 error/empty 状态）
      // 福利拉取时间必须先清掉再刷新首页接口（首页接口会触发福利检查），否则新账号会带上旧账号的 lastfetchdate
      unawaited(_resetForNewSession(ref));
    }
  });
});

Future<void> _clearHomeWelfareFetchDate(Ref ref) {
  return ref.read(localStorageProvider).remove(welfareLastFetchDateStorageKey);
}

Future<void> _resetForNewSession(Ref ref) async {
  await _clearHomeWelfareFetchDate(ref);
  _invalidateUserScopedProviders(ref);
}

/// 首页与账号相关的状态：每月权益数据 + 当月领取状态。
///
/// 退出登录 / 登录成功时都需要重置，避免残留上一个账号的 userServiceId。
void _invalidateHomeUserBenefits(Ref ref) {
  ref
    ..invalidate(homeStaticDataProvider)
    ..invalidate(homeClaimingIdsProvider)
    ..invalidate(homeActiveUserServiceIdProvider);
}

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
    // 购物车 / 通知
    ..invalidate(cartPageProvider)
    ..invalidate(notificationListProvider);

  // 首页（每月权益等与账号相关，退出后重新请求 gethomeinfo）
  _invalidateHomeUserBenefits(ref);
  ref.invalidate(homeWelfarePopupProvider);
}
