import 'package:flutter/widgets.dart';

import '../share/activity_share_message.dart';
import '../share/app_bridge_message.dart';
import '../share/image_save_service.dart';
import '../widgets/app_share_sheet.dart';
import '../widgets/app_toast.dart';

/// H5 `AppShare` JavaScriptChannel 的统一消息处理：分享页面、保存海报图片到相册。
class H5BridgeHandler {
  H5BridgeHandler({required this.fallbackTitle, required this.readCurrentUrl, required this.imageSaveService});

  final String fallbackTitle;
  final Future<String?> Function() readCurrentUrl;
  final ImageSaveService imageSaveService;

  bool _isShareSheetOpen = false;
  bool _isSavingImage = false;

  Future<void> handleMessage(BuildContext context, String message) async {
    final parsed = AppBridgeMessage.tryParse(message);
    if (parsed == null) return;

    switch (parsed) {
      case AppBridgeShareMessage(:final shareMessage):
        await _handleShare(context, shareMessage);
      case AppBridgeSaveImageMessage():
        await _handleSaveImage(context, parsed);
    }
  }

  Future<void> _handleShare(BuildContext context, ActivityShareMessage shareMessage) async {
    if (!context.mounted || _isShareSheetOpen) return;

    _isShareSheetOpen = true;
    try {
      final currentUrl = await readCurrentUrl();
      if (!context.mounted) return;
      final payload = shareMessage.toSharePayload(fallbackTitle: fallbackTitle, fallbackUrl: currentUrl);
      await AppShareSheet.show(context: context, payload: payload);
    } finally {
      _isShareSheetOpen = false;
    }
  }

  Future<void> _handleSaveImage(BuildContext context, AppBridgeSaveImageMessage message) async {
    if (!context.mounted || _isSavingImage) return;

    final url = message.url;
    final data = message.data;
    if (url == null && data == null) return;

    _isSavingImage = true;
    AppToast.show(context, '正在保存到相册…');
    try {
      final result = url != null ? await imageSaveService.saveFromUrl(url) : await imageSaveService.saveFromDataUrl(data!);
      if (!context.mounted) return;
      if (result.isSuccess) {
        AppToast.success(context, result.userMessage);
      } else {
        AppToast.error(context, result.userMessage);
      }
    } finally {
      _isSavingImage = false;
    }
  }
}
