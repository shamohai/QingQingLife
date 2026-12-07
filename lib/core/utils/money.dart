import 'package:intl/intl.dart';

/// 精确金额值对象，内部以 int 分 存储，杜绝 double 精度误差。
class Money {
  final int cents;

  const Money(this.cents);

  factory Money.fromYuan(double yuan) => Money((yuan * 100).round());
  factory Money.fromCents(int cents) => Money(cents);
  static const zero = Money(0);

  String toYuanString() => (cents / 100).toStringAsFixed(2);

  String format({String currency = '¥'}) {
    final formatter = NumberFormat('#,##0.00', 'en_US');
    return currency + formatter.format(cents / 100);
  }

  // ── 统一格式化入口 ──────────────────────────────────────────────────────
  //
  // 项目里金额存在三种来源：接口返回的 int 分、后端 Decimal 元、少量 double 元。
  // 展示层统一走下面三个方法，避免各页面各写一份 toStringAsFixed。
  //
  // 注意：这里刻意不带千分位，与现有页面视觉保持一致；
  // 需要千分位的场景请用实例方法 [format]。

  /// 以「分」格式化，两位小数：`123456` → `¥1234.56`
  ///
  /// [currency] 传空串可只取数字部分（用于自己拼接前缀的场景）。
  static String formatCents(int cents, {String currency = '¥'}) => currency + (cents / 100).toStringAsFixed(2);

  /// 以「分」格式化，取整元：`123456` → `¥1235`
  ///
  /// 用于「已减免 20 元」这类不需要小数的展示，四舍五入规则与 `toStringAsFixed(0)` 一致。
  static String formatCentsWhole(int cents, {String currency = '¥'}) => currency + (cents / 100).toStringAsFixed(0);

  /// 以「元」格式化（接口返回 double 时使用），两位小数：`12.3` → `¥12.30`
  static String formatYuan(double yuan, {String currency = '¥'}) => currency + yuan.toStringAsFixed(2);

  Money operator +(Money other) => Money(cents + other.cents);
  Money operator -(Money other) => Money(cents - other.cents);
  Money operator *(int multiplier) => Money(cents * multiplier);

  bool operator >(Money other) => cents > other.cents;
  bool operator <(Money other) => cents < other.cents;
  bool operator >=(Money other) => cents >= other.cents;
  bool operator <=(Money other) => cents <= other.cents;

  bool get isZero => cents == 0;
  bool get isPositive => cents > 0;
  bool get isNegative => cents < 0;

  @override
  bool operator ==(Object other) => other is Money && other.cents == cents;
  @override
  int get hashCode => cents.hashCode;
  @override
  String toString() => 'Money(cents: $cents)';
}
