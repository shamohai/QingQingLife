import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// 构建 App 内统一的 WebView 组件。
///
/// Android 使用混合合成（hybrid composition）渲染：华为等机型在旧的 PlatformView 渲染策略下，
/// 同一页面偶发白屏（服务端与 DOM 均正常）。其他平台保持默认的 [WebViewWidget]。
Widget buildAppWebViewWidget(WebViewController controller) {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return WebViewWidget.fromPlatformCreationParams(
      params: AndroidWebViewWidgetCreationParams(controller: controller.platform, displayWithHybridComposition: true),
    );
  }
  return WebViewWidget(controller: controller);
}
