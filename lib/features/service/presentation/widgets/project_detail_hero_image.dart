import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_image.dart';
import 'project_detail_video_fullscreen_stub.dart' if (dart.library.js_interop) 'project_detail_video_fullscreen_web.dart' as video_fullscreen;

import 'package:iphone_duo/iphone_duo.dart';

/// 预约项目详情 — Hero 主图区域
///
/// 支持本地 asset 和网络 URL 两种来源：
/// - 以 http 开头的 [heroAsset] 视为网络图片，使用 AppNetworkImage
/// - 否则视为本地 asset，使用 Image.asset
/// - 空字符串时显示占位图
///
/// 尺寸固定 height=242（marginTop 13 + 图片 180 + 底部 padding 49），
/// 图片宽全屏减去左右各 14dp，高 180dp，cover 填充。
class ProjectDetailHeroImage extends StatefulWidget {
  final String heroAsset;
  final List<String> imageUrls;
  final String videoUrl;
  final double horizontalPadding;
  final double? aspectRatio;

  const ProjectDetailHeroImage({
    super.key,
    required this.heroAsset,
    this.imageUrls = const [],
    this.videoUrl = '',
    this.horizontalPadding = AppSpacing.compactPageMargin,
    this.aspectRatio,
  });

  @override
  State<ProjectDetailHeroImage> createState() => _ProjectDetailHeroImageState();
}

class _ProjectDetailHeroImageState extends State<ProjectDetailHeroImage> with WidgetsBindingObserver {
  static const _autoplayInterval = Duration(seconds: 3);
  static const _transitionDuration = Duration(milliseconds: 400);

  late final PageController _pageController;
  Timer? _autoplayTimer;
  bool _isInteracting = false;
  VideoPlayerController? _videoController;
  VoidCallback? _detachWebVideoFullscreen;
  bool _videoInitialized = false;
  bool _videoFailed = false;

  List<String> get _images {
    final imageUrls = widget.imageUrls.where((url) => url.trim().isNotEmpty).toList(growable: false);
    return imageUrls.isNotEmpty ? imageUrls : [widget.heroAsset];
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _images.length > 1 ? _images.length * 1000 : 0);
    WidgetsBinding.instance.addObserver(this);
    _updateVideo();
    _startAutoplay();
  }

  @override
  void didUpdateWidget(covariant ProjectDetailHeroImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _updateVideo();
    }
    if (!listEquals(oldWidget.imageUrls, widget.imageUrls) || oldWidget.heroAsset != widget.heroAsset) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(_images.length > 1 ? _images.length * 1000 : 0);
        }
      });
      _startAutoplay();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startAutoplay();
      if (_videoInitialized) {
        _videoController?.play();
      }
    } else {
      _autoplayTimer?.cancel();
      _videoController?.pause();
    }
  }

  Future<void> _updateVideo() async {
    _detachWebVideoFullscreen?.call();
    _detachWebVideoFullscreen = null;
    final oldController = _videoController;
    _videoController = null;
    _videoInitialized = false;
    _videoFailed = false;
    await oldController?.dispose();

    final videoUrl = widget.videoUrl.trim();
    if (!mounted || videoUrl.isEmpty) {
      if (mounted) setState(() {});
      _startAutoplay();
      return;
    }
    if (!videoUrl.startsWith('http')) {
      if (mounted) setState(() => _videoFailed = true);
      return;
    }

    final controller = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
    _videoController = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      if (!mounted || _videoController != controller) {
        await controller.dispose();
        return;
      }
      setState(() => _videoInitialized = true);
      if (kIsWeb) {
        _detachWebVideoFullscreen = video_fullscreen.bindWebVideoFullscreen(videoUrl);
      }
      await controller.play();
    } catch (_) {
      await controller.dispose();
      if (!mounted || _videoController != controller) return;
      _videoController = null;
      setState(() => _videoFailed = true);
    }
  }

  void _startAutoplay() {
    _autoplayTimer?.cancel();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (widget.videoUrl.trim().isNotEmpty || _images.length < 2 || _isInteracting || (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    _autoplayTimer = Timer.periodic(_autoplayInterval, (_) {
      if (!mounted || !_pageController.hasClients || !TickerMode.valuesOf(context).enabled || _pageController.position.isScrollingNotifier.value) {
        return;
      }
      final nextPage = (_pageController.page ?? _pageController.initialPage.toDouble()).round() + 1;
      _pageController.animateToPage(nextPage, duration: _transitionDuration, curve: Curves.easeInOut);
    });
  }

  void _endInteraction() {
    _isInteracting = false;
    _startAutoplay();
  }

  @override
  void dispose() {
    _autoplayTimer?.cancel();
    _detachWebVideoFullscreen?.call();
    _videoController?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  Widget _buildImage(String imageUrl) {
    if (imageUrl.isEmpty) {
      return Image.asset('assets/images/service/service_project_hero.png', width: double.infinity, fit: BoxFit.cover);
    }
    if (imageUrl.startsWith('http')) {
      return AppNetworkImage(url: imageUrl, width: double.infinity, fit: BoxFit.cover);
    }
    return Image.asset(imageUrl, width: double.infinity, fit: BoxFit.cover);
  }

  Widget _buildVideo(String fallbackImageUrl) {
    if (!_videoInitialized || _videoController == null) {
      return _videoFailed ? _buildImage(fallbackImageUrl) : const ColoredBox(color: Colors.black);
    }
    final controller = _videoController!;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openFullscreen(controller),
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(width: controller.value.size.width, height: controller.value.size.height, child: VideoPlayer(controller)),
      ),
    );
  }

  Future<void> _openFullscreen(VideoPlayerController inlineController) async {
    inlineController.pause();
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _FullscreenVideoPlayer(videoUrl: widget.videoUrl.trim())));
    if (mounted && _videoController == inlineController) {
      await inlineController.setLooping(true);
      await inlineController.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final bool hasVideo = widget.videoUrl.trim().isNotEmpty;
    final Widget mediaWidget = hasVideo
        ? _buildVideo(images.first)
        : images.length < 2
        ? _buildImage(images.first)
        : Listener(
            onPointerDown: (_) {
              _isInteracting = true;
              _autoplayTimer?.cancel();
            },
            onPointerUp: (_) => _endInteraction(),
            onPointerCancel: (_) => _endInteraction(),
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (_) => _startAutoplay(),
              itemBuilder: (context, index) => _buildImage(images[index % images.length]),
            ),
          );

    // iPhone Duo 展开时：按设计比例换算的高度只取 60% 增量，避免主图过高挤占下方内容（与首页轮播图一致）
    final aspectRatio = widget.aspectRatio;
    Widget sized;
    if (aspectRatio == null) {
      sized = mediaWidget;
    } else if (TwoPane.fits(context)) {
      // 使用 LayoutBuilder 取真实可用宽度（已扣除竖栏让位），而不是屏幕宽度
      sized = LayoutBuilder(
        builder: (context, constraints) {
          const expandedScale = 0.6;
          const designHeight = 180.0;
          final contentWidth = constraints.maxWidth;
          final proportionalHeight = contentWidth * designHeight / 412;
          final height = designHeight + (proportionalHeight - designHeight) * expandedScale;
          return SizedBox(height: height, width: double.infinity, child: mediaWidget);
        },
      );
    } else {
      sized = AspectRatio(aspectRatio: aspectRatio, child: mediaWidget);
    }

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
        child: ClipRRect(borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)), child: sized),
      ),
    );
  }
}

class _FullscreenVideoPlayer extends StatefulWidget {
  final String videoUrl;

  const _FullscreenVideoPlayer({required this.videoUrl});

  @override
  State<_FullscreenVideoPlayer> createState() => _FullscreenVideoPlayerState();
}

class _FullscreenVideoPlayerState extends State<_FullscreenVideoPlayer> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight, DeviceOrientation.portraitUp]);
    _initialize();
  }

  Future<void> _initialize() async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(1);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _initialized = true);
      await controller.play();
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _controller = null;
        _failed = true;
      });
    }
  }

  Future<void> _close() async {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _controller?.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_initialized && controller != null) {
            controller.value.isPlaying ? controller.pause() : controller.play();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_initialized && controller != null)
              Center(
                child: AspectRatio(aspectRatio: controller.value.aspectRatio, child: VideoPlayer(controller)),
              )
            else
              Center(
                child: _failed ? const Text('视频加载失败', style: TextStyle(color: Colors.white)) : const CircularProgressIndicator(color: Colors.white),
              ),
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  onPressed: _close,
                  icon: const Icon(Icons.close, color: Colors.white, size: 28),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
