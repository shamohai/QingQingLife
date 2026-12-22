import 'package:decimal/decimal.dart';

import '../../../../core/utils/json_value.dart';

/// 福利项目数据模型 (来自 POST /api/promotion/getwelfarelist 接口响应 `welfarelist[]`)
///
/// 字段严格对齐接口文档 `GetWelfareListMsgResp.welfarelist`。
class WelfareItem {
  final int welfareType;
  final int welfareId;
  final String welfareName;
  final int count;
  final int discount;
  final Decimal money;
  final DateTime? startTime;
  final DateTime? endTime;
  final int recordId;
  final String? imgUrl;

  const WelfareItem({
    this.welfareType = 0,
    this.welfareId = 0,
    this.welfareName = '',
    this.count = 0,
    this.discount = 0,
    required this.money,
    this.startTime,
    this.endTime,
    this.recordId = 0,
    this.imgUrl,
  });

  factory WelfareItem.fromJson(Map<String, dynamic> json) {
    return WelfareItem(
      welfareType: asInt(json['welfaretype']),
      welfareId: asInt(json['welfareid']),
      welfareName: asString(json['welfarename']),
      count: asInt(json['count']),
      discount: asInt(json['discount']),
      money: asDecimal(json['money']),
      startTime: asDateTime(json['starttime']),
      endTime: asDateTime(json['endtime']),
      recordId: asInt(json['recordid']),
      imgUrl: json['imgurl'] as String?,
    );
  }
}

/// 一键领取福利列表接口响应模型
///
/// 后端为扁平响应：`result` / `descr` 由 ApiResponse 统一处理，不进入业务模型。
class WelfareListResult {
  final List<WelfareItem> welfareList;
  final int totalCount;

  const WelfareListResult({required this.welfareList, this.totalCount = 0});

  factory WelfareListResult.fromJson(Map<String, dynamic> json) {
    return WelfareListResult(welfareList: asList(json['welfarelist'], WelfareItem.fromJson), totalCount: asInt(json['totalcount']));
  }
}
