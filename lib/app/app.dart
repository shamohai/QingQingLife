import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/analytics/umeng_analytics.dart';
import 'providers/theme_provider.dart';
import 'providers/user_session_cleanup.dart';
import 'router/app_router.dart';
import 'router/route_location.dart';
import 'router/route_names.dart';
import 'router/window_rail_buttons.dart';
import 'theme/app_theme.dart';
import '../core/deeplink/app_link.dart';
import '../core/deeplink/deep_link_receiver.dart';
import '../core/network/providers.dart';
import '../core/update/models/app_update_info.dart';
import '../core/update/providers/app_update_provider.dart';
import '../core/update/services/startup_video_update_service_stub.dart' if (dart.library.io) '../core/update/services/startup_video_update_service.dart';
import '../core/update/widgets/app_update_dialog.dart';
import 'startup/startup_video_gate.dart';

/// 全局资源 bundle：热更新镜像中有同名文件则优先使用
final _hotAssetBundle = HotAssetBundle();

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> with WidgetsBindingObserver {
  /// 等待弹出的 apk 升级信息（启动视频播放期间拿到的结果会先暂存）
  AppUpdateInfo? _pendingUpdate;

  /// 启动视频是否已结束，MaterialApp 已挂载
  bool _appReady = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    ref.read(umengAnalyticsProvider).onAppLifecycleChanged(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final router = ref.watch(appRouter);

    // 退出登录 / 401 失效时清理账号维度的 Provider 缓存，避免换账号后看到上个账号的数据
    ref.watch(userSessionCleanupProvider);

    // 仅 apk 升级会返回结果；纯热更新在 appUpdateProvider 中已被过滤，不弹窗
    ref.listen(appUpdateProvider, (previous, next) {
      final info = next.value;
      if (info == null) return;
      _pendingUpdate = info;
      _tryShowUpdateDialog();
    });

    return StartupVideoGate(
      onReady: () {
        _appReady = true;
        _tryShowUpdateDialog();
      },
      child: DeepLinkReceiver(
        onLocation: (location) => _landDeepLink(location),
        child: MaterialApp.router(
          title: '青轻生活',
          debugShowCheckedModeBanner: false,
          themeMode: themeMode,
          theme: AppTheme.themeData,
          darkTheme: AppTheme.darkThemeData,
          routerConfig: router,
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          supportedLocales: const [Locale('zh', 'CN')],
          // iphone_duo 官方要求：DuoScope 之下、navigator 之上放 KeyboardAboveFold，
          // 竖直展开时键盘抬到折叠线附近，让输入框保持在折叠线上方
          builder: (context, child) => DuoScope(
            child: KeyboardAboveFold(
              child: DefaultAssetBundle(
                bundle: _hotAssetBundle,
                child: WindowRailButtons(child: child ?? const SizedBox.shrink()),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 深链落地：Tab 根页面用 go 切换分支，二级/三级页面压到当前栈顶。
  ///
  /// 冷启动时链接会早于 `Router` 的首帧匹配到达，此时匹配栈还是空的：直接 `push`
  /// 会让目标页成为栈底，返回时没有上一页可退（系统返回键会直接退出 App）。
  /// 这里等 Router 就绪（匹配栈非空，即首页已就位）后再压栈。
  void _landDeepLink(String location, [int attempt = 0]) {
    final router = ref.read(appRouter);
    // 分发链接（/link/dispatch?route=...）先解析出最终页面，后续判断与去重都针对真实页面
    final uri = Uri.tryParse(location);
    final target = uri == null ? location : AppLink.dispatchRedirect(uri) ?? location;

    // Tab 根页面（含首页分支子页）必须用 go 切换分支，push 到壳层之外会得到没有 Tab 栏的壳层
    if (RouteLocation.isTabBranch(target)) {
      router.go(location);
      return;
    }

    if (RouteLocation.currentLocation(router) == null) {
      if (attempt >= 10) {
        // 兜底：Router 迟迟没就绪时仍然落地，至少页面能打开
        router.push(location);
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _landDeepLink(location, attempt + 1);
      });
      return;
    }

    // 匹配栈停在未匹配的错误态时 push 会保留错误，先把首页放回去
    if (RouteLocation.isErrored(router)) {
      router
        ..go(RouteNames.home)
        ..push(location);
      return;
    }

    // 已经停在同一页面时忽略，避免同一个分享链接被反复打开后在栈里叠出多个相同页面
    if (RouteLocation.isCurrentPage(router, target)) return;
    router.push(location);
  }

  /// 条件满足（启动视频结束 + 有待弹信息）时弹出升级窗口，弹出后清空待弹状态
  void _tryShowUpdateDialog() {
    final info = _pendingUpdate;
    if (!_appReady || info == null) return;
    _pendingUpdate = null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = rootNavigatorKey.currentContext;
      if (ctx == null || !ctx.mounted) {
        // 导航尚未就绪，放回待弹状态，等下一次触发
        _pendingUpdate = info;
        return;
      }
      showAppUpdateDialog(ctx, info, onDismissToday: () => ref.read(localStorageProvider).putString(appUpdateDismissedDateKey, todayDateKey()));
    });
  }
}
