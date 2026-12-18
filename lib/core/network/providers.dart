import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import '../providers/session_provider.dart';
import '../storage/secure_storage.dart';
import '../storage/local_storage.dart';

/// ApiClient Provider，全局单例，通过 SecureStorage 注入 Token
///
/// 401 由 [ErrorInterceptor] 统一上报到 [SessionNotifier.handleUnauthorized]：
/// 清理本地凭证 → 会话进入 unauthenticated → 路由刷新把用户带回登录页。
/// 业务码 107 同样上报为登录失效。
final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(securityStorageProvider);
  return ApiClient(
    storage: storage,
    // 用 read 而非 watch：回调只在 401 / 107 时触发，不需要随会话状态重建 ApiClient。
    onUnauthorized: () => ref.read(sessionProvider.notifier).handleUnauthorized(),
  );
});

/// SecureStorage Provider
final securityStorageProvider = Provider<SecureStorage>((_) => SecureStorage());

/// LocalStorage Provider
final localStorageProvider = Provider<LocalStorage>((_) => LocalStorage());
