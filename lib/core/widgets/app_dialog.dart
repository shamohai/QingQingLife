import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

/// 统一确认弹窗
class AppDialog {
  static Future<bool?> show({
    required BuildContext context,
    required String title,
    String? content,
    String confirmText = '确认',
    String cancelText = '取消',
  }) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      // 折痕在中间时让弹窗只出现在未折叠一侧，避免跨折痕显示
      builder: (ctx) => DialogOffFold(
        child: AlertDialog(
          title: Text(title),
          content: content != null ? Text(content) : null,
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancelText)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(confirmText)),
          ],
        ),
      ),
    );
  }
}
