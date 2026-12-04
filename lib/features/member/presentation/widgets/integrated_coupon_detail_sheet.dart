import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../data/models/integrated_coupon_model.dart';

class IntegratedCouponDetailSheet extends StatelessWidget {
  final IntegratedCouponInfo coupon;

  const IntegratedCouponDetailSheet({super.key, required this.coupon});

  @override
  Widget build(BuildContext context) {
    final endTime = coupon.endTime;
    final expiryText = endTime == null ? '以卡券实际规则为准' : '有效期至${_formatDate(endTime)}';
    final amountText = coupon.money > Decimal.zero ? '¥${coupon.money.toStringAsFixed(2)}' : '以卡券实际规则为准';

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.xxxl),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Text(
                  coupon.origCouponName.isEmpty ? '卡券详情' : coupon.origCouponName,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF1A1D1C)),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              _DetailRow(label: '卡券类型', value: coupon.type?.label ?? '卡券'),
              _DetailRow(label: '面额', value: amountText),
              _DetailRow(label: '有效期', value: expiryText),
              if (coupon.couponCode.isNotEmpty) _DetailRow(label: '卡券编号', value: coupon.couponCode),
              if (coupon.remark.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                const Text(
                  '使用说明',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF4B5563)),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(coupon.remark.trim(), style: const TextStyle(fontSize: 14, height: 1.6, color: Color(0xFF4B5563))),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(label, style: const TextStyle(fontSize: 14, color: Color(0xFF8E8E93))),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 14, color: Color(0xFF4B5563))),
          ),
        ],
      ),
    );
  }
}
