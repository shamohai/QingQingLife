import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../constants/api_security_constants.dart';
import '../../crypto/signature_helper.dart';
import '../../logging/app_logger.dart';
import '../../storage/device_storage.dart';

import '../../utils/common_utils.dart';

/// 请求签名拦截器
///
/// 对齐 JS 版 `buildPayload` + `baseOptions` 的签名逻辑：
///
/// 请求流程：
/// 1. 收集 meta 信息（设备 ID、平台、版本、渠道等）
/// 2. 从 options.extra['authtoken'] 读取登录 token（由 AuthInterceptor 注入）
/// 3. 构建完整请求体（含 authtoken + meta）
/// 4. 生成 MD5 签名：MD5(body + key + secret)
/// 5. 将签名字段附加到 URL query params：?v=1&key=xxx&sign=xxx
/// 6. 请求体仍以明文 JSON 发送（后端当前只校验签名，不做 AES 加密）
class EncryptInterceptor extends Interceptor {
  /// 请求体中 authtoken 为 0 时的占位值
  static const String _noAuthToken = '0';

  /// 缓存的设备信息，避免每次请求都异步获取
  static String? _cachedDeviceId;
  static String? _cachedPhoneModel;
  static String? _cachedAppVersion;
  static int? _cachedPlatform;
  static int? _cachedOsNumber;
  static bool _deviceInfoInitialized = false;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      // 1. 读取 token（由 AuthInterceptor 预先写入 extra）
      final rawToken = options.extra['authtoken'] as String?;
      final authtoken = (rawToken != null && rawToken.isNotEmpty) ? rawToken : _noAuthToken;

      // 2. 获取设备信息（首次请求时初始化，后续复用缓存）
      await _ensureDeviceInfoInitialized();

      final platform = _cachedPlatform!;
      final os = _cachedOsNumber!;
      final phoneModel = _cachedPhoneModel!;
      final version = _cachedAppVersion!;
      final deviceId = options.extra['devid'] as String? ?? _cachedDeviceId!;
      const channel = ApiSecurityConstants.defaultChannel;

      // 3. 构建明文请求体（JSON）
      final bodyMap = <String, dynamic>{
        'authtoken': int.tryParse(authtoken) ?? 0,
        'meta': {'channel': channel, 'devid': deviceId, 'os': os, 'phonemodel': phoneModel, 'platform': platform, 'version': version},
      };

      // 如果有原始 data，合并进去
      if (options.data != null && options.data is Map) {
        bodyMap.addAll(Map<String, dynamic>.from(options.data as Map));
      }

      final plainBody = const JsonEncoder.withIndent('  ').convert(bodyMap);

      // 5. 签名
      final key = SignatureHelper.generateKey();
      final sign = SignatureHelper.computeSign(plainBody, key);

      // 6. 拼接 URL 参数（Dio 5.x：uri 是 final，通过 copyWith 或直接修改 path/queryParameters）
      final uri = options.uri.replace(
        queryParameters: <String, String>{...options.uri.queryParameters, 'v': '${ApiSecurityConstants.apiVersion}', 'key': key, 'sign': sign},
      );

      options
        ..path = uri.path
        ..queryParameters = uri.queryParameters
        ..data = plainBody
        ..headers['Content-Type'] = 'application/json; charset=utf-8'
        ..headers['Accept'] = 'application/json';

      // 接口请求参数日志：web 保持原有 debugPrint 输出；真机额外写入日志缓冲区，便于导出
      if (kDebugMode) {
        final requestLog = '${options.path} 接口Request参数：${CommonUtils.safeEncode(options.data)}';
        if (kIsWeb) {
          debugPrint(requestLog);
        } else {
          AppLogger.info(requestLog, module: 'network', event: 'http_request');
        }
      }
    } catch (e, st) {
      AppLogger.error('请求签名生成失败', module: 'encrypt_interceptor', error: e, stackTrace: st);
      return handler.reject(
        DioException(
          requestOptions: options,
          error: Exception('请求签名失败: $e'),
          type: DioExceptionType.unknown,
        ),
      );
    }

    return handler.next(options);
  }

  @override
  Future<void> onResponse(Response response, ResponseInterceptorHandler handler) async {
    return handler.next(response);
  }

  /// 确保设备信息已初始化（仅首次请求时执行异步操作）
  static Future<void> _ensureDeviceInfoInitialized() async {
    if (_deviceInfoInitialized) return;

    _cachedDeviceId = await DeviceStorage.getDeviceId();
    _cachedPlatform = _getFlutterPlatform();
    _cachedOsNumber = _getOsNumber(_cachedPlatform!);
    _cachedPhoneModel = _getPhoneModel();
    _cachedAppVersion = await _getAppVersion();
    _deviceInfoInitialized = true;
  }

  /// 获取 Flutter 运行平台（0=app, 1=小程序, 2=web）
  static int _getFlutterPlatform() {
    if (kIsWeb) return 1;
    return 0;
  }

  /// 获取 OS 类型（0=iOS, 1=安卓/鸿蒙）
  static int _getOsNumber(int platform) {
    if (kIsWeb) return 1;
    return Platform.isIOS ? 0 : 1;
  }

  /// 获取手机型号
  static String _getPhoneModel() {
    if (kIsWeb) return 'Web Browser';
    if (Platform.isAndroid) {
      return Platform.operatingSystemVersion;
    } else if (Platform.isIOS) {
      return 'iPhone';
    }
    return 'Unknown';
  }

  /// 获取 App 版本号
  static Future<String> _getAppVersion() async {
    final PackageInfo packageInfo = await PackageInfo.fromPlatform();
    final String buildNumber = packageInfo.buildNumber;
    return buildNumber;
  }
}
