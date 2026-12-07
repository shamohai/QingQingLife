import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/device_storage.dart';
import '../storage/secure_storage.dart';

enum SessionState { loading, authenticated, unauthenticated }

class SessionNotifier extends Notifier<SessionState> {
  final SecureStorage _storage = SecureStorage();
  late final Future<void> _initialization;
  int _operationGeneration = 0;

  @override
  SessionState build() {
    _initialization = _restoreSession();
    return SessionState.loading;
  }

  Future<void> ensureInitialized() => _initialization;

  Future<void> _restoreSession() async {
    final generation = _operationGeneration;
    try {
      final token = await _storage.readAuthToken();
      if (!ref.mounted) return;
      if (generation == _operationGeneration && state == SessionState.loading) {
        state = token != null && token.isNotEmpty ? SessionState.authenticated : SessionState.unauthenticated;
      }
    } catch (_) {
      if (!ref.mounted) return;
      if (generation == _operationGeneration && state == SessionState.loading) state = SessionState.unauthenticated;
    }
  }

  /// 保存登录状态。
  ///
  /// 所有登录路径（微信授权、手机号、绑定手机号、Web 测试登录）都经过这里，
  /// 只写入一份 authtoken 与 devid，避免同一凭证在多处存储产生不一致。
  ///
  /// [deviceId] 仅在 Web 测试登录等需要人工指定设备身份时传入；
  /// 未传入时复用已保存的设备 ID，不存在才生成新的。
  Future<void> login(String authToken, {String? deviceId}) async {
    _operationGeneration++;
    state = SessionState.loading;
    try {
      final resolvedDeviceId = (deviceId != null && deviceId.isNotEmpty) ? deviceId : await DeviceStorage.getDeviceId();
      await _storage.writeAuthToken(authToken);
      await _storage.writeDeviceId(resolvedDeviceId);
      state = SessionState.authenticated;
    } catch (_) {
      // 存储写入失败时回退到未登录，避免会话状态永久停留在 loading
      state = SessionState.unauthenticated;
      rethrow;
    }
  }

  Future<void> logout() async {
    _operationGeneration++;
    state = SessionState.loading;
    try {
      await _storage.clearTokens();
    } finally {
      // 即使本地存储清理失败，也要让界面退出登录态，避免页面一直停在 loading。
      state = SessionState.unauthenticated;
    }
  }

  /// 登录态失效（HTTP 401）时的统一处理。
  ///
  /// 只清理本地凭证、不请求服务端登出接口：此时 token 已失效，
  /// 再发一次登出请求只会再次 401 并形成递归。
  ///
  /// 会话进入 [SessionState.unauthenticated] 后，`appRouter` 的
  /// `_RouterRefreshListenable` 会触发重新校验，把用户带回登录页。
  ///
  /// 非登录态（loading / unauthenticated）直接忽略，保证并发请求同时 401 时只处理一次。
  Future<void> handleUnauthorized() async {
    if (state != SessionState.authenticated) return;
    _operationGeneration++;
    try {
      await _storage.clearTokens();
    } catch (_) {
      // 本地清理失败也要退出登录态，否则用户会卡在“已登录但请求全失败”的状态。
    } finally {
      state = SessionState.unauthenticated;
    }
  }

  Future<void> savePendingWechatCode(String code) async {
    await _storage.put('pending_wechat_code', code);
  }

  Future<String?> readPendingWechatCode() async {
    return await _storage.get('pending_wechat_code');
  }

  Future<void> clearPendingWechatCode() async {
    await _storage.remove('pending_wechat_code');
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionState>(SessionNotifier.new, name: 'sessionProvider');
