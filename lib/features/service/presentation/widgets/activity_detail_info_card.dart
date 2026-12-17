import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';

import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';

import '../../../../app/config/app_config.dart';
import '../../domain/models/offline_activity_detail_model.dart';
import 'memsafe_cached_image_factory.dart';

class ActivityDetailInfoCard extends StatelessWidget {
  final OfflineActivityDetail detail;

  const ActivityDetailInfoCard({super.key, required this.detail});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, -2))],
        ),
        padding: const EdgeInsets.only(top: 10, bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(padding: EdgeInsets.symmetric(horizontal: 19), child: _ActivityIntroHeader()),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: _ActivityMetadata(detail: detail),
            ),
            if (detail.contentHtml.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: HtmlWidget(
                  _removeTableFixedHeights(detail.contentHtml),
                  baseUrl: Uri.parse(AppConfig.baseUrl),
                  // 用自定义工厂限制富文本图片解码尺寸，避免超大原图撑爆内存导致闪退
                  factoryBuilder: () => MemSafeCachedImageFactory(),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: Colors.black, height: 1.5),
                  // 兜底：通过 customStylesBuilder 再次确保单元格高度自适应
                  customStylesBuilder: (element) {
                    final tag = element.localName;
                    if (tag == 'td' || tag == 'th') {
                      return {'height': 'auto', 'min-height': '0', 'vertical-align': 'top'};
                    }
                    return null;
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 预处理 HTML：移除 table/tr/td/th 的固定 height 样式
  /// 解决 flutter_widget_from_html 解析后仍施加固定高度约束导致溢出
  String _removeTableFixedHeights(String html) {
    return html
        // 移除 tr 的 height 样式
        .replaceAllMapped(RegExp(r'(<tr[^>]*\s)height\s*:\s*\d+px([^>]*>)'), (m) => '${m.group(1)}${m.group(2)}')
        .replaceAllMapped(RegExp(r'(<tr[^>]*\s)style\s*=\s*"([^"]*?)height\s*:\s*\d+px([^"]*?)"'), (m) {
          final style = m.group(2)!.replaceAll(RegExp(r'height\s*:\s*\d+px\s*;?'), '');
          return '${m.group(1)}style="$style"${m.group(3)}';
        })
        // 移除 td/th 的 height 样式
        .replaceAllMapped(RegExp(r'(<t[dh][^>]*\s)height\s*:\s*\d+px([^>]*>)'), (m) => '${m.group(1)}${m.group(2)}')
        .replaceAllMapped(RegExp(r'(<t[dh][^>]*\s)style\s*=\s*"([^"]*?)height\s*:\s*\d+px([^"]*?)"'), (m) {
          final style = m.group(2)!.replaceAll(RegExp(r'height\s*:\s*\d+px\s*;?'), '');
          return '${m.group(1)}style="$style"${m.group(3)}';
        });
  }
}

class _ActivityIntroHeader extends StatelessWidget {
  const _ActivityIntroHeader();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 43,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 25,
            child: Container(
              width: 94,
              height: 7,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.round),
                gradient: const LinearGradient(colors: [AppColors.serviceProjectBlue, Color(0x00F3F5F7)]),
              ),
            ),
          ),
          const Text(
            '活动简介',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.black, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _ActivityMetadata extends StatelessWidget {
  final OfflineActivityDetail detail;

  const _ActivityMetadata({required this.detail});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: Colors.black, height: 1.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MetadataLine(label: '活动时间', value: detail.dateRangeDisplay, style: style),
        // 报名时间字段暂无，后端补充后可添加
        if (detail.addressList.isNotEmpty)
          ...detail.addressList.asMap().entries.map((entry) {
            final index = entry.key + 1;
            final address = entry.value;
            final label = detail.addressList.length > 1 ? '活动地址$index' : '活动地址';
            // 调试：打印地址对象

            return _MetadataLine(label: label, value: address.address, style: style);
          }),
        _MetadataLine(label: '限制人数', value: detail.maxSignupCount > 0 ? '${detail.maxSignupCount}人' : null, style: style),
      ],
    );
  }
}

class _MetadataLine extends StatelessWidget {
  final String label;
  final String? value;
  final TextStyle style;

  const _MetadataLine({required this.label, required this.value, required this.style});

  @override
  Widget build(BuildContext context) {
    if (value == null || value!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text('$label：$value', style: style),
    );
  }
}
