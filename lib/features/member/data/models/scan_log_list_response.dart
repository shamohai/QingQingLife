import 'scan_log_item.dart';

/// 扫码记录列表接口响应（扁平结构，public 字段由 ApiResponse 统一解析）。
///
/// 响应字段：scanlist / citycount / totalcount / datatag。
/// citycount 与 totalcount 用于页面顶部的「在 N 个城市有约 N 次」汇总文案。
class ScanLogListResponse {
  final List<ScanLogItem> scanList;
  final int cityCount;
  final int totalCount;
  final String dataTag;

  const ScanLogListResponse({required this.scanList, required this.cityCount, required this.totalCount, required this.dataTag});

  factory ScanLogListResponse.fromJson(Map<String, dynamic> json) {
    final listJson = json['scanlist'] as List<dynamic>? ?? const <dynamic>[];
    return ScanLogListResponse(
      scanList: listJson.whereType<Map<String, dynamic>>().map(ScanLogItem.fromJson).toList(),
      cityCount: (json['citycount'] as num?)?.toInt() ?? 0,
      totalCount: (json['totalcount'] as num?)?.toInt() ?? 0,
      dataTag: json['datatag'] as String? ?? '',
    );
  }
}
