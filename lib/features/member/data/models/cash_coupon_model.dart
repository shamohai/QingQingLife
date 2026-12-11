import 'package:decimal/decimal.dart';

import '../../../../core/utils/json_value.dart';
import 'coupon_group_model.dart';

/// 待解锁红包状态。
enum CashCouponStatus {
  valid(1, '待使用'),
  used(2, '已使用'),
  expired(3, '已过期');

  const CashCouponStatus(this.apiValue, this.label);

  final int apiValue;
  final String label;

  static CashCouponStatus fromApiValue(int value) {
    return CashCouponStatus.values.firstWhere((status) => status.apiValue == value, orElse: () => CashCouponStatus.valid);
  }
}

/// 待解锁红包列表与详情共有字段。
class CashCouponInfo {
  final int leftScanCount;
  final CashCouponStatus status;
  final bool allowTransfer;
  final int cashCouponConfigId;
  final int cashCouponId;
  final int couponCount;
  final String couponName;
  final String couponSn;
  final DateTime? endTime;
  final Decimal money;
  final int productId;
  final String productName;
  final Decimal rebate;
  final String remark;
  final String shareGroup;
  final DateTime? startTime;

  /// 详情接口扩展字段。
  final int scanMarketCodeNth;
  final int scanedCount;
  final String requirement;

  const CashCouponInfo({
    this.leftScanCount = 0,
    this.status = CashCouponStatus.valid,
    this.allowTransfer = false,
    this.cashCouponConfigId = 0,
    this.cashCouponId = 0,
    this.couponCount = 0,
    this.couponName = '',
    this.couponSn = '',
    this.endTime,
    required this.money,
    this.productId = 0,
    this.productName = '',
    required this.rebate,
    this.remark = '',
    this.shareGroup = '',
    this.startTime,
    this.scanMarketCodeNth = 0,
    this.scanedCount = 0,
    this.requirement = '',
  });

  factory CashCouponInfo.fromJson(Map<String, dynamic> json) {
    return CashCouponInfo(
      leftScanCount: asInt(json['leftscancount']),
      status: CashCouponStatus.fromApiValue(asInt(json['status'])),
      allowTransfer: asBool(json['allowtransfer']),
      cashCouponConfigId: asInt(json['cashcouponconfigid']),
      cashCouponId: asInt(json['cashcouponid']),
      couponCount: asInt(json['couponcount']),
      couponName: asString(json['couponname']),
      couponSn: asString(json['couponsn']),
      endTime: asDateTime(json['endtime']),
      money: asDecimal(json['money']),
      productId: asInt(json['productid']),
      productName: asString(json['productname']),
      rebate: asDecimal(json['rebate']),
      remark: asString(json['remark']),
      shareGroup: asString(json['sharegroup']),
      startTime: asDateTime(json['starttime']),
      scanMarketCodeNth: asInt(json['scanmarketcodenth']),
      scanedCount: asInt(json['scanedcount']),
      requirement: asString(json['requirement']),
    );
  }

  CouponGroupInfo toCardModel() {
    return CouponGroupInfo(
      couponName: couponName,
      couponTypeId: cashCouponConfigId,
      money: money,
      limitLowAmount: Decimal.zero,
      startTime: startTime,
      endTime: endTime,
      status: switch (status) {
        CashCouponStatus.valid => CouponGroupStatus.valid,
        CashCouponStatus.used => CouponGroupStatus.used,
        CashCouponStatus.expired => CouponGroupStatus.expired,
      },
      available: status == CashCouponStatus.valid,
      count: couponCount,
      canTransfer: allowTransfer,
    );
  }
}

class CashCouponListResult {
  final List<CashCouponInfo> coupons;
  final int totalCount;
  final bool hasMore;
  final String? dataTag;

  const CashCouponListResult({required this.coupons, required this.totalCount, required this.hasMore, this.dataTag});

  factory CashCouponListResult.fromJson(Map<String, dynamic> json) {
    return CashCouponListResult(
      coupons: asList(json['coupons'], CashCouponInfo.fromJson),
      totalCount: asInt(json['totalcount']),
      hasMore: asBool(json['hasmore']),
      dataTag: json['datatag'] as String?,
    );
  }
}

class CashCouponDetailResult {
  final CashCouponInfo? detail;
  final String? dataTag;

  const CashCouponDetailResult({this.detail, this.dataTag});

  factory CashCouponDetailResult.fromJson(Map<String, dynamic> json) {
    final rawDetail = json['detail'] as Map<String, dynamic>?;
    return CashCouponDetailResult(detail: rawDetail == null ? null : CashCouponInfo.fromJson(rawDetail), dataTag: json['datatag'] as String?);
  }
}
