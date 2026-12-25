import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_empty.dart';
import '../../../../core/widgets/app_error.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/right_bar_inset_padding.dart';
import '../../data/models/coupon_group_model.dart';
import '../../data/models/integrated_coupon_model.dart';
import '../../data/models/service_coupon_model.dart';
import '../providers/integrated_coupon_list_provider.dart';
import '../widgets/coupon_group_card.dart';
import '../widgets/integrated_coupon_detail_sheet.dart';
import '../widgets/locked_red_packet_detail_sheet.dart';
import '../widgets/service_coupon_action_sheet.dart';
import '../widgets/service_coupon_transfer_dialog.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';

class IntegratedCouponListPage extends ConsumerStatefulWidget {
  const IntegratedCouponListPage({super.key});

  @override
  ConsumerState<IntegratedCouponListPage> createState() => _IntegratedCouponListPageState();
}

class _IntegratedCouponListPageState extends ConsumerState<IntegratedCouponListPage> {
  static const _visibleStatuses = [
    IntegratedCouponSearchStatus.valid,
    IntegratedCouponSearchStatus.transferring,
    IntegratedCouponSearchStatus.settlemented,
    IntegratedCouponSearchStatus.expired,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(integratedCouponListProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(integratedCouponListProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Colors.white),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: Image.asset('assets/images/member/about_lake_bg.png', width: double.infinity, fit: BoxFit.fitWidth),
              ),
            ),
            RightBarInsetPadding(
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    AppPageHeader(
                      title: '我的卡券',
                      onBack: () => context.pop(),
                      titleStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xFF000000), height: 1.2),
                      iconColor: Colors.black,
                    ),
                    _buildTabs(state),
                    Expanded(
                      child: RefreshIndicator(onRefresh: () => ref.read(integratedCouponListProvider.notifier).load(), child: _buildContent(state)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs(IntegratedCouponListState state) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          for (final status in _visibleStatuses)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => ref.read(integratedCouponListProvider.notifier).selectStatus(status),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      status.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: status == state.status ? FontWeight.w600 : FontWeight.w400,
                        color: status == state.status ? const Color(0xFF173A70) : AppColors.onSurface,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(width: 30, height: 3, color: status == state.status ? const Color(0xFF1F4E8C) : Colors.transparent),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContent(IntegratedCouponListState state) {
    if (state.loading && state.coupons.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [SizedBox(height: 300, child: AppLoading())],
      );
    }

    if (state.errorMessage != null && state.coupons.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 320,
            child: AppError(message: state.errorMessage!, onRetry: () => ref.read(integratedCouponListProvider.notifier).load()),
          ),
        ],
      );
    }

    if (state.coupons.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 320,
            child: AppEmpty(message: '暂无${state.status.label}卡券', icon: Icons.confirmation_num_outlined),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSpacing.compactPageMargin, AppSpacing.sm, AppSpacing.compactPageMargin, AppSpacing.xxxl),
      itemCount: state.coupons.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final coupon = state.coupons[index];
        final status = _cardStatus(coupon, state.status);
        return CouponGroupCard(
          coupon: coupon.toCardModel(status),
          typeLabel: coupon.type?.label ?? '卡券',
          statusOverride: status,
          actionLabelOverride: status == CouponGroupStatus.expired && coupon.statusName.isNotEmpty ? coupon.statusName : null,
          onTap: () => _onCouponTap(context, coupon, state.status),
        );
      },
    );
  }

  static CouponGroupStatus _cardStatus(IntegratedCouponInfo coupon, IntegratedCouponSearchStatus status) {
    return switch (status) {
      IntegratedCouponSearchStatus.valid => coupon.isValid ? CouponGroupStatus.valid : CouponGroupStatus.expired,
      IntegratedCouponSearchStatus.invalid => CouponGroupStatus.expired,
      IntegratedCouponSearchStatus.transferring => CouponGroupStatus.transferring,
      IntegratedCouponSearchStatus.settlemented => CouponGroupStatus.used,
      IntegratedCouponSearchStatus.expired => CouponGroupStatus.expired,
    };
  }

  Future<void> _onCouponTap(BuildContext context, IntegratedCouponInfo coupon, IntegratedCouponSearchStatus status) async {
    switch (coupon.type) {
      case IntegratedCouponType.service:
        await _onServiceCouponTap(context, coupon, status);
        break;
      case IntegratedCouponType.cash:
        if (coupon.couponCode.isEmpty) {
          await _showCouponInfo(context, coupon);
        } else {
          await showModalBottomSheet<void>(
            context: context,
            constraints: adaptiveBottomSheetConstraints(context),
            backgroundColor: Colors.transparent,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => LockedRedPacketDetailSheet(couponSn: coupon.couponCode),
          );
        }
        break;
      case IntegratedCouponType.tyd:
        await _showCouponInfo(context, coupon);
        break;
      case null:
        AppToast.show(context, '暂不支持查看此类卡券');
        break;
    }
  }

  Future<void> _onServiceCouponTap(BuildContext context, IntegratedCouponInfo coupon, IntegratedCouponSearchStatus status) async {
    final serviceCoupon = _toServiceCoupon(coupon, status);
    final transferring = status == IntegratedCouponSearchStatus.transferring || coupon.giveState == 1;
    if (serviceCoupon.status != ServiceCouponStatus.valid && !transferring) {
      await _showCouponInfo(context, coupon);
      return;
    }

    final action = await showModalBottomSheet<String>(
      context: context,
      constraints: adaptiveBottomSheetConstraints(context),
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => ServiceCouponActionSheet(
        couponName: coupon.origCouponName,
        canDeliver: !transferring && coupon.canDeliver,
        canTransfer: !transferring && coupon.canTransfer,
        actionLabels: transferring ? const ['取消转赠'] : null,
      ),
    );
    if (!context.mounted || action == null) return;

    if (action == '取消转赠') {
      final result = await runServiceCouponCancelTransferFlow(context: context, ref: ref, coupon: serviceCoupon);
      if (result?.success == true && mounted) await ref.read(integratedCouponListProvider.notifier).load();
      return;
    }

    if (action == '到店使用') {
      final refreshed = await context.push<bool>(RouteNames.serviceCouponUse, extra: serviceCoupon);
      if (!mounted || refreshed != true) return;
      await ref.read(integratedCouponListProvider.notifier).load();
      return;
    }

    if (action == '转增好友') {
      final result = await runServiceCouponTransferFlow(context: context, ref: ref, coupon: serviceCoupon);
      if (result?.success == true && mounted) await ref.read(integratedCouponListProvider.notifier).load();
      return;
    }

    if (action == '快递到家') {
      if (serviceCoupon.serviceCouponId <= 0) {
        AppToast.show(context, '服务券信息无效，请刷新后重试');
        return;
      }
      await context.push(RouteNames.serviceCouponConfirmOrderPath(serviceCouponId: serviceCoupon.serviceCouponId, count: 1));
    }
  }

  ServiceCouponInfo _toServiceCoupon(IntegratedCouponInfo coupon, IntegratedCouponSearchStatus status) {
    final couponStatus = switch (status) {
      IntegratedCouponSearchStatus.valid => coupon.isValid ? ServiceCouponStatus.valid : ServiceCouponStatus.invalid,
      IntegratedCouponSearchStatus.invalid => ServiceCouponStatus.invalid,
      IntegratedCouponSearchStatus.transferring => ServiceCouponStatus.transferring,
      IntegratedCouponSearchStatus.settlemented || IntegratedCouponSearchStatus.expired => ServiceCouponStatus.invalid,
    };
    return ServiceCouponInfo(
      canDeliver: coupon.canDeliver,
      canTransfer: coupon.canTransfer,
      couponName: coupon.origCouponName,
      couponSn: coupon.couponCode,
      couponTypeId: coupon.origCouponTypeId,
      endTime: coupon.endTime,
      money: coupon.money,
      num: coupon.couponCount,
      remark: coupon.remark,
      serviceCouponId: coupon.origCouponId,
      shareGroup: coupon.shareGroup,
      status: coupon.giveState == 1 ? ServiceCouponStatus.transferring : couponStatus,
      statusText: coupon.statusName,
      userSettlement: coupon.userSettlement,
    );
  }

  Future<void> _showCouponInfo(BuildContext context, IntegratedCouponInfo coupon) {
    return showModalBottomSheet<void>(
      context: context,
      constraints: adaptiveBottomSheetConstraints(context),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => IntegratedCouponDetailSheet(coupon: coupon),
    );
  }
}
