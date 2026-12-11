/// 提交青稞粒/自营积分订单请求 (`SubmitCreditOrderMsgReq`)
class SubmitCreditOrderReq {
  final int pid;
  final int num;
  final int addressId;
  final int userServiceId;
  final String? remark;

  const SubmitCreditOrderReq({required this.pid, required this.num, required this.addressId, this.userServiceId = 0, this.remark});

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'products': <Map<String, dynamic>>[
        <String, dynamic>{'pid': pid, 'num': num},
      ],
      'addressid': addressId,
      'userserviceid': userServiceId,
      'remark': remark ?? '',
    };
  }
}

/// 2023秋季活动新卡信息
class Autum2023Info {
  final bool hasNewCard;

  const Autum2023Info({this.hasNewCard = false});

  factory Autum2023Info.fromJson(Map<String, dynamic> json) {
    return Autum2023Info(hasNewCard: json['hasnewcard'] as bool? ?? false);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{'hasnewcard': hasNewCard};
}

/// 提交青稞粒/自营积分订单响应 (`SubmitCreditOrderMsgResp`)
class SubmitCreditOrderResp {
  final int result;
  final String? descr;
  final List<int> orderIds;
  final num? surplusMoney;
  final Autum2023Info? autum2023;
  final String? dataTag;

  const SubmitCreditOrderResp({required this.result, this.descr, this.orderIds = const [], this.surplusMoney, this.autum2023, this.dataTag});

  /// 获取提交生成的首个订单 ID (`orderids[0]`)
  int? get primaryOrderId => orderIds.isNotEmpty ? orderIds.first : null;

  factory SubmitCreditOrderResp.fromJson(Map<String, dynamic> json) {
    // ApiResponse.fromJson 处理扁平响应(Format B)时会校验 result == 0 并剔除 result/descr/datatag 状态字段，
    // 因此这里 json['result'] 可能为 null，当 null 时默认设为 0 以保证 result=0 代表成功。
    return SubmitCreditOrderResp(
      result: (json['result'] as num?)?.toInt() ?? 0,
      descr: json['descr'] as String?,
      orderIds: (json['orderids'] as List<dynamic>?)?.map((e) => (e as num).toInt()).toList() ?? const <int>[],
      surplusMoney: json['surplusmoney'] as num?,
      autum2023: json['autum2023'] == null ? null : Autum2023Info.fromJson(json['autum2023'] as Map<String, dynamic>),
      dataTag: json['datatag'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'result': result,
      if (descr != null) 'descr': descr,
      'orderids': orderIds,
      if (surplusMoney != null) 'surplusmoney': surplusMoney,
      if (autum2023 != null) 'autum2023': autum2023!.toJson(),
      if (dataTag != null) 'datatag': dataTag,
    };
  }
}

/// 提交服务券兑换订单请求 (`SubmitServiceCouponIntegralOrderMsgReq`)
class SubmitServiceCouponIntegralOrderReq {
  final int pid;
  final int num;

  const SubmitServiceCouponIntegralOrderReq({required this.pid, required this.num});

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'pid': pid, 'num': num};
  }
}

/// 提交服务券兑换订单响应 (`SubmitServiceCouponIntegralOrderMsgResp`)
class SubmitServiceCouponIntegralOrderResp {
  final int result;
  final String? descr;
  final int? orderId;

  const SubmitServiceCouponIntegralOrderResp({required this.result, this.descr, this.orderId});

  factory SubmitServiceCouponIntegralOrderResp.fromJson(Map<String, dynamic> json) {
    return SubmitServiceCouponIntegralOrderResp(
      result: (json['result'] as num?)?.toInt() ?? 0,
      descr: json['descr'] as String?,
      orderId: (json['orderid'] as num?)?.toInt(),
    );
  }
}

/// 提交百礼汇第三方积分订单请求 (`SubmitBaiLiHuiOrderMsgReq`)
class SubmitBaiLiHuiOrderReq {
  final int pid;
  final int num;
  final int userServiceId;
  final String? mobile;
  final String? province;
  final String? city;
  final String? district;
  final String? address;
  final String? receiveName;

  const SubmitBaiLiHuiOrderReq({
    required this.pid,
    required this.num,
    this.userServiceId = 0,
    this.mobile,
    this.province,
    this.city,
    this.district,
    this.address,
    this.receiveName,
  });

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'pid': pid,
      'num': num,
      'userserviceid': userServiceId,
      if (mobile != null && mobile!.isNotEmpty) 'mobile': mobile,
      if (province != null && province!.isNotEmpty) 'province': province,
      if (city != null && city!.isNotEmpty) 'city': city,
      if (district != null && district!.isNotEmpty) 'district': district,
      if (address != null && address!.isNotEmpty) 'address': address,
      if (receiveName != null && receiveName!.isNotEmpty) 'receiveName': receiveName,
    };
  }
}

/// 提交百礼汇第三方积分订单响应 (`SubmitBaiLiHuiOrderMsgResp`)
class SubmitBaiLiHuiOrderResp {
  final int result;
  final String? descr;
  final int? orderId;

  const SubmitBaiLiHuiOrderResp({required this.result, this.descr, this.orderId});

  factory SubmitBaiLiHuiOrderResp.fromJson(Map<String, dynamic> json) {
    return SubmitBaiLiHuiOrderResp(
      result: (json['result'] as num?)?.toInt() ?? 0,
      descr: json['descr'] as String?,
      orderId: (json['orderid'] as num?)?.toInt(),
    );
  }
}

/// 统一积分下单结果实体
class PointsOrderSubmitResult {
  final String orderId;
  final String orderNo;
  final int pointsDeducted;
  final String? message;

  const PointsOrderSubmitResult({required this.orderId, required this.orderNo, required this.pointsDeducted, this.message});
}
