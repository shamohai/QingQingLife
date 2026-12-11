import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_image.dart';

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
///
/// 有 [videoUrl] 时，头图区域显示静态占位图（[imageUrls] 第一张或 [heroAsset]），
/// 优先取 [videoPoster]（视频封面图，由详情页直接传入），未传时再回落
/// [imageUrls] 第一张或 [heroAsset]；
/// 正中央叠加播放按钮，点击后进入全屏播放（带进度条、倍速、音量、退出全屏）；
/// 无 [videoUrl] 时保持原有逻辑：多图轮播 / 单图 / [heroAsset]。
class ProjectDetailHeroImage extends StatefulWidget {
  final String heroAsset;
  final List<String> imageUrls;
  final String videoUrl;
  final String videoPoster;
  final double horizontalPadding;
  final double? aspectRatio;

  const ProjectDetailHeroImage({
    super.key,
    required this.heroAsset,
    this.imageUrls = const [],
    this.videoUrl = '',
    this.videoPoster = '',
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

  List<String> get _images {
    final imageUrls = widget.imageUrls.where((url) => url.trim().isNotEmpty).toList(growable: false);
    return imageUrls.isNotEmpty ? imageUrls : [widget.heroAsset];
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _images.length > 1 ? _images.length * 1000 : 0);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant ProjectDetailHeroImage oldWidget) {
    super.didUpdateWidget(oldWidget);
      final oldUrls = oldWidget.imageUrls;
      final newUrls = widget.imageUrls;
      final urlsChanged = oldUrls.length != newUrls.length || oldUrls.asMap().entries.any((e) => e.value != newUrls[e.key]);
      if (urlsChanged || oldWidget.heroAsset != widget.heroAsset) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(_images.length > 1 ? _images.length * 1000 : 0);
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startAutoplay();
    } else {
      _autoplayTimer?.cancel();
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

  /// 有视频时头图区域：静态占位图 + 正中央播放按钮，点击全屏播放。
  Widget _buildVideoCover(String fallbackImageUrl) {
    // 优先使用视频封面图（videoPoster），未传时回落 imageUrls 第一张 / heroAsset
    final poster = widget.videoPoster.trim();
    final coverUrl = poster.isNotEmpty ? poster : fallbackImageUrl;
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildImage(coverUrl),
        Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openFullscreen,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.54), shape: BoxShape.circle),
              child: const Icon(Icons.play_arrow, color: Colors.white, size: 40),
            ),
          ),
        ),
      ],
    );
  }

  void _openFullscreen() {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _FullscreenVideoPlayer(videoUrl: widget.videoUrl.trim())));
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final bool hasVideo = widget.videoUrl.trim().isNotEmpty;
    final Widget mediaWidget = hasVideo ? _buildVideoCover(images.first)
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
  static const _speedOptions = [0.75, 1.0, 1.25, 1.5, 2.0];

  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _failed = false;
  bool _showControls = false;
  Timer? _hideControlsTimer;
  int _speedIndex = 1;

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
      await controller.setPlaybackSpeed(1.0);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _initialized = true;
        _showControls = true;
      });
      _startHideControlsTimer();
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

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showControls = false);
    });
  }

  void _toggleControls() {
    final controller = _controller;
    if (!_initialized || controller == null) return;
    controller.value.isPlaying ? controller.pause() : controller.play();
    setState(() => _showControls = !_showControls);
    _showControls ? _startHideControlsTimer() : _hideControlsTimer?.cancel();
  }

  Future<void> _cycleSpeed() async {
    final controller = _controller;
    if (controller == null) return;
    _speedIndex = (_speedIndex + 1) % _speedOptions.length;
    await controller.setPlaybackSpeed(_speedOptions[_speedIndex]);
    if (mounted) setState(() {});
  }

  Future<void> _setVolume(double value) async {
    await _controller?.setVolume(value);
  }

  Future<void> _close() async {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    _controller?.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final value = controller?.value;
    final duration = value?.duration ?? const Duration();
    final position = value?.position ?? const Duration();
    final isPlaying = value?.isPlaying ?? false;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleControls,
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
            if (_initialized && _showControls && value != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildControlBar(controller: controller!, duration: duration, position: position, isPlaying: isPlaying),
              ),
          ],
        ),
      ),
    );
  }

  String _formatTime(Duration d) {
      String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return d.inHours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  Widget _buildControlBar({
    required VideoPlayerController controller,
    required Duration duration,
    required Duration position,
    required bool isPlaying,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, Color(0xCC000000)])),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: () => _setVolume(controller.value.volume < 0.5 ? 1.0 : 0.0),
                child: Icon(controller.value.volume > 0 ? Icons.volume_up : Icons.volume_off, color: Colors.white, size: 22),
              ),
              TextButton(
                onPressed: _cycleSpeed,
                child: Text('${_speedOptions[_speedIndex] == 1.0 ? "1.0" : _speedOptions[_speedIndex].toString().replaceAll(".0", "").replaceFirst(".", "")}x', style: const TextStyle(color: Colors.white, fontSize: 14)),
              ),
            ],
          ),
          SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  thumbColor: Colors.white,
                  activeTrackColor: Colors.white,
                  inactiveTrackColor: Colors.white24,
                ),
                child: Slider(
                            value: (duration.inMicroseconds > 0 ? position.inMicroseconds / duration.inMicroseconds : 0.0).clamp(0.0, 1.0),
                  onChanged: (v) => controller.seekTo(Duration(microseconds: (v * duration.inMicroseconds).round())),
                ),
                        ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => controller.value.isPlaying ? controller.pause() : controller.play(),
                    icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 32),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text('${_formatTime(position)} / ${_formatTime(duration)}', style: const TextStyle(color: Colors.white, fontSize: 13)),
                ],
              ),
              TextButton(
                onPressed: _close,
                child: const Text('退出全屏', style: TextStyle(color: Colors.white, fontSize: 13, decoration: TextDecoration.underline)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
