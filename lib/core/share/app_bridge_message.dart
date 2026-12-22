import 'dart:convert';

import 'activity_share_message.dart';

/// H5 通过 `AppShare.postMessage` 发送到 App 的桥接消息。
sealed class AppBridgeMessage {
  const AppBridgeMessage();

  /// 解析桥接消息。
  ///
  /// 不带 `action` 字段的消息沿用历史分享协议；带 `action` 时必须为已约定的动作，
  /// 未知动作直接忽略，避免旧版 App 或未约定消息误触发分享面板。
  static AppBridgeMessage? tryParse(String message) {
    try {
      final decoded = jsonDecode(message);
      if (decoded is! Map<String, dynamic>) return null;

      final action = decoded['action'];
      if (action == null) {
        final shareMessage = ActivityShareMessage.tryParse(message);
        return shareMessage == null ? null : AppBridgeShareMessage(shareMessage);
      }
      if (action is! String) return null;

      if (action == 'saveImage') {
        // 二选一：url 为远程图片地址；data 为 canvas 导出的 base64 data URL。
        final url = decoded['url'];
        final data = decoded['data'];
        if (url != null && data != null) return null;
        if (url is String) {
          final trimmed = url.trim();
          if (!_isHttpUrl(trimmed)) return null;
          return AppBridgeSaveImageMessage.url(trimmed);
        }
        if (data is String) {
          final trimmed = data.trim();
          if (!_isImageDataUrl(trimmed)) return null;
          return AppBridgeSaveImageMessage.data(trimmed);
        }
        return null;
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  static bool _isHttpUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty;
  }

  static bool _isImageDataUrl(String value) {
    return _imageDataUrlPattern.hasMatch(value);
  }

  static final RegExp _imageDataUrlPattern = RegExp(r'^data:image/(?:jpeg|jpg|png|webp);base64,[A-Za-z0-9+/=\s]+$');
}

/// H5 分享消息，字段约定见 [ActivityShareMessage]。
final class AppBridgeShareMessage extends AppBridgeMessage {
  final ActivityShareMessage shareMessage;

  const AppBridgeShareMessage(this.shareMessage);
}

/// H5 请求保存海报图片到系统相册。
///
/// - 远程图片：`{"action":"saveImage","url":"https://..."}`
/// - canvas 导出数据：`{"action":"saveImage","data":"data:image/jpeg;base64,..."}`
final class AppBridgeSaveImageMessage extends AppBridgeMessage {
  final String? url;
  final String? data;

  const AppBridgeSaveImageMessage.url(String this.url) : data = null;

  const AppBridgeSaveImageMessage.data(String this.data) : url = null;
}
