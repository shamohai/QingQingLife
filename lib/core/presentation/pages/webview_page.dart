import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../app/theme/app_colors.dart';
import '../../widgets/app_page_header.dart';
import '../../widgets/side_action_rail.dart';
import '../../share/image_save_service.dart';
import '../../webview/app_webview_user_agent.dart';
import '../../webview/app_webview_widget.dart';
import '../../webview/h5_bridge_handler.dart';

/// App 内 H5 页面。
class WebViewPage extends StatefulWidget {
  final String url;
  final String title;

  const WebViewPage({super.key, required this.url, this.title = '活动详情'});

  @override
  State<WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState extends State<WebViewPage> {
  late final WebViewController _controller;
  late final H5BridgeHandler _bridgeHandler;
  int _loadingProgress = 0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController();
    _bridgeHandler = H5BridgeHandler(fallbackTitle: widget.title, readCurrentUrl: () async => _controller.currentUrl(), imageSaveService: ImageSaveService());
    if (!kIsWeb) {
      _controller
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
    }
    _loadPage();
  }

  Future<void> _loadPage() async {
    if (!kIsWeb) await applyAppUserAgent(_controller);
    await _controller.loadRequest(Uri.parse(widget.url));
  }

  Future<void> _reload() async {
    if (kIsWeb) {
      await _controller.loadRequest(Uri.parse(widget.url));
      return;
    }
    setState(() => _errorMessage = null);
    await _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    // iphone_duo 官方约定：状态栏在侧边时，返回与图标动作按钮都位于竖栏操作列，
    // 顶部栏只保留标题（返回由 WindowRailButtons 提供，刷新排在返回下方 44 + 8）
    final side = SideToolbar.show(context);
    return SideActionRail(
      top: SideActionRail.railTopOf(context) + 52,
      actions: [SideRailAction(icon: Icons.refresh, tooltip: '重新加载', onTap: _reload)],
      child: Scaffold(
        appBar: AppPageHeader(
          title: widget.title,
          onBack: () => Navigator.of(context).maybePop(),
          centerTitle: true,
          backgroundColor: AppColors.surface,
          titleStyle:
              Theme.of(context).appBarTheme.titleTextStyle ??
              Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.onSurface) ??
              const TextStyle(color: AppColors.onSurface),
          iconColor: AppColors.onSurface,
          height: kToolbarHeight,
          safeAreaTop: true,
          right: side
              ? null
              : SizedBox(
                  width: 44,
                  height: kToolbarHeight,
                  child: IconButton(
                    tooltip: '重新加载',
                    onPressed: _reload,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    icon: const Icon(Icons.refresh, color: AppColors.onSurface),
                  ),
                ),
        ),
        body: SafeArea(
          top: false,
          bottom: true,
          child: Stack(
            children: [
              if (_errorMessage == null) buildAppWebViewWidget(_controller),
              if (_errorMessage != null)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_errorMessage!),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _reload, child: const Text('重新加载')),
                    ],
                  ),
                ),
              if (!kIsWeb && _loadingProgress < 100 && _errorMessage == null) LinearProgressIndicator(value: _loadingProgress / 100),
            ],
          ),
        ),
      ),
    );
  }
}
