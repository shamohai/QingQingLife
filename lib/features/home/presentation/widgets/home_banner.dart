import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iphone_duo/iphone_duo.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/startup/startup_video_provider.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_image.dart';
import '../../data/models/carousel_model.dart';

/// 首页轮播 Banner（支持自动定时滑动，兼容网络图/本地资源图，自定义指示条样式）
///
/// 点击轮播图时根据 JumpType 执行对应导航行为。
/// 设计稿：414x220，圆角 14px，带指示点与自动播放
class HomeBanner extends ConsumerStatefulWidget {
  final List<CarouselBanner> banners;
  final Duration autoPlayInterval;

  const HomeBanner({super.key, required this.banners, this.autoPlayInterval = const Duration(seconds: 3)});

  @override
  ConsumerState<HomeBanner> createState() => _HomeBannerState();
}

class _HomeBannerState extends ConsumerState<HomeBanner> {
  final GlobalKey _bannerBoxKey = GlobalKey();
  late PageController _controller;
  int _currentPage = 0;
  Timer? _timer;
  bool _isInteracting = false;

  List<CarouselBanner> get _banners => widget.banners;

  @override
  void initState() {
    super.initState();
    final count = _banners.length;
    _controller = PageController(initialPage: count > 1 ? count * 1000 : 0);
    _startAutoPlay();
    _reportBannerRect();
  }

  @override
  void didUpdateWidget(HomeBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners != widget.banners) {
      final count = _banners.length;
      _currentPage = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) {
          _controller.jumpToPage(count > 1 ? count * 1000 : 0);
        }
      });
      _startAutoPlay();
    }
    _reportBannerRect();
  }

  /// 向开屏视频 Provider 上报轮播图在屏幕上的真实 Rect 坐标（供开屏末帧精准收缩定位）
  void _reportBannerRect() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // 测量可见轮播图本体（不含外层左右留白 Padding）
      final renderBox = _bannerBoxKey.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox != null && renderBox.hasSize) {
        final position = renderBox.localToGlobal(Offset.zero);
        final size = renderBox.size;
        final rect = Rect.fromLTWH(position.dx, position.dy, size.width, size.height);
        ref.read(startupVideoProvider.notifier).updateBannerRect(rect);
      }
    });
  }

  void _startAutoPlay() {
    _timer?.cancel();
    if (_banners.length <= 1 || _isInteracting) return;
    _timer = Timer.periodic(widget.autoPlayInterval, (timer) {
      if (!mounted) return;
      if (!_controller.hasClients || _banners.isEmpty) return;
      if (_controller.position.isScrollingNotifier.value) return;
      final nextPage = (_controller.page ?? _controller.initialPage.toDouble()).round() + 1;
      _controller.animateToPage(nextPage, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _handleTap(int index) {
    if (index < 0 || index >= _banners.length) return;
    final banner = _banners[index];
    switch (banner.jumpType) {
      case JumpType.productDetail:
        if (banner.postData.isNotEmpty) {
          context.push(RouteNames.productDetail.replaceFirst(':id', banner.postData));
        }
        break;
      case JumpType.creditMall:
        context.push(RouteNames.pointsMall);
        break;
      case JumpType.cart:
        context.push(RouteNames.cart);
        break;
      case JumpType.orderList:
        context.push(RouteNames.orders);
        break;
      case JumpType.webView:
      case JumpType.productList:
      case JumpType.minProgram:
      case JumpType.programPage:
      case JumpType.zjProgramPage:
        if (banner.viewUrl.isNotEmpty) {
          final uri = Uri.tryParse(banner.viewUrl);
          if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
        }
        break;
      case JumpType.none:
      default:
        break;
    }
  }

  /// 展开态高度：按设计稿 414:220 比例换算后的增量取 60%，避免轮播图过高挤占下方内容。
  double _bannerHeightFor(double screenWidth) {
    const baseHeight = 220.0;
    const expandedScale = 0.75;
    final contentWidth = screenWidth - AppSpacing.compactPageMargin * 2;
    final proportionalHeight = contentWidth * baseHeight / 414;
    return baseHeight + (proportionalHeight - baseHeight) * expandedScale;
  }

  Widget _buildImage(CarouselBanner banner) {
    final url = banner.imageUrl;
    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        fit: BoxFit.fill,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Colors.grey[200],
          child: const Center(child: Icon(Icons.image_not_supported, color: Colors.grey)),
        ),
      );
    }
    return AppNetworkImage(url: url, fit: BoxFit.fill, width: double.infinity, height: double.infinity);
  }

  @override
  Widget build(BuildContext context) {
    final banners = _banners;
    if (banners.isEmpty) return const SizedBox.shrink();

    final isSingle = banners.length <= 1;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= DuoBreakpoints.medium || TwoPane.fits(context);
    final bannerHeight = isWide ? _bannerHeightFor(screenWidth) : 220.0;

    return Padding(
      padding: AppSpacing.pageHorizontal,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: SizedBox(
          key: _bannerBoxKey,
          height: bannerHeight,
          width: double.infinity,
          child: Stack(
            children: [
              // PageView 轮播图（带点击手势）
              Listener(
                onPointerDown: isSingle
                    ? null
                    : (_) {
                        _isInteracting = true;
                        _timer?.cancel();
                      },
                onPointerUp: isSingle
                    ? null
                    : (_) {
                        _isInteracting = false;
                        _startAutoPlay();
                      },
                onPointerCancel: isSingle
                    ? null
                    : (_) {
                        _isInteracting = false;
                        _startAutoPlay();
                      },
                child: PageView.builder(
                  controller: _controller,
                  physics: isSingle ? const NeverScrollableScrollPhysics() : null,
                  itemCount: isSingle ? 1 : null,
                  onPageChanged: (i) {
                    if (banners.length < 2) return;
                    setState(() => _currentPage = i % banners.length);
                    _startAutoPlay();
                  },
                  itemBuilder: (context, index) {
                    final actualIndex = isSingle ? 0 : (index % banners.length);
                    final banner = banners[actualIndex];
                    return GestureDetector(onTap: () => _handleTap(actualIndex), child: _buildImage(banner));
                  },
                ),
              ),

              // 指示条
              if (!isSingle)
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(banners.length, (index) {
                        final bool isActive = _currentPage == index;
                        return Container(
                          width: 30,
                          height: 3,
                          margin: EdgeInsets.zero,
                          decoration: BoxDecoration(
                            color: isActive ? AppColors.serviceProjectBlue : Colors.white.withAlpha(200),
                            borderRadius: BorderRadius.zero,
                          ),
                        );
                      }),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
