import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'exceptions/exceptions.dart';

/// 全局 Provider 自动重试策略（接入 ProviderScope.retry）。
///
/// Riverpod 默认对所有失败的 provider 重试 10 次，业务失败（如商品不存在）会被反复请求。
/// 这里由网络层统一决定：只对网络连接类异常（超时、断网）按默认退避重试；
/// 业务异常（[ApiException]）与 HTTP 错误直接失败，由页面的“重试”按钮主动刷新。
/// 网络连接异常最多重试 5 次。
const int _maxNetworkRetries = 5;

Duration? apiRetryPolicy(int retryCount, Object error) {
  // 网络拦截器把映射后的异常放在 DioException.error 中
  final cause = error is DioException ? error.error : error;
  if (cause is! ConnectionException) return null;
  return ProviderContainer.defaultRetry(retryCount, error, maxRetries: _maxNetworkRetries);
}
