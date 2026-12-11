import '../../../../core/utils/json_value.dart';

/// 可用福利信息。
class AvailableWelfareInfo {
  final int welfareType;
  final int welfareId;
  final String welfareName;
  final int count;

  const AvailableWelfareInfo({this.welfareType = 0, this.welfareId = 0, this.welfareName = '', this.count = 0});

  factory AvailableWelfareInfo.fromJson(Map<String, dynamic> json) {
    return AvailableWelfareInfo(
      welfareType: asInt(json['welfaretype']),
      welfareId: asInt(json['welfareid']),
      welfareName: asString(json['welfarename']),
      count: asInt(json['count']),
    );
  }
}

/// 可用福利列表响应。
class AvailableWelfareListResult {
  final List<AvailableWelfareInfo> welfareList;
  final int totalCount;
  final int keepCount;
  final String? dataTag;

  const AvailableWelfareListResult({required this.welfareList, required this.totalCount, required this.keepCount, this.dataTag});

  factory AvailableWelfareListResult.fromJson(Map<String, dynamic> json) {
    return AvailableWelfareListResult(
      welfareList: asList(json['welfarelist'], AvailableWelfareInfo.fromJson),
      totalCount: asInt(json['totalcount']),
      keepCount: asInt(json['keepcount']),
      dataTag: json['datatag'] as String?,
    );
  }
}
