/// 接口 JSON 字段的类型转换工具。
///
/// 字段名与类型以后端接口文档为准，这里只做「JSON 值 → Dart 类型」的必要转换，
/// 不做多字段名兜底（如 `result ?? Result`）、不做字符串数字兜底（如 `int.tryParse('$v')`）。
/// 字段缺失或为 null 时按类型给零值，保证可选字段不会打断整个响应解析。
library;

import 'package:decimal/decimal.dart';

/// 整数字段。接口文档为 int，JSON 数字统一按 num 读取。
int asInt(dynamic value) => (value as num?)?.toInt() ?? 0;

/// 可空整数字段（未领取 / 未绑定等语义用 null 表示）。
int? asIntOrNull(dynamic value) => (value as num?)?.toInt();

/// 浮点字段。
double asDouble(dynamic value) => (value as num?)?.toDouble() ?? 0;

/// 布尔字段。后端个别接口用 0/1 下发布尔，统一在此收敛。
bool asBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  return false;
}

/// 可空布尔字段（接口未下发时保持 null，用于区分「未返回」与「false」）。
bool? asBoolOrNull(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  return null;
}

/// 字符串字段。个别 id 类字段后端可能下发数字，允许调用方传入非字符串值。
String asString(dynamic value) => value?.toString() ?? '';

/// 金额 / 积分类十进制字段。
Decimal asDecimal(dynamic value) => value == null ? Decimal.zero : Decimal.tryParse(value.toString()) ?? Decimal.zero;

/// 日期字段。后端为 ISO 8601 字符串；格式异常时返回 null，由展示层决定占位文案。
DateTime? asDateTime(dynamic value) => value == null ? null : DateTime.tryParse(value.toString());

/// 对象数组字段，保留原始 Map（供需要额外构造参数的模型使用）。
List<Map<String, dynamic>> asMapList(dynamic value) {
  if (value is Map) {
    return [value.cast<String, dynamic>()];
  }
  return (value as List<dynamic>? ?? const <dynamic>[]).cast<Map<String, dynamic>>();
}

/// 对象数组字段。
List<T> asList<T>(dynamic value, T Function(Map<String, dynamic> json) fromJson) => asMapList(value).map(fromJson).toList();

/// 整数数组字段（如 productidlist）。
List<int> asIntList(dynamic value) => (value as List<dynamic>? ?? const <dynamic>[]).map((e) => (e as num).toInt()).toList();
