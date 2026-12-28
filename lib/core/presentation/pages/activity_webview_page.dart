import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iphone_duo/iphone_duo.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'package:qingqinglife/core/location/activity_location_service.dart';
import 'package:qingqinglife/core/location/device_location_service.dart';
import 'package:qingqinglife/core/location/location_gate.dart';
import 'package:qingqinglife/features/home/data/models/weimeng_activity_location.dart';

import '../../../core/logging/app_logger.dart';
import '../../share/image_save_provider.dart';
import '../../webview/app_webview_user_agent.dart';
import '../../webview/app_webview_widget.dart';
import '../../webview/h5_bridge_handler.dart';
import '../../widgets/side_action_rail.dart';

/// 活动定位失败时的提示文案（沿用原文案）。
const String _locationErrorMessage = '无法获取当前位置，请开启定位权限后重试';

/// 活动专用 H5 页面，提供 AppShare JavaScriptChannel，不影响常规 WebView。
class ActivityWebViewPage extends ConsumerStatefulWidget {
  final String url;
  final String title;
  final String? activityType;

  const ActivityWebViewPage({super.key, required this.url, this.title = '活动详情', this.activityType});

  @override
  ConsumerState<ActivityWebViewPage> createState() => _ActivityWebViewPageState();
}

class _ActivityWebViewPageState extends ConsumerState<ActivityWebViewPage> with WidgetsBindingObserver {
  WebViewController? _controller;
  late final H5BridgeHandler _bridgeHandler;
  int _loadingProgress = 0;
  String? _errorMessage;

  /// 定位失败原因；非空且可打开设置时，错误区域按钮变为「打开定位设置」。
  LocationFailure? _locationFailure;

  /// 已跳转到系统设置页，等待用户返回后自动重新获取位置。
  bool _awaitingSettings = false;

  bool get _needsLocation => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bridgeHandler = H5BridgeHandler(
      fallbackTitle: widget.title,
      readCurrentUrl: () async => _controller?.currentUrl(),
      imageSaveService: ref.read(imageSaveServiceProvider),
    );
    if (kIsWeb) {
      // Web 端 webview_flutter 未实现 JS Channel 等接口，改为拼接后用新窗口打开。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openOnWeb();
      });
      return;
    }
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('AppShare', onMessageReceived: (message) => _bridgeHandler.handleMessage(context, message.message))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (mounted) setState(() => _loadingProgress = progress);
          },
          onPageStarted: (_) {
            if (mounted) setState(() => _errorMessage = null);
          },
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame == true) {
              setState(() => _errorMessage = '页面加载失败，请稍后重试');
            }
          },
        ),
      );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _setupUserAgentAndLoad();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 从系统设置页返回前台时，若刚才跳转过设置页，则自动重新获取位置。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _awaitingSettings) {
      _awaitingSettings = false;
      _reload();
    }
  }

  /// 构造最终 URL（与移动端逻辑一致），Web 端仅打印并在新窗口打开。
  /// 活动 WebView 先获取定位，定位失败则不请求 SSO 参数，也不加载 H5。
  Future<String?> _buildFinalUrl() async {
    var finalUrl = widget.url;
    final actType = widget.activityType?.trim().toLowerCase();
    debugPrint('[线上活动] 原始URL (activityType=$actType): ${widget.url}');
    if (_needsLocation) {
      final deviceLocation = ref.read(deviceLocationServiceProvider);
      final ready = await LocationGate.ensure(context: context, service: deviceLocation);
      if (!ready) {
        // 用户取消定位引导：不进入活动，直接返回上一页。
        if (mounted) Navigator.of(context).maybePop();
        return null;
      }
      if (!mounted) return null;
      final locationResult = await deviceLocation.getPosition();
      if (locationResult case LocationError(failure: final failure)) {
        debugPrint('[线上活动] 定位失败: $failure');
        if (mounted) {
          setState(() {
            _errorMessage = _locationErrorMessage;
            _locationFailure = failure;
          });
        }
        return null;
      }
      final position = (locationResult as LocationSuccess).position;
      _locationFailure = null;

      final response = await ref.read(activityLocationServiceProvider).getWeimengActivityLocation(position: position);
      if (!response.success || response.data == null) {
        final message = response.message.isNotEmpty ? response.message : '获取活动信息失败，请稍后重试';
        debugPrint('[线上活动] 获取活动位置/SSO 参数失败: code=${response.code}, message=$message');
        if (mounted) setState(() => _errorMessage = message);
        return null;
      }
      final baseUri = Uri.tryParse(widget.url);
      if (baseUri != null) {
        final builtUri = buildWeimengActivityUri(baseUri, response.data!, activityType: widget.activityType);
        finalUrl = builtUri.toString();
      }
    }
    debugPrint('[线上活动] 拼接后最终WebView URL: $finalUrl');
    return finalUrl;
  }

  Future<void> _openOnWeb() async {
    final finalUrl = await _buildFinalUrl();
    if (!mounted || finalUrl == null) return;
    await launchUrl(Uri.parse(finalUrl), webOnlyWindowName: '_blank');
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _setupUserAgentAndLoad() async {
    final controller = _controller;
    if (controller == null) return;
    final finalUrl = await _buildFinalUrl();
    if (finalUrl == null) return;
    AppLogger.debug('线上活动 WebView 加载 URL: $finalUrl', module: 'activity_webview');
    await applyAppUserAgent(controller);
    if (mounted) {
      await controller.loadRequest(Uri.parse(finalUrl));
    }
  }

  Future<void> _reload() async {
    final controller = _controller;
    if (controller == null) {
      await _openOnWeb();
      return;
    }
    setState(() => _errorMessage = null);
    // 首次 SSO 参数获取失败时页面尚未加载，reload 无效，需重新构造 URL 加载
    await _setupUserAgentAndLoad();
  }

  /// 错误区域按钮：定位失败且可打开设置时跳转设置页，否则重新加载。
  Future<void> _onErrorAction() async {
    final failure = _locationFailure;
    if (failure != null && failure.canOpenSettings) {
      _awaitingSettings = true;
      await ref.read(deviceLocationServiceProvider).openSettingsFor(failure);
      return;
    }
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final canOpenSettings = _locationFailure?.canOpenSettings ?? false;
    // iphone_duo 官方约定：状态栏在侧边时，返回与图标动作按钮都位于竖栏操作列，
    // 顶部栏只保留标题（返回由 WindowRailButtons 提供，刷新排在返回下方 44 + 8）
    final side = SideToolbar.show(context);
    return SideActionRail(
      top: SideActionRail.railTopOf(context) + 52,
      actions: [SideRailAction(icon: Icons.refresh, tooltip: '重新加载', onTap: _reload)],
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          automaticallyImplyLeading: false,
          leading: side ? null : BackButton(onPressed: () => Navigator.of(context).maybePop()),
          actions: [if (!side) IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))],
        ),
        body: kIsWeb || controller == null
            ? const Center(child: Text('已在新窗口打开活动页面'))
            : SafeArea(
                top: false,
                bottom: true,
                child: Stack(
                  children: [
                    if (_errorMessage == null) buildAppWebViewWidget(controller),
                    if (_errorMessage != null)
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_errorMessage!),
                            const SizedBox(height: 12),
                            FilledButton(onPressed: _onErrorAction, child: Text(canOpenSettings ? '打开定位设置' : '重新加载')),
                          ],
                        ),
                      ),
                    if (_loadingProgress < 100 && _errorMessage == null) LinearProgressIndicator(value: _loadingProgress / 100),
                  ],
                ),
              ),
      ),
    );
  }
}
