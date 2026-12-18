import '../../../../core/utils/json_value.dart';

/// 福利项目数据模型 (来自 POST /api/promotion/getwelfarelist 接口)
class WelfareItem {
  final int welfareType;
  final int welfareId;
  final String welfareName;
  final int count;
  final String? imgUrl;
  final String? desc;

  const WelfareItem({this.welfareType = 0, this.welfareId = 0, this.welfareName = '', this.count = 0, this.imgUrl, this.desc});

  factory WelfareItem.fromJson(Map<String, dynamic> json) {
    return WelfareItem(
      welfareType: asInt(json['welfaretype']),
      welfareId: asInt(json['welfareid']),
      welfareName: asString(json['welfarename']),
      count: asInt(json['count']),
      imgUrl: json['imgurl'] as String?,
      desc: json['desc'] as String?,
    );
  }
}

/// 一键领取福利列表接口响应模型
///
/// 后端为扁平响应：`result` / `descr` 由 ApiResponse 统一处理，不进入业务模型。
class WelfareListResult {
  final List<WelfareItem> welfareList;
  final int totalCount;
  final String? dataTag;

  const WelfareListResult({required this.welfareList, this.totalCount = 0, this.dataTag});

  factory WelfareListResult.fromJson(Map<String, dynamic> json) {
    return WelfareListResult(
      welfareList: asList(json['welfarelist'], WelfareItem.fromJson),
      totalCount: asInt(json['totalcount']),
      dataTag: json['datatag'] as String?,
    );
  }
}
