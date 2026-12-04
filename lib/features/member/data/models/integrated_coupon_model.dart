import 'package:decimal/decimal.dart';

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
    final rawRequirements = json['requirements'];
    return IntegratedCouponInfo(
      integratedCouponType: _asInt(json['integratedcoupontype']),
      origCouponTypeId: _asInt(json['origcoupontypeid']),
      origCouponName: _asString(json['origcouponname']),
      couponCount: _asInt(json['couponcount']),
      origCouponId: _asInt(json['origcouponid']),
      couponCode: _asString(json['couponcode']),
      isValid: _asBool(json['isvalid']),
      productIdList: _asIntList(json['productidlist']),
      coverImage: _asString(json['coverimage']),
      canDeliver: _asBool(json['candeliver']),
      giveState: _asInt(json['givestate']),
      shareGroup: _asString(json['sharegroup']),
      requirements: rawRequirements is Map ? Map<String, dynamic>.from(rawRequirements) : rawRequirements as Object?,
      canTransfer: _asBool(json['cantransfer']),
      endTime: _asDateTime(json['endtime']),
      money: _asDecimal(json['money']),
      remark: _asString(json['remark']),
      statusName: _asString(json['statusname']),
      userSettlement: _asBool(json['usersettlement']),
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
    );
  }
}

class IntegratedCouponListResult {
  final List<IntegratedCouponInfo> coupons;
  final String? dataTag;

  const IntegratedCouponListResult({required this.coupons, this.dataTag});

  factory IntegratedCouponListResult.fromJson(Map<String, dynamic> json) {
    final rawCoupons = json['coupons'];
    final coupons = rawCoupons is List
        ? rawCoupons.whereType<Map>().map((item) => IntegratedCouponInfo.fromJson(Map<String, dynamic>.from(item))).toList(growable: false)
        : const <IntegratedCouponInfo>[];
    return IntegratedCouponListResult(coupons: coupons, dataTag: json['datatag']?.toString());
  }
}

String _asString(dynamic value) => value?.toString() ?? '';

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

bool _asBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  final text = value?.toString().toLowerCase();
  return text == 'true' || text == '1';
}

List<int> _asIntList(dynamic value) {
  if (value is! List) return const [];
  return value.map(_asInt).where((item) => item != 0).toList(growable: false);
}

Decimal _asDecimal(dynamic value) {
  if (value is Decimal) return value;
  if (value == null) return Decimal.zero;
  return Decimal.tryParse(value.toString()) ?? Decimal.zero;
}

DateTime? _asDateTime(dynamic value) {
  if (value is DateTime) return value;
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : DateTime.tryParse(text);
}
