import 'package:decimal/decimal.dart';

import '../../../../core/utils/json_value.dart';
import 'coupon_group_model.dart';

enum IntegratedCouponSearchStatus {
  valid(0, '可用'),
  invalid(1, '不可用'),
  transferring(2, '转赠中'),
  settlemented(3, '已使用'),
  expired(4, '已过期');

  const IntegratedCouponSearchStatus(this.apiValue, this.label);

  final int apiValue;
  final String label;
}

enum IntegratedCouponType {
  service(1, '服务券'),
  tyd(2, '优惠券'),
  cash(4, '待解锁');

  const IntegratedCouponType(this.apiValue, this.label);

  final int apiValue;
  final String label;

  static IntegratedCouponType? fromApiValue(int value) {
    for (final type in values) {
      if (type.apiValue == value) return type;
    }
    return null;
  }
}

/// 集成卡券列表中的一项，字段对应 GetIntegratedCouponList 文档。
class IntegratedCouponInfo {
  final int integratedCouponType;
  final int origCouponTypeId;
  final String origCouponName;
  final int couponCount;
  final int origCouponId;
  final String couponCode;
  final bool isValid;
  final List<int> productIdList;
  final String coverImage;
  final bool canDeliver;
  final int giveState;
  final String shareGroup;
  final Object? requirements;
  final bool canTransfer;
  final DateTime? endTime;
  final Decimal money;
  final String remark;
  final String statusName;
  final bool userSettlement;

  const IntegratedCouponInfo({
    required this.integratedCouponType,
    required this.origCouponTypeId,
    required this.origCouponName,
    required this.couponCount,
    required this.origCouponId,
    required this.couponCode,
    required this.isValid,
    required this.productIdList,
    required this.coverImage,
    required this.canDeliver,
    required this.giveState,
    required this.shareGroup,
    required this.requirements,
    required this.canTransfer,
    required this.endTime,
    required this.money,
    required this.remark,
    required this.statusName,
    required this.userSettlement,
  });

  IntegratedCouponType? get type => IntegratedCouponType.fromApiValue(integratedCouponType);

  factory IntegratedCouponInfo.fromJson(Map<String, dynamic> json) {
    return IntegratedCouponInfo(
      integratedCouponType: asInt(json['integratedcoupontype']),
      origCouponTypeId: asInt(json['origcoupontypeid']),
      origCouponName: asString(json['origcouponname']),
      couponCount: asInt(json['couponcount']),
      origCouponId: asInt(json['origcouponid']),
      couponCode: asString(json['couponcode']),
      isValid: asBool(json['isvalid']),
      productIdList: asIntList(json['productidlist']),
      coverImage: asString(json['coverimage']),
      canDeliver: asBool(json['candeliver']),
      giveState: asInt(json['givestate']),
      shareGroup: asString(json['sharegroup']),
      requirements: json['requirements'],
      canTransfer: asBool(json['cantransfer']),
      endTime: asDateTime(json['endtime']),
      money: asDecimal(json['money']),
      remark: asString(json['remark']),
      statusName: asString(json['statusname']),
      userSettlement: asBool(json['usersettlement']),
    );
  }

  CouponGroupInfo toCardModel(CouponGroupStatus status) {
    return CouponGroupInfo(
      couponName: origCouponName,
      couponTypeId: origCouponTypeId,
      money: money,
      limitLowAmount: Decimal.zero,
      productIdList: productIdList,
      endTime: endTime,
      status: status,
      available: isValid,
      count: couponCount,
      shareGroup: shareGroup,
      canTransfer: canTransfer,
      coverImage: coverImage,
    );
  }
}

class IntegratedCouponListResult {
  final List<IntegratedCouponInfo> coupons;
  final String? dataTag;

  const IntegratedCouponListResult({required this.coupons, this.dataTag});

  factory IntegratedCouponListResult.fromJson(Map<String, dynamic> json) {
    return IntegratedCouponListResult(coupons: asList(json['coupons'], IntegratedCouponInfo.fromJson), dataTag: json['datatag'] as String?);
  }
}
