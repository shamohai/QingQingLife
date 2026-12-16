import 'package:decimal/decimal.dart';

import '../../../../core/utils/json_value.dart';

/// 服务券状态。
///
/// 对齐接口文档 POST /api/promotion/getservicecouponlist：
///   0 未使用 / 1 已失效 / 2 转赠中。
enum ServiceCouponStatus {
  valid(0, '未使用'),
  invalid(1, '已失效'),
  transferring(2, '转赠中');

  const ServiceCouponStatus(this.apiValue, this.label);

  final int apiValue;
  final String label;

  static ServiceCouponStatus fromApiValue(dynamic value) {
    // 刷新接口的 status 可能为 null，核销后也可能直接下发“已核销”等文本。
    // 这里只解析数值状态，其余情况回落到默认的未使用状态；
    // 实际核销文案由 statusText / isUsed 单独判断。
    final apiValue = switch (value) {
      num() => value.toInt(),
      String() => int.tryParse(value.trim()) ?? -1,
      _ => -1,
    };
    return ServiceCouponStatus.values.firstWhere((status) => status.apiValue == apiValue, orElse: () => ServiceCouponStatus.valid);
  }
}

/// 服务券列表项。
class ServiceCouponInfo {
  final String barcodeUrl;
  final String batchId;
  final int giveState;
  final bool canDeliver;
  final bool canTransfer;
  final String couponName;
  final String couponSn;
  final int couponType;
  final int couponTypeId;
  final DateTime? endTime;
  final String? image;
  final Decimal money;
  final int num;
  final String qrCodeContent;
  final String qrUrl;
  final String remark;
  final int serviceCouponId;
  final String shareGroup;
  final ServiceCouponStatus status;
  final String statusText;
  final bool userSettlement;

  const ServiceCouponInfo({
    this.barcodeUrl = '',
    this.batchId = '',
    this.giveState = 0,
    this.canDeliver = false,
    this.canTransfer = false,
    required this.couponName,
    this.couponSn = '',
    this.couponType = 0,
    this.couponTypeId = 0,
    this.endTime,
    this.image,
    required this.money,
    this.num = 0,
    this.qrCodeContent = '',
    this.qrUrl = '',
    this.remark = '',
    this.serviceCouponId = 0,
    this.shareGroup = '',
    this.status = ServiceCouponStatus.valid,
    this.statusText = '',
    this.userSettlement = false,
  });

  factory ServiceCouponInfo.fromJson(Map<String, dynamic> json) {
    final statusText = asString(json['status']);
    return ServiceCouponInfo(
      barcodeUrl: asString(json['barcodeurl']),
      batchId: asString(json['batchid']),
      giveState: asInt(json['givestate']),
      canDeliver: asBool(json['candeliver']),
      canTransfer: asBool(json['cantransfer']),
      couponName: asString(json['couponname']),
      couponSn: asString(json['couponsn']),
      couponType: asInt(json['coupontype']),
      couponTypeId: asInt(json['coupontypeid']),
      endTime: asDateTime(json['endtime']),
      image: json['image'] as String?,
      money: asDecimal(json['money']),
      num: asInt(json['num']),
      qrCodeContent: asString(json['qrcodecontent']),
      qrUrl: asString(json['qrurl']),
      remark: asString(json['remark']),
      serviceCouponId: asInt(json['servicecouponid']),
      shareGroup: asString(json['sharegroup']),
      status: ServiceCouponStatus.fromApiValue(statusText),
      statusText: statusText,
      userSettlement: asBool(json['usersettlement']),
    );
  }

  /// 核销使用完成后，刷新接口会把状态文本变成“已核销”等结果。
  bool get isUsed {
    final normalized = statusText.trim().toLowerCase();
    return normalized.contains('核销') || normalized.contains('已使用') || normalized.contains('used');
  }
}

class ServiceCouponInfoResult {
  final ServiceCouponInfo? coupon;
  final String? dataTag;

  const ServiceCouponInfoResult({this.coupon, this.dataTag});

  factory ServiceCouponInfoResult.fromJson(Map<String, dynamic> json) {
    final rawCoupon = json['coupon'] as Map<String, dynamic>?;
    return ServiceCouponInfoResult(coupon: rawCoupon == null ? null : ServiceCouponInfo.fromJson(rawCoupon), dataTag: json['datatag'] as String?);
  }
}

class ServiceCouponListResult {
  final List<ServiceCouponInfo> coupons;
  final String? dataTag;

  const ServiceCouponListResult({required this.coupons, this.dataTag});

  factory ServiceCouponListResult.fromJson(Map<String, dynamic> json) {
    return ServiceCouponListResult(coupons: asList(json['coupons'], ServiceCouponInfo.fromJson), dataTag: json['datatag'] as String?);
  }
}

/// 转赠服务券接口返回的分享批次信息。
///
/// 对齐 POST /api/promotion/giveservicecoupon 响应字段 `sharegroup`。
class GiveServiceCouponResult {
  final String shareGroup;
  final String? dataTag;

  const GiveServiceCouponResult({required this.shareGroup, this.dataTag});

  factory GiveServiceCouponResult.fromJson(Map<String, dynamic> json) {
    return GiveServiceCouponResult(shareGroup: asString(json['sharegroup']), dataTag: json['datatag'] as String?);
  }
}
