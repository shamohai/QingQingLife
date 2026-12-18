import 'package:flutter/services.dart';

import '../../network/api_client.dart';
import '../../storage/local_storage.dart';
import '../../storage/secure_storage.dart';
import 'check_update_client.dart';

/// Web / Non-IO 平台的存根实现，杜绝引入 [dart:io] 和 [path_provider]
class StartupVideoUpdateService {
  StartupVideoUpdateService({ApiClient? apiClient, LocalStorage? storage})
    : _apiClient = apiClient ?? ApiClient(storage: SecureStorage()),
      _storage = storage ?? LocalStorage();

  final ApiClient _apiClient;
  final LocalStorage _storage;

  Future<void> syncAppBuildOnLaunch() async {}

  Future<dynamic> getValidLocalVideoFile() async => null;

  /// Web 端不做资源热更新镜像，但仍请求 CheckUpdate 并记录服务端下发的
  /// `hotfixversion.buildnumber`，保证后续请求把已同步的版本号作为
  /// `hotfixversion` 上报，而不是一直传 0。
  Future<bool> checkAndDownloadUpdate() async {
    try {
      final data = await CheckUpdateClient.fetch(_apiClient, _storage);
      final buildNumber = CheckUpdateClient.hotfixBuildNumber(data);
      if (buildNumber != null) {
        await CheckUpdateClient.saveHotfixVersion(_storage, buildNumber);
      }
    } catch (_) {}
    return false;
  }
}

/// Web 端不做热更新镜像，直接使用内置资源
class HotAssetBundle extends AssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);
}
