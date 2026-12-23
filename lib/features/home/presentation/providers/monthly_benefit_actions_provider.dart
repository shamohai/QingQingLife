import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../../app/router/route_names.dart';
import '../../../../../core/providers/repository_providers.dart';
import '../../../../../core/widgets/app_toast.dart';
import '../../../points/mall/presentation/widgets/tips_dialog.dart';
import '../../../product/domain/repositories/product_repository.dart';
import 'home_monthly_benefit_state_providers.dart';

/// 每月权益的点击行为（首页与「我的 → 会员详情」共用）。
///
/// 会员详情页直接复用首页的 HomeMonthlyBenefits 组件，
/// 交互逻辑也集中在这里，避免两个页面各写一份导致行为漂移。
final monthlyBenefitActionsProvider = Provider<MonthlyBenefitActions>((ref) {
  return MonthlyBenefitActions(ref);
});

/// 每月权益的图片 / 按钮点击处理。
class MonthlyBenefitActions {
  const MonthlyBenefitActions(this._ref);

  final Ref _ref;

  /// 点击权益图片：
  /// 已领取未核销 → 确认订单；已核销 → 提示；未领取 → 权益商品详情。
  void onImageTap(BuildContext context, HomeMonthlyBenefit benefit) {
    final activeUserServiceId = _ref.read(homeActiveUserServiceIdProvider);
    final effectiveUserServiceId = activeUserServiceId > 0 ? activeUserServiceId : benefit.userServiceId;
    final effectiveIsClaimed = effectiveUserServiceId > 0 || benefit.isReceived;
    final effectiveSettlemented = benefit.settlemented;

    if (effectiveIsClaimed && !effectiveSettlemented) {
      final path = '${RouteNames.confirmOrder.replaceFirst(':id', benefit.id)}?userServiceId=$effectiveUserServiceId';
      GoRouter.of(context).push(path);
    } else if (effectiveIsClaimed && effectiveSettlemented) {
      showDialog<void>(
        context: context,
        builder: (_) => const DialogOffFold(
          child: TipsDialog(title: '提示', content: '一个月只能领取一次哦，您可以下月再次领取', confirmText: '关闭'),
        ),
      );
    } else {
      final path = RouteNames.serviceProductDetailPath(productId: benefit.id);
      GoRouter.of(context).push(path);
    }
  }

  /// 点击领取按钮：与首页完全一致的领取流程。
  Future<void> onClaimTap(BuildContext context, HomeMonthlyBenefit benefit) async {
    final activeUserServiceId = _ref.read(homeActiveUserServiceIdProvider);
    final effectiveUserServiceId = activeUserServiceId > 0 ? activeUserServiceId : benefit.userServiceId;
    final effectiveIsClaimed = effectiveUserServiceId > 0 || benefit.isReceived;
    final effectiveSettlemented = benefit.settlemented;

    if (effectiveIsClaimed && !effectiveSettlemented) {
      final path = '${RouteNames.confirmOrder.replaceFirst(':id', benefit.id)}?userServiceId=$effectiveUserServiceId';
      GoRouter.of(context).push(path);
      return;
    }

    if (effectiveIsClaimed && effectiveSettlemented) return;

    final serviceIdInt = benefit.serviceId > 0 ? benefit.serviceId : (int.tryParse(benefit.id) ?? 0);
    if (serviceIdInt <= 0) {
      if (!context.mounted) return;
      AppToast.show(context, '无效的权益ID');
      return;
    }

    final claimingNotifier = _ref.read(homeClaimingIdsProvider.notifier);
    final claiming = _ref.read(homeClaimingIdsProvider);
    if (claiming.contains(benefit.id)) return;

    claimingNotifier.add(benefit.id);
    try {
      final response = await _ref.read(memberRepositoryProvider).receiveUserService(serviceId: serviceIdInt);
      if (!context.mounted) return;
      if (response.code == 107 || response.message.contains('请登录')) {
        AppToast.show(context, '请先登录');
        GoRouter.of(context).push(RouteNames.login);
        return;
      }
      if (!response.success || response.data == null) {
        AppToast.show(context, response.message.isNotEmpty ? response.message : '领取失败，请稍后重试');
        return;
      }

      final result = response.data!;
      final newUserServiceId = result.userServiceId;

      if (newUserServiceId > 0) {
        _ref.read(homeActiveUserServiceIdProvider.notifier).set(newUserServiceId);
        AppToast.show(context, '领取成功');

        final confirmPath = '${RouteNames.confirmOrder.replaceFirst(':id', benefit.id)}?userServiceId=$newUserServiceId';
        GoRouter.of(context).push(confirmPath);
      } else {
        AppToast.show(context, result.isDuplicate ? '该权益当月已领取' : '领取失败，未获取到有效权益');
      }
    } catch (e) {
      if (!context.mounted) return;
      AppToast.show(context, '领取异常: $e');
    } finally {
      claimingNotifier.remove(benefit.id);
    }
  }
}
