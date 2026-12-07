import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// 全局轻提示（SnackBar）统一出口。
///
/// 为什么需要它：
/// 之前各页面直接 `ScaffoldMessenger.of(context).showSnackBar(SnackBar(...))`，
/// 79 处调用的 `behavior` / `duration` / 错误配色各不相同，同一个 App 里
/// 提示的位置和停留时间会跳来跳去。
///
/// 统一后：
/// - 位置固定 floating，不遮挡底部操作栏；
/// - 默认 2 秒，业务需要更短/更长时显式传 [duration]；
/// - 新提示会立即替换旧提示，避免连续操作时排队堆积。
///
/// 使用示例：
/// ```dart
/// AppToast.show(context, '已加入购物车');
/// AppToast.error(context, '取消订单失败：$message');
/// ```
abstract final class AppToast {
  static const Duration defaultDuration = Duration(seconds: 2);

  /// 展示一条提示。
  ///
  /// [isError] 为 true 时使用错误色，用于失败类反馈。
  /// [message] 为空时不展示，避免出现空气泡。
  static void show(BuildContext context, String message, {bool isError = false, Duration? duration}) {
    if (message.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: duration ?? defaultDuration,
          backgroundColor: isError ? AppColors.error : null,
        ),
      );
  }

  /// 成功类反馈（如“保存成功”）。
  static void success(BuildContext context, String message, {Duration? duration}) => show(context, message, duration: duration);

  /// 失败类反馈（如“保存失败，请稍后重试”）。
  static void error(BuildContext context, String message, {Duration? duration}) => show(context, message, isError: true, duration: duration);
}
