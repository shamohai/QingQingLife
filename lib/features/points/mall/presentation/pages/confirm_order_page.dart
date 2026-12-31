import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/widgets/app_error.dart';
import '../../../../../core/widgets/app_loading.dart';
import '../../../../../core/widgets/duo_bar_inset.dart';
import '../../../../../app/router/route_names.dart';
import '../../../../home/presentation/providers/home_monthly_benefit_state_providers.dart';
import '../../../../home/presentation/providers/home_static_data_provider.dart';
import '../../../../member/domain/repositories/member_repository.dart';
import '../../../../member/presentation/providers/member_level_provider.dart';
import '../../../../member/presentation/widgets/address_select_sheet.dart';
import '../../data/models/points_payment_success_data.dart';
import '../../data/models/pre_credit_order_info_model.dart';
import '../../../../product/data/models/product_detail_model.dart';
import '../providers/confirm_order_provider.dart';
import '../widgets/confirm_order_bottom_bar.dart';
import '../widgets/confirm_order_header.dart';
import '../widgets/confirm_order_product_card.dart';
import '../widgets/confirm_order_redeemer_form.dart';
import '../widgets/order_page_background.dart';
import '../../../../../core/widgets/right_bar_inset_padding.dart';
import '../../../../../core/widgets/app_toast.dart';
import '../../../../../app/theme/app_colors.dart';

class ConfirmOrderPage extends ConsumerWidget {
  final String productId;
  final int? userServiceId;

  const ConfirmOrderPage({super.key, required this.productId, this.userServiceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectiveUserServiceId = userServiceId ?? 0;
    final arg = PointsConfirmOrderArg(productId: productId, userServiceId: effectiveUserServiceId);
    final orderState = ref.watch(pointsConfirmOrderProvider(arg));
    ref.listen(pointsConfirmOrderProvider(arg), (previous, next) {
      if (previous?.isPreOrderValidating == true && !next.isPreOrderValidating && next.quantityValidationError != null) {
        AppToast.show(context, next.quantityValidationError!);
      }
    });

    // 让位交给 body：AppBar 与底部栏的背景仍铺满，内容各自让开竖栏
    return Scaffold(
      backgroundColor: AppColors.servicePageBackground,
      appBar: ConfirmOrderNavBar(onBack: () => Navigator.of(context).pop()),
      body: RightBarInsetPadding(
        child: orderState.preOrderInfoAsync.when(
          loading: () => const Center(child: AppLoading()),
          error: (error, stack) => Center(
            child: AppError(message: '预下单信息加载失败: $error', onRetry: () => ref.invalidate(pointsConfirmOrderProvider(arg))),
          ),
          data: (preInfo) {
            final product = preInfo.product;
            if (product == null) {
              return const Center(child: AppError(message: '订单商品信息缺失，请返回重试'));
            }
            return _buildContent(context, ref, product, arg, orderState, preInfo);
          },
        ),
      ),
      // 底栏与 body 一样让开右侧竖栏，并在 Duo 竖栏模式下按 Body 边距内缩
      bottomNavigationBar: RightBarInsetPadding(
        child: DuoBarInset(
          child: orderState.preOrderInfoAsync.when(
            data: (preInfo) {
              final product = preInfo.product;
              return product == null ? const SizedBox(height: 56) : _buildBottomBar(ref, arg, product);
            },
            loading: () => const SizedBox(height: 56),
            error: (_, _) => const SizedBox(height: 56),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    ProductDetail product,
    PointsConfirmOrderArg arg,
    PointsConfirmOrderState orderState,
    PreCreditOrderInfoModel preInfo,
  ) {
    final recvrType = preInfo.recvrType;

    return Stack(
      children: [
        // 背景：普通竖屏上半部纯色、下半部湖景；宽屏 / 折叠屏整页铺满（见 OrderPageBackground）。
        // Duo 竖栏模式下与正文卡片同宽，普通手机铺满。
        const Positioned.fill(child: DuoBarInset(child: OrderPageBackground())),
        // 内容滚动区
        Positioned.fill(
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // 1. 实物商品展示收货地址卡片
              if (recvrType == RecvrType.shipAddress)
                SliverToBoxAdapter(
                  child: orderState.addressAsync.when(
                    data: (address) => ConfirmOrderHeader(
                      address: address,
                      onAddAddress: () => _addAddress(context, ref, arg),
                      onEditAddress: () => _selectAddress(context, ref, arg, address),
                    ),
                    loading: () => const ConfirmOrderHeader(isLoading: true),
                    error: (_, _) => ConfirmOrderHeader(onAddAddress: () => _addAddress(context, ref, arg)),
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 10)),

              // 2. 商品卡片（数量）
              SliverToBoxAdapter(
                child: ConfirmOrderProductCard(
                  product: product,
                  quantity: orderState.quantity,
                  isQuantityEditable: orderState.isQuantityEditable && !orderState.isPreOrderValidating,
                  isQuantityValidating: orderState.isPreOrderValidating,
                  isBenefit: orderState.userServiceId > 0,
                  onIncrement: () => ref.read(pointsConfirmOrderProvider(arg).notifier).increment(),
                  onDecrement: () => ref.read(pointsConfirmOrderProvider(arg).notifier).decrement(),
                  onQuantityChanged: (newQty) {
                    ref.read(pointsConfirmOrderProvider(arg).notifier).setQuantity(newQty);
                  },
                ),
              ),

              // 3. 充值账号/手机号卡密模式展示表单
              if (recvrType == RecvrType.recvrMobile)
                SliverToBoxAdapter(
                  child: ConfirmOrderRedeemerForm(
                    initialPhone: preInfo.defaultRechargeMobile,
                    onPhoneChanged: (phone) => ref.read(pointsConfirmOrderProvider(arg).notifier).setRedeemerPhone(phone),
                    onSubmitted: () => _handleSubmit(context, ref, arg),
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 78)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(WidgetRef ref, PointsConfirmOrderArg arg, ProductDetail product) {
    final orderState = ref.watch(pointsConfirmOrderProvider(arg));

    return orderState.preOrderInfoAsync.when(
      data: (preInfo) => ConfirmOrderBottomBar(
        product: product,
        quantity: orderState.quantity,
        pointsBalance: preInfo.credit,
        isSubmitting: orderState.isSubmitting || orderState.isPreOrderValidating,
        isBenefit: orderState.userServiceId > 0,
        onSubmit: () => _handleSubmit(ref.context, ref, arg),
      ),
      loading: () => const SizedBox(height: 56),
      error: (_, _) => const SizedBox(height: 56),
    );
  }

  Future<void> _selectAddress(BuildContext context, WidgetRef ref, PointsConfirmOrderArg arg, MemberAddress? current) async {
    final selected = await showAddressSelectSheet(context, selectedId: current?.id);
    if (!context.mounted) return;
    final notifier = ref.read(pointsConfirmOrderProvider(arg).notifier);
    if (selected != null) {
      notifier.setAddress(selected);
    } else {
      // 未点选（仅管理地址或直接关闭）：按最新地址列表回读，处理编辑、删除、设默认后的结果。
      await notifier.syncAddressFromList();
    }
  }

  Future<void> _addAddress(BuildContext context, WidgetRef ref, PointsConfirmOrderArg arg) async {
    final saved = await context.push<MemberAddress>(RouteNames.addressAdd);
    if (!context.mounted) return;
    final notifier = ref.read(pointsConfirmOrderProvider(arg).notifier);
    if (saved != null) {
      notifier.setAddress(saved);
    } else {
      await notifier.refreshAddress();
    }
  }

  Future<void> _handleSubmit(BuildContext context, WidgetRef ref, PointsConfirmOrderArg arg) async {
    final notifier = ref.read(pointsConfirmOrderProvider(arg).notifier);
    final submitResult = await notifier.submitOrder();

    if (!context.mounted) return;

    if (submitResult.success && submitResult.data != null) {
      final res = submitResult.data!;
      // 权益下单成功后，首页每月权益的领取/核销状态已变化，需要按服务端最新数据重新加载。
      // 服务券订单（serviceCouponBuyOrder）不涉及 userServiceId，不影响首页每月权益，因此排除。
      final orderType = ref.read(pointsConfirmOrderProvider(arg)).preOrderInfoAsync.value?.orderType;
      if (arg.userServiceId > 0 && orderType != OrderType.serviceCouponBuyOrder) {
        ref
          ..invalidate(homeStaticDataProvider)
          ..invalidate(homeActiveUserServiceIdProvider);
        // 会员详情页的每月权益同样依赖服务端领取/核销状态，需要重新拉取 getrankdetail
        ref.read(memberLevelProvider.notifier).load();
      }
      context.push(
        RouteNames.paymentResult,
        extra: PointsPaymentSuccessData(orderNo: res.orderNo, transactionNo: res.orderId, pointsDeducted: res.pointsDeducted, orderId: res.orderId),
      );
    } else {
      final errorMsg = submitResult.message.isNotEmpty ? submitResult.message : '提交订单失败';
      AppToast.show(context, errorMsg);
    }
  }
}
