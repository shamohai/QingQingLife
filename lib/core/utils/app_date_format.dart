/// 全项目统一的日期 / 时间展示格式。
///
/// 后端返回的时间字段统一按 `yyyy-MM-dd HH:mm(:ss)` 展示，
/// 各页面不要再各写一份 `padLeft(2, '0')` 的拼装逻辑，
/// 否则同一种时间在不同页面会出现格式不一致（有的带秒、有的不带）。
///
/// 使用示例：
/// ```dart
/// AppDateFormat.date(expireAt)                       // 2026-12-04
/// AppDateFormat.date(expireAt, fallback: '—')        // 空值时的占位文案
/// AppDateFormat.dateTime(createdAt)                  // 2026-12-04 17:36
/// AppDateFormat.dateTimeSeconds(paidAt)              // 2026-12-04 17:36:18
/// ```
abstract final class AppDateFormat {
  /// `yyyy-MM-dd`
  static String date(DateTime? value, {String fallback = ''}) {
    if (value == null) return fallback;
    return '${value.year.toString().padLeft(4, '0')}-${_two(value.month)}-${_two(value.day)}';
  }

  /// `yyyy-MM-dd HH:mm`
  static String dateTime(DateTime? value, {String fallback = ''}) {
    if (value == null) return fallback;
    return '${date(value)} ${_two(value.hour)}:${_two(value.minute)}';
  }

  /// `yyyy-MM-dd HH:mm:ss`
  static String dateTimeSeconds(DateTime? value, {String fallback = ''}) {
    if (value == null) return fallback;
    return '${dateTime(value)}:${_two(value.second)}';
  }

  /// `MM-dd`
  static String monthDay(DateTime? value, {String fallback = ''}) {
    if (value == null) return fallback;
    return '${_two(value.month)}-${_two(value.day)}';
  }

  static String _two(int part) => part.toString().padLeft(2, '0');
}
