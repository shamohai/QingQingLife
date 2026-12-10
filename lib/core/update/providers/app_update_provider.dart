import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/config/app_config.dart';
import '../../network/api_client.dart';
import '../../network/providers.dart';
import '../../storage/local_storage.dart';
import '../models/app_update_info.dart';
import '../services/check_update_client.dart';

/// 今日不再提醒：记录当天日期（yyyy-MM-dd），当天不再弹出非强制升级
const String appUpdateDismissedDateKey = 'app_update_dismissed_date';

/// 当天日期字符串，用于「今日不再提醒」判断
String todayDateKey() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
}

/// 检查原生 App 是否有新版本（CheckUpdate 接口的 `appversion` 节点）
///
/// 规则：
/// - `appversion` 为空（纯热更新）：返回 null，不弹窗；热更新资源由 bootstrap 静默下载。
/// - 非强制升级：默认尊重当天勾选过的「今日不再提醒」，次日恢复提醒。
/// - 强制升级：每次检查都返回（不可取消，直到安装新版本）。
///
/// [forceRefresh] 用户主动检查时重新请求接口，避免拿到启动时缓存的旧结果。
/// [ignoreDismissedToday] 用户主动检查时忽略「今日不再提醒」，始终返回新版本信息。
/// 无新版本、请求失败或读取本地版本失败时返回 null。
Future<AppUpdateInfo?> checkAppUpdate({
  required ApiClient apiClient,
  required LocalStorage storage,
  bool forceRefresh = false,
  bool ignoreDismissedToday = false,
}) async {
  try {
    final packageInfo = await PackageInfo.fromPlatform();
    final localBuildNumber = int.tryParse(packageInfo.buildNumber) ?? AppConfig.appVersionCode;
    final data = await CheckUpdateClient.fetch(apiClient, storage, forceRefresh: forceRefresh);
    if (data == null) return null;

    final info = AppUpdateInfo.tryParse(data);
    if (info == null || info.buildNumber <= localBuildNumber) return null;

    if (!info.isForceUpdate && !ignoreDismissedToday) {
      final dismissedDate = await storage.getString(appUpdateDismissedDateKey) ?? '';
      if (dismissedDate == todayDateKey()) return null;
    }
    return info;
  } catch (_) {
    return null;
  }
}

/// 启动时检查原生 apk 新版本
///
/// 同一次启动复用同一份 CheckUpdate 结果；失败时静默返回 null，不阻塞主流程。
final appUpdateProvider = FutureProvider<AppUpdateInfo?>((ref) {
  return checkAppUpdate(apiClient: ref.read(apiClientProvider), storage: ref.read(localStorageProvider));
});
