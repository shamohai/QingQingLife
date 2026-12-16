import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_image.dart';
import '../providers/member_level_provider.dart';
import 'member_benefit_lock_badge.dart';
import '../../../../app/theme/app_colors.dart';

/// 会员详情页 - 每月权益（白色圆角卡片，横向滚动的权益券）
///
/// 设计稿：标题行「🎁 每月权益 (权益月月享，每月只可领取一个)」，
/// 下方为横向滚动的券面 + 已拥有时的橙色「领取」按钮。
///
/// 数据：来自 getRankDetail（POST /api/sys/app/getrankdetail）的 monthlyproductlist，
/// 券面绑定 ServiceProductItem 的 productimg，领取状态绑定 isreceived。
/// hasowned=false 时不展示领取按钮，并在券面底部展示锁标识。
///
/// 券面直接使用接口返回的 productimg（无圆角/底色/遮罩），缺图时留空。
/// 领取通过 ReceiveUserService 完成。
class MemberMonthlyBenefits extends ConsumerWidget {
  final List<MemberMonthlyCoupon> coupons;
  final Future<void> Function(MemberMonthlyCoupon coupon) onCouponTap;

  const MemberMonthlyBenefits({super.key, required this.coupons, required this.onCouponTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final receivingServiceIds = ref.watch(memberLevelProvider.select((state) => state.receivingServiceIds));
    final hasOwnedCoupon = coupons.any((coupon) => coupon.hasOwned);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 标题行 ────────────────────────────────────────────────
          Row(
            children: [
              const Icon(Icons.card_giftcard, size: 18, color: Color(0xFFFF9D2E)),
              const SizedBox(width: 4),
              const Text(
                '每月权益',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.onSurface),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '(权益月月享，每月只可领取一个)',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w400, color: Color(0xFF999999)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ── 横向滚动券面 ─────────────────────────────────────────
          SizedBox(
            height: hasOwnedCoupon ? 126 : 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: coupons.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                return _CouponItem(
                  coupon: coupons[index],
                  receiving: receivingServiceIds.contains(coupons[index].serviceId),
                  onReceive: () => onCouponTap(coupons[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 单张权益券：券面 + 领取按钮
class _CouponItem extends StatelessWidget {
  final MemberMonthlyCoupon coupon;
  final bool receiving;
  final VoidCallback? onReceive;

  const _CouponItem({required this.coupon, required this.receiving, required this.onReceive});

  /// 按钮文案：
  /// - 已核销（monthlyservicesettlemented 有值）时，本券产品 id 等于已核销产品 id → 「已领取」，
  ///   否则 → 「下月再领」；
  /// - 未核销时沿用原有「处理中 / 去使用 / 领取」。
  String get _buttonText {
    if (receiving) return '处理中';
    if (coupon.hasSettlementedProduct) {
      return coupon.pid == coupon.settlementedProductId ? '已领取' : '下月再领';
    }
    return coupon.isReceived ? '去使用' : '领取';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: receiving ? null : onReceive,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── 券面：未拥有时在底部叠加锁标识 ─────────────────────
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              _CouponFace(coupon: coupon),
              if (!coupon.hasOwned) const Positioned(bottom: -4, child: MemberBenefitLockBadge()),
            ],
          ),

          // ── 已拥有时展示领取 / 去使用按钮 ───────────────────────
          if (coupon.hasOwned) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              decoration: BoxDecoration(
                color: receiving
                    ? const Color(0xFFC9CDD4)
                    : coupon.isReceived
                    ? const Color(0xFF4D8DFF)
                    : const Color(0xFFFF8C1F),
                borderRadius: const BorderRadius.all(Radius.circular(999)),
              ),
              child: Text(
                _buttonText,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white, height: 1.3),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 券面：直接使用接口下发的 productimg，不加圆角、底色与文字遮罩。
class _CouponFace extends StatelessWidget {
  final MemberMonthlyCoupon coupon;

  const _CouponFace({required this.coupon});

  @override
  Widget build(BuildContext context) {
    final productImage = coupon.productImg?.trim() ?? '';
    const empty = SizedBox(width: 92, height: 92);
    if (productImage.isEmpty) return empty;

    return SizedBox(
      width: 92,
      height: 92,
      child: AppNetworkImage(
        url: productImage,
        fit: BoxFit.cover,
        memCacheWidth: (92 * MediaQuery.devicePixelRatioOf(context)).round(),
        memCacheHeight: (92 * MediaQuery.devicePixelRatioOf(context)).round(),
        errorWidget: empty,
      ),
    );
  }
}
