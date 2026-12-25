import 'package:flutter/material.dart';

import '../../app/theme/app_breakpoints.dart';

/// 底部弹层的宽度约束。
///
/// Material 3 默认把弹层最宽限制在 640dp 并居中。阔直板手机（600–840dp 的竖屏宽屏手机）
/// 宽度略超 640dp，默认约束会在左右各留一条空隙；这里返回满屏宽度，让弹层左右贴边。
/// 折叠屏展开态 / 平板保持默认（最宽 640dp 居中）；普通手机宽度本身不足 640dp，返回 null 即为满宽。
BoxConstraints? adaptiveBottomSheetConstraints(BuildContext context) {
  if (!context.isWideSlabPhone) return null;
  return BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width);
}

/// 统一底部面板
class AppBottomSheet {
  /// 显示底部面板；选择类弹层可通过返回值接收结果（弹层内 [Navigator.pop] 携带）
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    String? title,
    bool isScrollControlled = false,
    Color? backgroundColor,
    TextStyle? titleStyle,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      backgroundColor: backgroundColor,
      constraints: adaptiveBottomSheetConstraints(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(title, style: titleStyle ?? Theme.of(context).textTheme.headlineSmall),
            ),
          child,
        ],
      ),
    );
  }
}
