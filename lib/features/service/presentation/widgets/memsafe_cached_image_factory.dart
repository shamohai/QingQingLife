import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';

/// 富文本图片工厂：在顶层增强工厂基础上限制网络图片的解码尺寸。
///
/// 背景：FWFH 默认的 CachedNetworkImageFactory.buildImageWidget 未传
/// memCacheWidth，超大原图（实测有 17009×8505 / 38MB）会按原始尺寸解码，
/// 单张即占约 552MB 内存，多张同时解码导致手机端 OOM 闪退。
///
/// 继承增强版 [WidgetFactory]（已混入 chewie/svg/webview 等全部 mixin），
/// 只覆写网络图片的 buildImageWidget：对 http(s) 图片加 [memCacheWidth]，
/// 把解码宽度压到卡片可用宽度（约 300dp，按 3 倍屏取 1080），内存降到几 MB；
/// 非网络图（asset/data/file）交回 super，保持原行为。
class MemSafeCachedImageFactory extends WidgetFactory {
  /// 富文本卡片内图片解码宽度上限（3 倍屏下约 300dp 的显示宽度）。
  static const int memCacheWidth = 1080;

  @override
  Widget? buildImageWidget(BuildTree tree, ImageSource src) {
    final url = src.url;
    if (!url.startsWith(RegExp('https?://'))) {
      return super.buildImageWidget(tree, src);
    }

    return CachedNetworkImage(
      fit: BoxFit.fill,
      imageUrl: url,
      memCacheWidth: memCacheWidth,
      errorWidget: (context, _, error) => onErrorBuilder(context, tree, error, src) ?? widget0,
      progressIndicatorBuilder: (context, _, progress) {
        final total = progress.totalSize;
        final value = total != null && total > 0 ? progress.downloaded / total : null;
        return onLoadingBuilder(context, tree, value, src) ?? widget0;
      },
    );
  }
}
