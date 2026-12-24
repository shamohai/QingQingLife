import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import 'package:qingqinglife/app/theme/app_colors.dart';
import 'package:qingqinglife/app/theme/app_spacing.dart';
import 'package:qingqinglife/app/theme/app_radius.dart';
import 'package:qingqinglife/app/theme/app_text_styles.dart';
import 'package:qingqinglife/core/utils/activity_opener.dart';
import 'package:qingqinglife/core/widgets/app_image.dart';
import 'package:qingqinglife/features/product/domain/repositories/product_repository.dart';

/// 首页线上活动模块：固定两列，宽度自适应，普通手机按图片原始比例展示高度，
/// 宽屏（折叠屏展开 / 阔屏）下高度增量按系数收敛，避免活动图被过度拉高。
class HomeActivitySection extends StatelessWidget {
  final List<HomeActivityBlock> blocks;
  const HomeActivitySection({super.key, required this.blocks});

  /// 设计稿屏宽与卡片内边距，用于换算普通手机上的卡片基准宽度（414dp 屏宽：单列 370，两列各 181）。
  static const double _designScreenWidth = 414;
  static const double _contentPadding = 12;
  static const double _designGridWidth = _designScreenWidth - AppSpacing.compactPageMargin * 2 - _contentPadding * 2;
  static const double _designColumnWidth = (_designGridWidth - AppSpacing.sm) / 2;

  /// 宽屏下高度增量系数（首页轮播 Banner 为 0.75，活动图在此基础略收紧到 0.7）。
  static const double _expandedScale = 0.7;

  @override
  Widget build(BuildContext context) {
    if (blocks.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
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
                  child: const Icon(Icons.language, size: 10, color: Colors.white),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text('线上活动', style: AppTextStyles.headlineSmall),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  '(足不出户逛好店，惊喜福利线上见)',
                  style: AppTextStyles.labelSmall.copyWith(color: const Color(0xFF999999), fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _buildGrid(context, blocks),
        ],
      ),
    );
  }

  Widget _buildGrid(BuildContext context, List<HomeActivityBlock> blocks) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= DuoBreakpoints.medium || TwoPane.fits(context);
        if (blocks.length == 1) {
          return _ActivityCard(block: blocks.first, width: constraints.maxWidth, baseWidth: _designGridWidth, isWide: isWide);
        }
        // 宽度自适应铺满容器；宽屏下由卡片内部按系数收敛高度
        final itemWidth = (constraints.maxWidth - AppSpacing.sm) / 2;
        final visibleBlocks = blocks.take(2).toList();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < visibleBlocks.length; index++) ...[
              if (index > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ActivityCard(block: visibleBlocks[index], width: itemWidth, baseWidth: _designColumnWidth, isWide: isWide),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ActivityCard extends ConsumerStatefulWidget {
  final HomeActivityBlock block;
  final double width;

  /// 普通手机基准宽度，用于宽屏下换算收敛后的高度。
  final double baseWidth;
  final bool isWide;

  const _ActivityCard({required this.block, required this.width, required this.baseWidth, required this.isWide});

  @override
  ConsumerState<_ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends ConsumerState<_ActivityCard> {
  static final Map<String, double> _resolvedAspectRatios = <String, double>{};

  late final PageController _pageController;
  int _currentIndex = 0;
  Timer? _timer;
  bool _isInteracting = false;
  bool _isOpeningActivity = false;

  List<String> get _images {
    if (widget.block.imageUrls != null && widget.block.imageUrls!.isNotEmpty) {
      return widget.block.imageUrls!;
    }
    if (widget.block.imageUrl != null && widget.block.imageUrl!.isNotEmpty) {
      return [widget.block.imageUrl!];
    }
    return [];
  }

  @override
  void initState() {
    super.initState();
    final images = _images;
    _pageController = PageController(initialPage: images.length > 1 ? images.length * 1000 : 0);
    if (images.length > 1) {
      _startAutoPlay();
    }
  }

  void _startAutoPlay() {
    _timer?.cancel();
    if (_images.length <= 1 || _isInteracting) return;
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) return;
      if (!_pageController.hasClients || _images.isEmpty) return;
      if (_pageController.position.isScrollingNotifier.value) return;
      final nextPage = (_pageController.page ?? _pageController.initialPage.toDouble()).round() + 1;
      _pageController.animateToPage(nextPage, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final imageUrl = images.isNotEmpty ? images.first : null;
    if (imageUrl != null) _resolveImageAspectRatio(imageUrl);
    final aspectRatio = imageUrl == null ? 1.0 : (_resolvedAspectRatios[imageUrl] ?? 1.0);
    final proportionalHeight = widget.width / aspectRatio;
    final baseHeight = widget.baseWidth / aspectRatio;
    // 宽屏下按设计基准宽度换算出的高度增量只取 70%，避免活动图随宽度被过度拉高
    final height = widget.isWide ? baseHeight + (proportionalHeight - baseHeight) * HomeActivitySection._expandedScale : proportionalHeight;
    final isTall = height > 200;
    final isFullWidth = widget.width > 250;

    return InkWell(
      onTap: () => _openActivity(context),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: SizedBox(
          width: widget.width,
          height: height,
          child: Stack(
            children: [
              // 按图片固有宽高比布局，避免固定高度裁切活动图。
              SizedBox(
                width: widget.width,
                height: height,
                child: images.isEmpty
                    ? Container(color: AppColors.surfaceVariant, width: widget.width, height: height)
                    : images.length == 1
                    ? AppNetworkImage(url: images.first, fit: BoxFit.fill, width: widget.width, height: height)
                    : Listener(
                        onPointerDown: (_) {
                          _isInteracting = true;
                          _timer?.cancel();
                        },
                        onPointerUp: (_) {
                          _isInteracting = false;
                          _startAutoPlay();
                        },
                        onPointerCancel: (_) {
                          _isInteracting = false;
                          _startAutoPlay();
                        },
                        child: PageView.builder(
                          controller: _pageController,
                          onPageChanged: (index) {
                            if (images.length < 2) return;
                            setState(() {
                              _currentIndex = index % images.length;
                            });
                            _startAutoPlay();
                          },
                          itemBuilder: (context, index) {
                            return AppNetworkImage(url: images[index % images.length], fit: BoxFit.fill, width: widget.width, height: height);
                          },
                        ),
                      ),
              ),
              // 自定义指示器：右上角，图片数量 > 1 时显示
              if (images.length > 1)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(images.length, (index) {
                      final isSelected = index == _currentIndex;
                      return Container(
                        width: 8,
                        height: 4,
                        margin: const EdgeInsets.only(left: 2),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.serviceProjectBlue : Colors.white,
                          borderRadius: BorderRadius.zero, // 直角 (0dp 圆角)
                        ),
                      );
                    }),
                  ),
                ),
              // 底部内容
              Positioned(
                bottom: isTall ? 16 : 10,
                left: isTall ? 14 : (isFullWidth ? 12 : 8),
                right: isTall ? 14 : (isFullWidth ? 12 : 8),
                child: isTall
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.block.title,
                            style: TextStyle(color: const Color(0xFFFFFFFF), fontSize: isFullWidth ? 13 : 11, fontWeight: FontWeight.w500),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          // const SizedBox(height: 10),
                          // // "立即参与" 按钮样式 (71x24, 圆角 67, 白色背景, 文字 #213775 11sp)
                          // Container(
                          //   width: 71,
                          //   height: 24,
                          //   decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(67)),
                          //   child: const Center(
                          //     child: Text(
                          //       '立即参与',
                          //       style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.primary),
                          //     ),
                          //   ),
                          // ),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              widget.block.title,
                              style: TextStyle(color: const Color(0xFFFFFFFF), fontSize: isFullWidth ? 12 : 9, fontWeight: FontWeight.w500, height: 1.2),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // const SizedBox(width: 8),
                          // // 右侧按钮
                          // Container(
                          //   width: isFullWidth ? 71 : 24,
                          //   height: 24,
                          //   decoration: BoxDecoration(
                          //     color: Colors.white,
                          //     borderRadius: isFullWidth ? BorderRadius.circular(67) : null,
                          //     shape: isFullWidth ? BoxShape.rectangle : BoxShape.circle,
                          //   ),
                          //   child: Center(
                          //     child: isFullWidth
                          //         ? const Text(
                          //             '立即参与',
                          //             style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.primary),
                          //           )
                          //         : const Icon(Icons.chevron_right, size: 18, color: AppColors.primary),
                          //   ),
                          // ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _resolveImageAspectRatio(String url) {
    if (_resolvedAspectRatios.containsKey(url)) return;

    final ImageProvider imageProvider = appImageProvider(url);
    final stream = imageProvider.resolve(const ImageConfiguration());
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (imageInfo, synchronousCall) {
        final image = imageInfo.image;
        if (image.height > 0) {
          _resolvedAspectRatios[url] = image.width / image.height;
          if (mounted) setState(() {});
        }
        stream.removeListener(listener);
        imageInfo.dispose();
      },
      onError: (error, stackTrace) {
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
  }

  Future<void> _openActivity(BuildContext context) async {
    if (_isOpeningActivity) return;
    setState(() => _isOpeningActivity = true);
    try {
      // 登录校验由受保护路由 /activity/webview 统一处理
      await ActivityOpener.open(context: context, actionUrl: widget.block.actionUrl ?? '', activityId: widget.block.id);
    } finally {
      if (mounted) setState(() => _isOpeningActivity = false);
    }
  }
}
