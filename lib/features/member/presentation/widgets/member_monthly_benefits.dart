import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../app/theme/app_breakpoints.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/widgets/app_image.dart';
import '../providers/member_level_provider.dart';
import 'member_benefit_lock_badge.dart';

/// 会员详情页 - 每月权益横向列表。
///
/// 数据来自 getrankdetail（[MemberMonthlyCoupon]），与首页的每月权益（gethomeinfo）是两套接口，
/// 因此独立实现，不复用首页组件。
///
/// hasOwned=false 时：图片底部展示锁，且不展示领取按钮（占位保持行高一致）。
class MemberMonthlyBenefits extends StatelessWidget {
  final List<MemberMonthlyCoupon> coupons;
  final Set<int> receivingServiceIds;
  final ValueChanged<MemberMonthlyCoupon> onImageTap;
  final ValueChanged<MemberMonthlyCoupon> onButtonTap;

  const MemberMonthlyBenefits({
    super.key,
    required this.coupons,
    required this.receivingServiceIds,
    required this.onImageTap,
    required this.onButtonTap,
  });

  @override
  Widget build(BuildContext context) {
    final isExpanded = TwoPane.fits(context);
    final isWideSlab = context.isWideSlabPhone;
    final imageSize = isExpanded ? 105.0 : (isWideSlab ? 85.0 : 70.0);
    // 列表高度 = 图片 + 领取按钮（仅当存在已拥有的权益时才有按钮）
    final hasButton = coupons.any((c) => c.hasOwned);
    final listHeight = imageSize + (hasButton ? 30.0 : 0.0);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(AppRadius.md))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/images/home/kingkong_member.png',
                width: 24,
                height: 24,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(color: Color(0xFFE53935), shape: BoxShape.circle),
                  child: const Icon(Icons.card_membership, size: 10, color: Colors.white),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text('每月权益', style: AppTextStyles.headlineSmall),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  '(权益月月享，每月只可领取一个)',
                  style: TextStyle(color: Color(0xFF8E8E93), fontSize: 9),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: listHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: coupons.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final coupon = coupons[index];
                return _MonthlyCell(
                  coupon: coupon,
                  receiving: receivingServiceIds.contains(coupon.serviceId),
                  isExpanded: isExpanded,
                  isWideSlab: isWideSlab,
                  onImageTap: () => onImageTap(coupon),
                  onButtonTap: () => onButtonTap(coupon),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 单个每月权益：图片（未拥有时带锁）+ 状态按钮（未拥有时不显示）
class _MonthlyCell extends StatelessWidget {
  final MemberMonthlyCoupon coupon;
  final bool receiving;
  final bool isExpanded;
  final bool isWideSlab;
  final VoidCallback onImageTap;
  final VoidCallback onButtonTap;

  const _MonthlyCell({
    required this.coupon,
    required this.receiving,
    required this.isExpanded,
    required this.isWideSlab,
    required this.onImageTap,
    required this.onButtonTap,
  });

  static const Color _brandOrange = Color(0xFFFB9126);

  @override
  Widget build(BuildContext context) {
    final slotWidth = isExpanded ? 105.0 : (isWideSlab ? 85.0 : 70.0);
    final imageSize = slotWidth;
    final buttonWidth = isExpanded ? 103.0 : (isWideSlab ? 83.0 : 68.0);
    final imageUrl = coupon.productImg?.trim();

    return SizedBox(
      width: slotWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: onImageTap,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: imageSize,
              height: imageSize,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    (imageUrl == null || imageUrl.isEmpty)
                        ? _placeholder()
                        : AppNetworkImage(url: imageUrl, width: imageSize, height: imageSize, fit: BoxFit.cover, errorWidget: _placeholder()),
                    if (!coupon.hasOwned)
                      const Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: MemberBenefitLockBadge(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // 未拥有的权益不渲染按钮，不占位
          if (coupon.hasOwned) ...[const SizedBox(height: 6), _buildButton(buttonWidth)],
        ],
      ),
    );
  }

  Widget _buildButton(double width) {
    final isClaimed = coupon.hasReceived || coupon.userServiceId > 0 || coupon.isReceived;
    final isSettled = coupon.hasSettlementedProduct;

    final String text;
    final bool disabled;
    final Color bg;
    final Color fg;
    final Color border;
    List<Color>? gradient;

    if (receiving) {
      text = '处理中';
      disabled = true;
      bg = const Color(0xFFEBEDF0);
      fg = const Color(0xFF86909C);
      border = const Color(0xFFDCDEE3);
    } else if (isClaimed && isSettled) {
      final redeemed = coupon.pid == coupon.settlementedProductId;
      text = redeemed ? '已兑换' : '下月再来';
      disabled = true;
      bg = const Color(0xFFEBEDF0);
      fg = redeemed ? const Color(0xFFB85C00) : const Color(0xFF5C6370);
      border = redeemed ? const Color(0xFFFFD08A) : const Color(0xFFDCDEE3);
      gradient = redeemed ? const [Color(0xFFFFF6E5), Color(0xFFFFE8C2)] : const [Color(0xFFF3F4F6), Color(0xFFE8EAEE)];
    } else if (isClaimed) {
      text = '去兑换';
      disabled = false;
      bg = _brandOrange;
      fg = Colors.white;
      border = Colors.transparent;
    } else {
      text = '领取';
      disabled = false;
      bg = _brandOrange;
      fg = Colors.white;
      border = Colors.transparent;
    }

    return GestureDetector(
      onTap: disabled ? null : onButtonTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: width,
        height: 24,
        decoration: BoxDecoration(
          color: gradient == null ? bg : null,
          gradient: gradient == null ? null : LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: gradient),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border, width: gradient == null ? 0 : 0.8),
        ),
        alignment: Alignment.center,
        child: Text(text, style: TextStyle(fontSize: 10, color: fg, fontWeight: FontWeight.w500, height: 1.1, letterSpacing: 0.2)),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFFFF0ED),
      child: const Center(child: Icon(Icons.stars, size: 24, color: _brandOrange)),
    );
  }
}
