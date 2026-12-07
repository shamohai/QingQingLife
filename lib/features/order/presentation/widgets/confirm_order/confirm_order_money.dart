import '../../../../../core/utils/money.dart';
/// 确认订单页金额格式化：分 → ¥x.xx
String formatConfirmOrderMoney(int cents) => Money.formatCents(cents);
