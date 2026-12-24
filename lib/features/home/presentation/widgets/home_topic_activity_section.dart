import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../product/domain/repositories/product_repository.dart';
import '../../../../core/widgets/app_image.dart';

/// 线下活动模块：横向滑动，每行约 2.25 个活动，图片为 16:9 横图。
/// 宽度自适应铺满容器；宽屏（折叠屏展开 / 阔屏）下图片高度增量按 0.7 系数收敛，
/// 图片与按钮（含按钮文字）最多放大到基准的 1.5 倍，标题字号保持与首页其他模块一致。
class HomeTopicActivitySection extends StatelessWidget {
  final List<HomeTopicActivityBlock> blocks;
  const HomeTopicActivitySection({super.key, required this.blocks});

  @override
  Widget build(BuildContext context) {
    if (blocks.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin, vertical: 8),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(AppRadius.md))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 标题行
          Row(
            children: [
              Image.asset(
                'assets/images/home/kingkong_member.png',
                width: 24,
                height: 24,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(color: Color(0xFFE53935), shape: BoxShape.circle),
                  child: const Icon(Icons.storefront, size: 10, color: Colors.white),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text('线下活动', style: AppTextStyles.headlineSmall),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  '(线下欢聚启新章，面对面享好礼)',
                  style: AppTextStyles.labelSmall.copyWith(color: const Color(0xFF999999), fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // 整体左右滑动列表 (每行约 2.25 个活动，16:9 横图)
          _buildHorizontalList(context, blocks),
        ],
      ),
    );
  }

  Widget _buildHorizontalList(BuildContext context, List<HomeTopicActivityBlock> blocks) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 容器内可用宽度 (减去两边 padding 24)
        final availableWidth = constraints.maxWidth - 24;
        const spacing = AppSpacing.sm; // 8.0
        // 每行大约 2.25 个活动，宽度加大 6；宽度自适应，高度由 metrics 按系数收敛
        final cardWidth = ((availableWidth - spacing * 1.25) / 2.25) + 6;
        final isWide = constraints.maxWidth >= DuoBreakpoints.medium || TwoPane.fits(context);
        final metrics = _TopicCardMetrics.resolve(cardWidth: cardWidth, textScaler: MediaQuery.textScalerOf(context), isWide: isWide);

        return SizedBox(
          height: metrics.listHeight,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            itemCount: blocks.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(right: index < blocks.length - 1 ? spacing : 0),
                child: _TopicCard(block: blocks[index], metrics: metrics),
              );
            },
          ),
        );
      },
    );
  }
}

/// 卡片尺寸基准与按卡片宽度派生的缩放假值，避免各子元素各自使用不一致的系数。
class _TopicCardMetrics {
  static const double baseCardWidth = 150;
  static const double minScale = 1;
  // 图片与按钮（含按钮文字）最大放大约 1.5 倍，与首页每月权益等模块的展开态放大比例一致，
  // 避免按钮随卡片宽度继续放大
  static const double maxScale = 1.5;
  static const double imageAspectRatio = 9 / 16;
  // 宽屏下高度增量系数（首页轮播 Banner 为 0.75，活动图在此基础略收紧到 0.7）
  static const double expandedScale = 0.7;
  static const double baseTitleFontSize = 11;
  static const double titleLineHeight = 1.2;
  static const int titleMaxLines = 2;
  static const double baseTitleGap = 6;
  static const double baseButtonWidth = 68;
  static const double baseButtonHeight = 22;
  static const double baseButtonFontSize = 10;
  static const double basePadding = 2;

  final double cardWidth;
  final double imageHeight;
  final double scale;
  final double titleFontSize;
  final double titleHeight;
  final double spacingBetween;
  final double buttonWidth;
  final double buttonHeight;
  final double buttonFontSize;
  final double paddingTop;
  final double paddingBottom;

  const _TopicCardMetrics({
    required this.cardWidth,
    required this.imageHeight,
    required this.scale,
    required this.titleFontSize,
    required this.titleHeight,
    required this.spacingBetween,
    required this.buttonWidth,
    required this.buttonHeight,
    required this.buttonFontSize,
    required this.paddingTop,
    required this.paddingBottom,
  });

  factory _TopicCardMetrics.resolve({required double cardWidth, required TextScaler textScaler, required bool isWide}) {
    final scale = (cardWidth / baseCardWidth).clamp(minScale, maxScale);
    // 标题字号固定为基准值，与首页其他模块保持一致；图片与按钮（含按钮文字）随卡片宽度放大
    const titleFontSize = baseTitleFontSize;
    // 标题高度按固定字号、行高与系统字体缩放计算，避免固定高度截断第二行
    final titleHeight = textScaler.scale(titleFontSize) * titleLineHeight * titleMaxLines + basePadding;
    final padding = basePadding * scale;
    final proportionalImageHeight = cardWidth * imageAspectRatio;
    const baseImageHeight = baseCardWidth * imageAspectRatio;
    // 宽屏下 16:9 图片按设计基准宽度换算出的高度增量只取 70%，避免图片被过度拉高
    final imageHeight = isWide ? baseImageHeight + (proportionalImageHeight - baseImageHeight) * expandedScale : proportionalImageHeight;

    return _TopicCardMetrics(
      cardWidth: cardWidth,
      imageHeight: imageHeight,
      scale: scale,
      titleFontSize: titleFontSize,
      titleHeight: titleHeight,
      spacingBetween: baseTitleGap * scale,
      buttonWidth: baseButtonWidth * scale,
      buttonHeight: baseButtonHeight * scale,
      buttonFontSize: baseButtonFontSize * scale,
      paddingTop: padding,
      paddingBottom: padding,
    );
  }

  double get listHeight => imageHeight + paddingTop + titleHeight + spacingBetween + buttonHeight + paddingBottom;
}

class _TopicCard extends StatelessWidget {
  final HomeTopicActivityBlock block;
  final _TopicCardMetrics metrics;

  const _TopicCard({required this.block, required this.metrics});

  @override
  Widget build(BuildContext context) {
    // memCache 单位是物理像素，需按设备像素比换算，否则高分屏上图片会被放大发糊
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: block.id.isEmpty ? null : () => context.push(RouteNames.activityDetail.replaceFirst(':id', block.id)),
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: metrics.cardWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 16:9 横图
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: metrics.cardWidth,
                  height: metrics.imageHeight,
                  child: (block.imageUrl != null && block.imageUrl!.isNotEmpty)
                      ? AppNetworkImage(
                          url: block.imageUrl!,
                          fit: BoxFit.cover,
                          width: metrics.cardWidth,
                          height: metrics.imageHeight,
                          memCacheWidth: (metrics.cardWidth * dpr).round(),
                          memCacheHeight: (metrics.imageHeight * dpr).round(),
                        )
                      : Container(width: metrics.cardWidth, height: metrics.imageHeight, color: AppColors.surfaceVariant),
                ),
              ),

              // 文字 + 按钮（图片与按钮尺寸随卡片放大，按钮文字随按钮放大，标题字号保持不变）
              Padding(
                padding: EdgeInsets.fromLTRB(2, metrics.paddingTop, 2, metrics.paddingBottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: metrics.titleHeight,
                      child: Text(
                        block.title,
                        style: TextStyle(
                          color: const Color(0xFF333333),
                          fontSize: metrics.titleFontSize,
                          fontWeight: FontWeight.w600,
                          height: _TopicCardMetrics.titleLineHeight,
                        ),
                        maxLines: _TopicCardMetrics.titleMaxLines,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(height: metrics.spacingBetween),
                    Center(
                      child: Container(
                        width: metrics.buttonWidth,
                        height: metrics.buttonHeight,
                        decoration: BoxDecoration(
                          color: block.isSignup ? Colors.white : const Color(0xFFCCCCCC),
                          border: block.isSignup ? Border.all(color: AppColors.serviceButtonRed, width: 1) : null,
                          borderRadius: BorderRadius.circular(metrics.buttonHeight / 2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          block.isSignup ? '立即报名' : '已结束',
                          style: TextStyle(
                            fontSize: metrics.buttonFontSize,
                            fontWeight: FontWeight.w500,
                            color: block.isSignup ? AppColors.serviceButtonRed : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
