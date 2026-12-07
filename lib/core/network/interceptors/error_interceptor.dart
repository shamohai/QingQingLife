import 'package:dio/dio.dart';

import '../exceptions/exceptions.dart';

/// 登录态失效（HTTP 401）时的回调。
///
/// 由 `apiClientProvider` 注入，指向 `SessionNotifier.handleUnauthorized`，
/// 在拦截器层统一触发，避免每个 Repository / 页面各自处理。
typedef UnauthorizedCallback = void Function();

/// 统一错误处理拦截器，将 DioException 转换为业务异常
class ErrorInterceptor extends Interceptor {
  ErrorInterceptor({this.onUnauthorized});

  /// 401 回调。可为空（单元测试或未注入会话时）。
  final UnauthorizedCallback? onUnauthorized;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final exception = _mapDioError(err);
    // 登录态失效统一在此上报，由会话层清理本地凭证并驱动路由跳登录页。
    // 回调内部自带状态判断与去重，未登录时不会重复触发。
    if (exception is AuthException) {
      onUnauthorized?.call();
    }
    handler.next(err.copyWith(error: exception));
  }

  NetworkException _mapDioError(DioException err) {
    final statusCode = err.response?.statusCode;
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ConnectionException(message: '网络连接异常，请检查网络设置');
      case DioExceptionType.badResponse:
        if (statusCode == 401) {
          return const AuthException(message: '登录已过期，请重新登录');
        }
        return HttpException(message: _extractServerMessage(err.response?.data) ?? 'HTTP $statusCode 错误', statusCode: statusCode);
      case DioExceptionType.cancel:
        return const NetworkException(message: '请求已取消');
      default:
        return NetworkException(message: err.message ?? '未知网络错误');
    }
  }

  /// 安全提取服务端错误信息。
  ///
  /// 错误响应体可能是 JSON Map、纯文本（String）、HTML 或其他类型，
  /// 只有 Map 且 message 为非空字符串时才返回，避免对非 Map 做下标访问导致异常。
  String? _extractServerMessage(dynamic data) {
    if (data is! Map) return null;
    final message = data['message'];
    if (message is! String || message.trim().isEmpty) return null;
    return message;
  }
}
