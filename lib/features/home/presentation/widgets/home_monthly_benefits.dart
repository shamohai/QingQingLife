import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../app/theme/app_breakpoints.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../product/domain/repositories/product_repository.dart';
import '../../../../core/widgets/app_image.dart';

/// 每月权益展示卡片（支持横向滑动，对齐蓝湖设计规范）
class HomeMonthlyBenefits extends StatelessWidget {
  final List<HomeMonthlyBenefit> benefits;
  final Set<String> claimingIds;
  final int activeUserServiceId; // 当前当月激活的 userServiceId（>0 表示已领取）
  final bool isReceived; // 当月权益优惠券是否已领取
  final bool settlemented; // 是否已发货\已兑换\已核销
  final ValueChanged<HomeMonthlyBenefit>? onImageTap;
  final ValueChanged<HomeMonthlyBenefit>? onClaimTap;

  const HomeMonthlyBenefits({
    super.key,
    required this.benefits,
    this.claimingIds = const {},
    this.activeUserServiceId = 0,
    this.isReceived = false,
    this.settlemented = false,
    this.onImageTap,
    this.onClaimTap,
  });

  @override
  Widget build(BuildContext context) {
    final isExpanded = TwoPane.fits(context);
    final isWideSlab = context.isWideSlabPhone;
    final listHeight = isExpanded ? 145.0 : (isWideSlab ? 115.0 : 100.0);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(AppRadius.md))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题行：图标 + "每月权益" + 紧跟后方的副标题文字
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
              // 副标题文字紧跟在“每月权益”后边 (#ff8e8e93, 9sp)
              Expanded(
                child: Text(
                  '(权益月月享，每月只可领取一个)',
                  style: const TextStyle(
                    color: Color(0xFF8E8E93), // #ff8e8e93
                    fontSize: 9, // 9sp
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // 权益项横向可滑动列表
          if (benefits.isEmpty)
            const Text('暂无权益', style: AppTextStyles.bodySmall)
          else
            SizedBox(
              height: listHeight,
              // 桌面端 / Web 用鼠标拖拽也需要能横向滑动：
              // ScrollBehavior 默认 dragDevices 不含 mouse，按住拖动不会滚动列表。
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  dragDevices: const {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.stylus,
                    PointerDeviceKind.invertedStylus,
                    PointerDeviceKind.trackpad,
                  },
                ),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: benefits.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final benefit = benefits[index];
                    // 判断每个 item 的有效 userServiceId、isClaimed 和 isSettlemented 状态
                    final effectiveUserServiceId = activeUserServiceId > 0 ? activeUserServiceId : benefit.userServiceId;
                    final effectiveIsClaimed = effectiveUserServiceId > 0 || isReceived || benefit.isReceived;
                    final effectiveSettlemented = settlemented || benefit.settlemented;
                    final isClaiming = claimingIds.contains(benefit.id);

                    return _BenefitSlot(
                      benefit: benefit,
                      index: index,
                      userServiceId: effectiveUserServiceId,
                      isClaimed: effectiveIsClaimed,
                      isSettlemented: effectiveSettlemented,
                      isClaiming: isClaiming,
                      isExpanded: isExpanded,
                      onImageTap: onImageTap,
                      onClaimTap: onClaimTap,
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BenefitSlot extends StatelessWidget {
  final HomeMonthlyBenefit benefit;
  final int index;
  final int userServiceId;
  final bool isClaimed;
  final bool isSettlemented;
  final bool isClaiming;
  final bool isExpanded;
  final ValueChanged<HomeMonthlyBenefit>? onImageTap;
  final ValueChanged<HomeMonthlyBenefit>? onClaimTap;

  const _BenefitSlot({
    required this.benefit,
    required this.index,
    required this.userServiceId,
    required this.isClaimed,
    required this.isSettlemented,
    required this.isClaiming,
    required this.isExpanded,
    this.onImageTap,
    this.onClaimTap,
  });

  Widget _buildPlaceholder() {
    return Container(
      color: const Color(0xFFFFF0ED),
      child: const Center(child: Icon(Icons.stars, size: 24, color: Color(0xFFFB9126))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = benefit.imageUrl;
    final isWideSlab = context.isWideSlabPhone;
    final slotWidth = isExpanded ? 105.0 : (isWideSlab ? 85.0 : 70.0);
    final imageSize = isExpanded ? 105.0 : (isWideSlab ? 85.0 : 70.0);
    final buttonWidth = isExpanded ? 103.0 : (isWideSlab ? 83.0 : 68.0);

    final itemIdInt = int.tryParse(benefit.id) ?? 0;

    // 状态 1: isClaiming -> 按钮"处理中"
    // 状态 2: isClaimed 且 isSettlemented (当月已核销/已发货/已兑换):
    //        - 当 itemIdInt == benefit.settlmentedPid: 显示 "已兑换" (暖橙渐变底 + 细描边 + 深橙字 + 勾选图标)
    //        - 当 itemIdInt != benefit.settlmentedPid: 显示 "下月再来" (中性灰渐变底 + 细描边 + 深灰字)
    // 状态 3: isClaimed (当月已领取未兑换/未核销) -> 按钮"去兑换" (品牌橙)
    // 状态 4: !isClaimed (当月未领取) -> 按钮"领取" (品牌橙)
    final String buttonText;
    final Color buttonBgColor;
    final List<Color>? buttonGradient;
    final Color buttonTextColor;
    final Color buttonBorderColor;
    final bool buttonDisabled;
    final bool showCheckIcon;

    if (isClaiming) {
      buttonText = '处理中';
      buttonBgColor = const Color(0xFFEBEDF0);
      buttonGradient = null;
      buttonTextColor = const Color(0xFF86909C);
      buttonBorderColor = const Color(0xFFDCDEE3);
      buttonDisabled = true;
      showCheckIcon = false;
    } else if (isClaimed && isSettlemented) {
      final isRedeemedItem = (itemIdInt == benefit.settlmentedPid);
      if (isRedeemedItem) {
        buttonText = '已兑换';
        buttonBgColor = const Color(0xFFFFEBCB);
        buttonGradient = const [Color(0xFFFFF6E5), Color(0xFFFFE8C2)];
        buttonTextColor = const Color(0xFFB85C00);
        buttonBorderColor = const Color(0xFFFFD08A);
        showCheckIcon = true;
      } else {
        buttonText = '下月再来';
        buttonBgColor = const Color(0xFFEBEDF0);
        buttonGradient = const [Color(0xFFF3F4F6), Color(0xFFE8EAEE)];
        buttonTextColor = const Color(0xFF5C6370);
        buttonBorderColor = const Color(0xFFDCDEE3);
        showCheckIcon = false;
      }
      buttonDisabled = true;
    } else if (isClaimed) {
      buttonText = '去兑换';
      buttonBgColor = const Color(0xFFFB9126);
      buttonGradient = null;
      buttonTextColor = Colors.white;
      buttonBorderColor = Colors.transparent;
      buttonDisabled = false;
      showCheckIcon = false;
    } else {
      buttonText = '领取';
      buttonBgColor = const Color(0xFFFB9126);
      buttonGradient = null;
      buttonTextColor = Colors.white;
      buttonBorderColor = Colors.transparent;
      buttonDisabled = false;
      showCheckIcon = false;
    }

    return SizedBox(
      width: slotWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 权益图片
          GestureDetector(
            onTap: () => onImageTap?.call(benefit),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: imageSize,
              height: imageSize,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: (imageUrl == null || imageUrl.isEmpty)
                    ? _buildPlaceholder()
                    : AppNetworkImage(url: imageUrl, width: imageSize, height: imageSize, fit: BoxFit.cover, errorWidget: _buildPlaceholder()),
              ),
            ),
          ),
          const SizedBox(height: 6),
          // 胶囊按钮
          GestureDetector(
            onTap: buttonDisabled ? null : () => onClaimTap?.call(benefit),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: buttonWidth,
              height: 24,
              decoration: BoxDecoration(
                color: buttonGradient == null ? buttonBgColor : null,
                gradient: buttonGradient == null ? null : LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: buttonGradient),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: buttonBorderColor, width: buttonGradient == null ? 0 : 0.8),
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showCheckIcon) ...[Icon(Icons.check_circle_rounded, size: 10, color: buttonTextColor), const SizedBox(width: 2)],
                    Text(
                      buttonText,
                      style: TextStyle(
                        fontSize: 10,
                        color: buttonTextColor,
                        fontWeight: showCheckIcon ? FontWeight.w600 : FontWeight.w500,
                        height: 1.1,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
