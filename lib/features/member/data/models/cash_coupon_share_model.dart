import 'package:decimal/decimal.dart';

import '../../../../core/utils/json_value.dart';

/// 发起会员待解锁红包分享的接口结果。
class BeginCashCouponShareResult {
  final String shareCode;
  final String shareTitle;
  final String shareIcon;
  final DateTime? shareExpireTime;
  final String? dataTag;

  const BeginCashCouponShareResult({required this.shareCode, this.shareTitle = '', this.shareIcon = '', this.shareExpireTime, this.dataTag});

  factory BeginCashCouponShareResult.fromJson(Map<String, dynamic> json) {
    return BeginCashCouponShareResult(
      shareCode: asString(json['sharecode']),
      shareTitle: asString(json['sharetitle']),
      shareIcon: asString(json['shareicon']),
      shareExpireTime: asDateTime(json['shareexpiretime']),
      dataTag: json['datatag'] as String?,
    );
  }
}

/// 通过分享链接预览或领取待解锁红包的接口结果。
class ReceiveCashCouponFromShareResult {
  final CashCouponShareConfigInfo? configInfo;
  final bool canReceive;
  final String reason;
  final String fromUserName;
  final String activityDescriptionHtml;
  final DateTime? shareExpireTime;
  final String? dataTag;

  const ReceiveCashCouponFromShareResult({
    this.configInfo,
    this.canReceive = false,
    this.reason = '',
    this.fromUserName = '',
    this.activityDescriptionHtml = '',
    this.shareExpireTime,
    this.dataTag,
  });

  factory ReceiveCashCouponFromShareResult.fromJson(Map<String, dynamic> json) {
    final configInfo = json['configinfo'] as Map<String, dynamic>?;
    return ReceiveCashCouponFromShareResult(
      configInfo: configInfo == null ? null : CashCouponShareConfigInfo.fromJson(configInfo),
      canReceive: asBool(json['canrecv']),
      reason: asString(json['reason']),
      fromUserName: asString(json['fromusername']),
      activityDescriptionHtml: asString(json['activitydescrhtml']),
      shareExpireTime: asDateTime(json['shareexpiretime']),
      dataTag: json['datatag'] as String?,
    );
  }
}

/// 分享红包的配置详情，由领取接口返回。
class CashCouponShareConfigInfo {
  final int cashCouponConfigId;
  final Decimal rebate;
  final String couponName;
  final int productId;
  final String productName;
  final Decimal money;
  final DateTime? startTime;
  final DateTime? endTime;
  final bool allowTransfer;
  final String remark;

  const CashCouponShareConfigInfo({
    this.cashCouponConfigId = 0,
    required this.rebate,
    this.couponName = '',
    this.productId = 0,
    this.productName = '',
    required this.money,
    this.startTime,
    this.endTime,
    this.allowTransfer = false,
    this.remark = '',
  });

  factory CashCouponShareConfigInfo.fromJson(Map<String, dynamic> json) {
    return CashCouponShareConfigInfo(
      cashCouponConfigId: asInt(json['cashcouponconfigid']),
      rebate: asDecimal(json['rebate']),
      couponName: asString(json['couponname']),
      productId: asInt(json['productid']),
      productName: asString(json['productname']),
      money: asDecimal(json['money']),
      startTime: asDateTime(json['starttime']),
      endTime: asDateTime(json['endtime']),
      allowTransfer: asBool(json['allowtransfer']),
      remark: asString(json['remark']),
    );
  }
}
