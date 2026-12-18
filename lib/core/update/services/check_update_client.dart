import 'package:dio/dio.dart';

import '../../logging/app_logger.dart';
import '../../network/api_client.dart';
import '../../network/api_response.dart';
import '../../storage/local_storage.dart';

/// CheckUpdate 接口的统一请求入口（同一次启动只发起一次请求，结果在本次进程内共享）
///
/// 请求体只包含本地热更新版本号 `hotfixversion`，公共 meta 与 authtoken 由拦截器注入。
/// 弹窗（apk 升级）与热更新（资源下载）都从这里取同一份响应。
class CheckUpdateClient {
  CheckUpdateClient._();

  static const String apiPath = '/api/sys/app/checkupdate';
  static const String hotfixVersionKey = 'hot_update_hotfix_version';

  static Future<Map<String, dynamic>?>? _pending;

  /// 获取 CheckUpdate 响应；失败时返回 null
  ///
  /// 默认复用本次进程内的请求结果；[forceRefresh] 用于用户主动检查更新时重新请求。
  /// 失败的 Future 不会留在缓存中，下一次调用仍可重试。
  static Future<Map<String, dynamic>?> fetch(ApiClient apiClient, LocalStorage storage, {bool forceRefresh = false}) {
    final pending = _pending;
    if (!forceRefresh && pending != null) return pending;

    final request = _request(apiClient, storage);
    _pending = request;
    request.then((data) {
      if (data == null && identical(_pending, request)) _pending = null;
    });
    return request;
  }

  /// 从 CheckUpdate 响应中提取服务端下发的热更新构建号（`hotfixversion.buildnumber`）
  ///
  /// 仅当 `hotfixversion.ishotfix == true` 且 `buildnumber > 0` 时返回，否则返回 null。
  static int? hotfixBuildNumber(Map<String, dynamic>? data) {
    final hotfix = data?['hotfixversion'];
    if (hotfix is! Map || hotfix['ishotfix'] != true) return null;
    final buildNumber = (hotfix['buildnumber'] as num?)?.toInt() ?? 0;
    return buildNumber > 0 ? buildNumber : null;
  }

  /// 记录本地已应用的热更新构建号，下一次请求作为 `hotfixversion` 上报
  static Future<void> saveHotfixVersion(LocalStorage storage, int buildNumber) {
    return storage.putString(hotfixVersionKey, '$buildNumber');
  }

  static Future<Map<String, dynamic>?> _request(ApiClient apiClient, LocalStorage storage) async {
    try {
      final localHotfixVersion = int.tryParse(await storage.getString(hotfixVersionKey) ?? '') ?? 0;
      final ApiResponse<Map<String, dynamic>> response = await apiClient.post<Map<String, dynamic>>(
        apiPath,
        data: {'hotfixversion': localHotfixVersion},
        fromJson: (data) => Map<String, dynamic>.from(data as Map),
        options: Options(connectTimeout: const Duration(seconds: 60), receiveTimeout: const Duration(seconds: 60)),
      );
      if (!response.success) {
        AppLogger.warning('CheckUpdate 返回失败: ${response.message}', module: 'check_update', data: {'code': response.code});
        return null;
      }
      return response.dataOrNull;
    } catch (e) {
      AppLogger.warning('CheckUpdate 请求异常', module: 'check_update', error: e);
      return null;
    }
  }
}
