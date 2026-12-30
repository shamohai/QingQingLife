import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/auth_redirect.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_breakpoints.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../../core/widgets/duo_bar_inset.dart';
import '../../../../core/widgets/right_bar_inset_padding.dart';
import '../../../points/mall/data/models/get_recommend_product_list_model.dart';
import '../../data/models/product_detail_model.dart';
import 'purchase_bar.dart';
import '../../../points/mall/presentation/widgets/exchange_confirm_dialog.dart';
import '../../../points/mall/presentation/widgets/tips_dialog.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../app/theme/app_colors.dart';

/// 积分商城服务商品详情 — 固定底部操作栏
///
/// 深蓝色渐变胶囊按钮，固定在页面底部，不随滚动移动。
/// 尺寸严格按设计稿归一化：bar 71px，CTA 337×42px。
class BottomActionBar extends ConsumerWidget {
  final ProductDetail product;
  final String productId;
  final int? userServiceId;

  const BottomActionBar({super.key, required this.product, required this.productId, this.userServiceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 普通商品：沿用普通商品页底栏；购物车入口与“加入购物车”仅畅销产品显示
    if (!product.isCredit) {
      return RightBarInsetPadding(
        child: PurchaseBar(
          showCart: product.productType == CreditProductType.ordinary,
          onHome: () => context.go(RouteNames.home),
          onService: () => AppToast.show(context, '当前为本地预览，联系客服功能待接入'),
          onCart: () => context.push(RouteNames.cart),
          onAdd: () => context.push(RouteNames.cart),
          onBuy: () => context.push(RouteNames.mallConfirmOrder),
        ),
      );
    }

    // 先让开右侧竖栏（容器止于竖栏左侧），再按页面 Body 边距内缩，左右因此对称。
    // SafeArea 不处理右侧，避免同一竖栏让两次。
    // Duo 竖栏模式下按钮直接与正文卡片左右对齐；普通手机保留 20 的设计留白。
    final double sideMargin = AppBreakpoints.hasRightSidebar(context) ? 0 : 20;
    return RightBarInsetPadding(
      child: DuoBarInset(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: const BoxDecoration(color: Colors.white),
          child: SafeArea(
            top: false,
            right: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: GestureDetector(
                  onTap: () => _handleExchange(context, ref),
                  child: Container(
                    width: double.infinity,
                    margin: EdgeInsets.symmetric(horizontal: sideMargin),
                    height: 42,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [AppColors.serviceCtaGradStart, AppColors.primary]),
                    ),
                    child: const Center(
                      child: Text(
                        '立即兑换',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleExchange(BuildContext context, WidgetRef ref) async {
    // 详情页允许访客浏览；仅在点击兑换时校验登录，并把登录后的目标设为当前详情页。
    // 登录成功后不自动重放兑换，避免未经用户再次确认就发起兑换流程。
    final session = ref.read(sessionProvider.notifier);
    await session.ensureInitialized();
    final isLoggedIn = ref.read(sessionProvider) == SessionState.authenticated;

    if (!context.mounted) return;

    if (!isLoggedIn) {
      final returnTo = GoRouterState.of(context).uri.toString();
      GoRouter.of(context).push(loginLocationFor(returnTo));
      return;
    }

    final effectiveId = productId.isNotEmpty ? productId : (product.id.isNotEmpty ? product.id : 'service_001');

    if (product.productType == CreditProductType.serviceCouponSale) {
      final serviceCouponId = product.serviceCoupon?.couponConfigId ?? int.tryParse(effectiveId) ?? 0;
      if (serviceCouponId <= 0) {
        AppToast.show(context, '服务券信息无效，请稍后重试');
        return;
      }
      GoRouter.of(context).push(RouteNames.serviceCouponConfirmOrderPath(serviceCouponId: serviceCouponId, count: 1));
      return;
    }

    // 2. auth 权限判断
    if (product.auth) {
      // 有权限 → 弹出兑换确认弹窗（蓝湖设计稿样式）
      final confirmed = await showDialog<bool>(
        context: context,
        barrierColor: const Color(0x4D000000),
        barrierDismissible: false,
        builder: (_) => const ExchangeConfirmDialog(),
      );
      if (!context.mounted) return;
      if (confirmed == true) {
        GoRouter.of(context).push(RouteNames.confirmOrderPath(productId: effectiveId, userServiceId: userServiceId));
      }
    } else {
      if (!context.mounted) return;
      // 无权限 → 弹 Tips 提示框
      await showDialog<bool>(
        context: context,
        barrierColor: const Color(0x4D000000), // rgba(0,0,0,0.3)
        builder: (_) => TipsDialog(title: '提示', content: (product.authTips?.isEmpty ?? true) ? '当前暂无兑换权限' : product.authTips!, confirmText: '确定'),
      );
    }
  }
}
