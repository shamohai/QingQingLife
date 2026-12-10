/// 扫码记录列表单项。
///
/// 对应接口：POST /api/promotion/getscanloglist
/// scanlist 节点字段：recordid / productname / province / city / scandate。
/// 只保留页面需要的字段，避免把后端 JSON 结构直接暴露给 UI。
class ScanLogItem {
  final int recordId;
  final String productName;
  final String province;
  final String city;
  final DateTime? scanDate;

  const ScanLogItem({required this.recordId, required this.productName, required this.province, required this.city, required this.scanDate});

  factory ScanLogItem.fromJson(Map<String, dynamic> json) {
    return ScanLogItem(
      recordId: (json['recordid'] as num?)?.toInt() ?? 0,
      productName: json['productname'] as String? ?? '',
      province: json['province'] as String? ?? '',
      city: json['city'] as String? ?? '',
      scanDate: _parseDate(json['scandate']),
    );
  }

  /// 列表卡片展示的城市：接口可能只返回省份，或城市字段为空。
  String get displayLocation => city.isNotEmpty ? city : province;

  /// 后端 DateTime 在不同接口上出现过 ISO 字符串与 /Date(ms+0800)/ 两种形式。
  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    final text = value.toString().trim();
    if (text.isEmpty) return null;

    final slashDate = RegExp(r'^/Date\((-?\d+)(?:[+-]\d{4})?\)$').firstMatch(text);
    if (slashDate != null) {
      return DateTime.fromMillisecondsSinceEpoch(int.parse(slashDate.group(1)!), isUtc: true).toLocal();
    }
    return DateTime.tryParse(text.replaceFirst(' ', 'T'));
  }
}
