import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_image.dart';
import '../../data/models/coupon_group_model.dart';

/// 两种卡券样式共用宽高比，保证同一列表宽度下高度严格一致。
const double _couponCardAspectRatio = 4;

/// coverImage 为空时的默认票券底图（资源自带票券轮廓、缺口与右侧操作区）。
const String _fallbackCouponBackground = 'assets/images/member/bg-coupon.png';

/// 灰度矩阵：已使用 / 已过期的卡券对底图去色，保持与现有灰色样式一致，不影响上层文字。
const List<double> _grayscaleMatrix = <double>[0.299, 0.587, 0.114, 0, 0.10, 0.299, 0.587, 0.114, 0, 0.10, 0.299, 0.587, 0.114, 0, 0.10, 0, 0, 0, 1, 0];

/// 以下比例来自 bg-coupon.png 实测（650x160）：竖虚线约在 26.6%，右侧操作区自 84.9% 起。
/// 文字按卡片宽度比例定位，缩放时与底图保持同步。
const double _couponDashFraction = 0.266;
const double _couponActionFraction = 0.849;

/// 虚线两侧留白（占卡片宽度比例），使虚线居中于左右两组文字之间。
const double _couponDashGapFraction = 0.055;

/// 卡片最左侧安全内边距（占卡片宽度比例）。
const double _couponSidePadFraction = 0.02;

/// 单一状态优惠券卡片。
class CouponGroupCard extends StatelessWidget {
  final CouponGroupInfo coupon;
  final VoidCallback? onTap;
  final String typeLabel;
  final String? actionLabelOverride;
  final CouponGroupStatus? statusOverride;

  const CouponGroupCard({super.key, required this.coupon, this.onTap, this.typeLabel = '优惠券', this.actionLabelOverride, this.statusOverride});

  @override
  Widget build(BuildContext context) {
    final coverImage = coupon.coverImage.trim();
    if (coverImage.isNotEmpty) {
      return _CouponCoverCard(coupon: coupon, coverImage: coverImage, onTap: onTap);
    }

    final status = statusOverride ?? coupon.status;
    final style = _CouponCardStyle.fromStatus(status);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: _couponCardAspectRatio,
        // 用卡片实际宽度按比例定位文字，缩放时与底图的虚线 / 操作区同步。
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final sidePad = width * _couponSidePadFraction;
            final dashX = width * _couponDashFraction;
            final actionX = width * _couponActionFraction;
            final gap = width * _couponDashGapFraction;

            return Stack(
              children: [
                // coverImage 为空时统一用票券底图铺底；已使用 / 已过期去色成灰色。
                Positioned.fill(child: _buildFallbackBackground(status)),
                // 左侧：券类型 + 剩余张数，在左边界与竖虚线之间居中显示。
                Positioned(
                  left: sidePad,
                  top: 0,
                  bottom: 0,
                  width: dashX - sidePad,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        typeLabel,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: style.primaryTextColor, height: 1.2),
                      ),
                      const SizedBox(height: 6),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '剩余',
                              style: TextStyle(color: style.secondaryTextColor),
                            ),
                            TextSpan(
                              text: '${coupon.count}',
                              style: TextStyle(color: style.remainingCountColor, fontWeight: FontWeight.w600),
                            ),
                            TextSpan(
                              text: '张',
                              style: TextStyle(color: style.secondaryTextColor),
                            ),
                          ],
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400, height: 1.2),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // 右侧信息：券名称 + 金额 + 有效期，左边缘距虚线 gap，向右让开操作区。
                Positioned(
                  left: dashX + gap,
                  top: 0,
                  bottom: 0,
                  right: width - actionX + sidePad,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        coupon.couponName.isEmpty ? '优惠券' : coupon.couponName,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: style.primaryTextColor, height: 1.2),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _amountText(coupon),
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: style.amountColor, height: 1.15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _validityText(coupon),
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w400, color: style.secondaryTextColor, height: 1.2),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // 右侧操作区：文字在操作区内水平 / 垂直居中。
                Positioned(
                  left: actionX,
                  top: 0,
                  bottom: 0,
                  right: 0,
                  child: Center(
                    child: Text(
                      _verticalText(actionLabelOverride ?? style.actionLabel),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: style.actionTextColor, height: 1.05),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _amountText(CouponGroupInfo coupon) {
    if (coupon.money > Decimal.zero) return '¥${coupon.money.toStringAsFixed(2)}';
    if (coupon.discount > 0) return '${coupon.discount}折';
    return '';
  }

  static String _validityText(CouponGroupInfo coupon) {
    final start = AppDateFormat.date(coupon.startTime);
    final end = AppDateFormat.date(coupon.endTime);
    if (start.isEmpty && end.isEmpty) return '';
    if (start.isEmpty) return '有效期至$end';
    if (end.isEmpty) return '有效期$start起';
    return '有效期$start至$end';
  }

  static String _verticalText(String value) {
    return value.runes.map(String.fromCharCode).where((char) => char.trim().isNotEmpty).join('\n');
  }

  /// coverImage 为空时统一使用票券底图铺满卡片。
  /// 已使用 / 已过期状态对底图做灰度去色，保持灰色观感，上层文字不受影响。
  static Widget _buildFallbackBackground(CouponGroupStatus status) {
    final image = Image.asset(_fallbackCouponBackground, width: double.infinity, height: double.infinity, fit: BoxFit.fill);
    if (status == CouponGroupStatus.used || status == CouponGroupStatus.expired) {
      return ColorFiltered(colorFilter: const ColorFilter.matrix(_grayscaleMatrix), child: image);
    }
    return image;
  }
}

/// 带封面图的卡券卡片：图片铺满卡片，左下角显示有效期，右上角显示剩余张数。
class _CouponCoverCard extends StatelessWidget {
  final CouponGroupInfo coupon;
  final String coverImage;
  final VoidCallback? onTap;

  const _CouponCoverCard({required this.coupon, required this.coverImage, this.onTap});

  @override
  Widget build(BuildContext context) {
    final expiryDate = AppDateFormat.date(coupon.endTime);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: _couponCardAspectRatio,
          child: Stack(
            children: [
              Positioned.fill(
                child: AppNetworkImage(url: coverImage, fit: BoxFit.cover),
              ),
              if (expiryDate.isNotEmpty)
                Positioned(
                  left: AppSpacing.sm,
                  bottom: 6,
                  child: Text(
                    '有效期至$expiryDate',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                      height: 1.2,
                      shadows: [Shadow(offset: Offset(0, 1), blurRadius: 2, color: Color(0x80000000))],
                    ),
                  ),
                ),
              Positioned(
                right: AppSpacing.sm,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.78), borderRadius: BorderRadius.circular(AppRadius.xs)),
                  child: Text(
                    '剩余${coupon.count}张',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: Color(0xFF5A6B82), height: 1.2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CouponCardStyle {
  final Color actionTextColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color amountColor;
  final Color remainingCountColor;
  final String actionLabel;

  const _CouponCardStyle({
    required this.actionTextColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.amountColor,
    required this.remainingCountColor,
    required this.actionLabel,
  });

  static _CouponCardStyle fromStatus(CouponGroupStatus status) {
    return switch (status) {
      CouponGroupStatus.valid => const _CouponCardStyle(
        actionTextColor: Colors.white,
        primaryTextColor: Color(0xFF2D5EAB),
        secondaryTextColor: Color(0xFF9AA9BD),
        amountColor: Color(0xFFE13232),
        remainingCountColor: Color(0xFFE13232),
        actionLabel: '去使用',
      ),
      CouponGroupStatus.transferring => const _CouponCardStyle(
        actionTextColor: Colors.white,
        primaryTextColor: Color(0xFF2E5FAE),
        secondaryTextColor: Color(0xFF9AA9BD),
        amountColor: Color(0xFFE13232),
        remainingCountColor: Color(0xFF2E5FAE),
        actionLabel: '转赠中',
      ),
      CouponGroupStatus.used => const _CouponCardStyle(
        actionTextColor: Color(0xFFF0F0F0),
        primaryTextColor: Color(0xFF999999),
        secondaryTextColor: Color(0xFFB0B0B0),
        amountColor: Color(0xFFB0B0B0),
        remainingCountColor: Color(0xFFB0B0B0),
        actionLabel: '查看详情',
      ),
      CouponGroupStatus.expired => const _CouponCardStyle(
        actionTextColor: Color(0xFFF0F0F0),
        primaryTextColor: Color(0xFF999999),
        secondaryTextColor: Color(0xFFB0B0B0),
        amountColor: Color(0xFFB0B0B0),
        remainingCountColor: Color(0xFFB0B0B0),
        actionLabel: '已过期',
      ),
    };
  }
}
