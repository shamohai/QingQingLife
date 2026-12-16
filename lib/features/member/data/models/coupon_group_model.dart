import 'package:decimal/decimal.dart';

import '../../../../core/utils/json_value.dart';

/// 我的优惠券状态。
///
/// 对齐接口文档 POST /api/promotion/getcoupongrouplist：
///   1 有效 / 2 已使用 / 3 已过期 / 4 转赠中。
enum CouponGroupStatus {
  valid(1, '未使用'),
  used(2, '已使用'),
  expired(3, '已过期'),
  transferring(4, '转赠中');

  const CouponGroupStatus(this.apiValue, this.label);

  final int apiValue;
  final String label;

  static CouponGroupStatus fromApiValue(int value) {
    return CouponGroupStatus.values.firstWhere((status) => status.apiValue == value, orElse: () => CouponGroupStatus.valid);
  }
}

/// 优惠券分组列表中的单张优惠券。
///
/// 字段来自接口文档的 `coupons[]`，不额外虚构字段。
class CouponGroupInfo {
  final String couponName;
  final int couponTypeId;
  final int storeId;
  final String storeName;
  final int discount;
  final Decimal money;
  final Decimal limitLowAmount;
  final bool limitProduct;
  final List<int> productIdList;
  final DateTime? startTime;
  final DateTime? endTime;
  final CouponGroupStatus status;
  final bool available;
  final bool zjCoupon;
  final int count;
  final String shareGroup;
  final bool canTransfer;
  final String coverImage;

  const CouponGroupInfo({
    required this.couponName,
    this.couponTypeId = 0,
    this.storeId = 0,
    this.storeName = '',
    this.discount = 0,
    required this.money,
    required this.limitLowAmount,
    this.limitProduct = false,
    this.productIdList = const [],
    this.startTime,
    this.endTime,
    this.status = CouponGroupStatus.valid,
    this.available = false,
    this.zjCoupon = false,
    this.count = 0,
    this.shareGroup = '',
    this.canTransfer = false,
    this.coverImage = '',
  });

  factory CouponGroupInfo.fromJson(Map<String, dynamic> json) {
    return CouponGroupInfo(
      couponName: asString(json['couponname']),
      couponTypeId: asInt(json['coupontypeid']),
      storeId: asInt(json['storeid']),
      storeName: asString(json['storename']),
      discount: asInt(json['discount']),
      money: asDecimal(json['money']),
      limitLowAmount: asDecimal(json['limitlowamount']),
      limitProduct: asBool(json['limitproduct']),
      productIdList: asIntList(json['productidlist']),
      startTime: asDateTime(json['starttime']),
      endTime: asDateTime(json['endtime']),
      status: CouponGroupStatus.fromApiValue(asInt(json['status'])),
      available: asBool(json['available']),
      zjCoupon: asBool(json['zjcoupon']),
      count: asInt(json['count']),
      shareGroup: asString(json['sharegroup']),
      canTransfer: asBool(json['cantransfer']),
    );
  }
}

/// 优惠券分组列表响应。
class CouponGroupListResult {
  final List<CouponGroupInfo> coupons;
  final int totalCount;
  final String? dataTag;

  const CouponGroupListResult({required this.coupons, required this.totalCount, this.dataTag});

  factory CouponGroupListResult.fromJson(Map<String, dynamic> json) {
    return CouponGroupListResult(
      coupons: asList(json['coupons'], CouponGroupInfo.fromJson),
      totalCount: asInt(json['totalcount']),
      dataTag: json['datatag'] as String?,
    );
  }
}
