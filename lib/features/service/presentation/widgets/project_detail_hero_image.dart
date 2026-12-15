import 'dart:async';

import 'package:better_player/better_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/logging/app_logger.dart';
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
/// 有 [videoUrl] 时，头图区域显示静态封面（优先 [videoPoster]，未传时回落
/// [imageUrls] 第一张或 [heroAsset]），正中央叠加播放按钮；
/// 点击后创建 better_player 播放器并直接进入全屏播放
/// （进度条带缓冲指示、快进/快退、音量、倍速、退出全屏均由
/// better_player 控制栏提供），退出全屏后恢复为封面 + 播放按钮状态。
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

  /// 有视频时头图区域：静态封面 + 正中央播放按钮，点击全屏播放。
  Widget _buildVideoCover(String fallbackImageUrl) {
    // 优先使用视频封面图（videoPoster），未传时回落 imageUrls 第一张 / heroAsset
    final poster = widget.videoPoster.trim();
    final coverUrl = poster.isNotEmpty ? poster : fallbackImageUrl;
    return _HeroVideoPlayer(videoUrl: widget.videoUrl.trim(), coverUrl: coverUrl);
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final bool hasVideo = widget.videoUrl.trim().isNotEmpty;
    final Widget mediaWidget = hasVideo
        ? _buildVideoCover(images.first)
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

/// 视频头图：静态封面 + 正中央播放按钮。
///
/// 首次点击播放按钮时惰性创建 [BetterPlayerController] 并立即进入全屏播放
/// （fullScreenByDefault）；退出全屏（hideFullscreen 事件）后销毁播放器，
/// 恢复为封面 + 播放按钮状态，与旧版交互保持一致。
///
/// 移动端加载看门狗：原生播放器（ExoPlayer/AVPlayer）对网络视频需异步
/// prepare，若 [kLoadTimeout] 内未收到 initialized 事件，则视为加载失败，
/// 停止无限转圈并展示可重试的失败态；web 端已验证正常，不启用看门狗。
class _HeroVideoPlayer extends StatefulWidget {
  const _HeroVideoPlayer({required this.videoUrl, required this.coverUrl});

  final String videoUrl;
  final String coverUrl;

  @override
  State<_HeroVideoPlayer> createState() => _HeroVideoPlayerState();
}

class _HeroVideoPlayerState extends State<_HeroVideoPlayer> {
  static const _fallbackAspect = 412 / 180;
  static const _loadTimeout = Duration(seconds: 15);

  BetterPlayerController? _controller;
  Timer? _loadWatchdog;
  bool _loadFailed = false;

  @override
  void didUpdateWidget(covariant _HeroVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 视频地址或封面变化时重置播放器，重新回到封面态
    if (oldWidget.videoUrl != widget.videoUrl || oldWidget.coverUrl != widget.coverUrl) {
      _disposePlayer();
    }
  }

  void _disposePlayer() {
    _loadWatchdog?.cancel();
    _loadWatchdog = null;
    _controller?.dispose();
    _controller = null;
    _loadFailed = false;
  }

  @override
  void dispose() {
    _disposePlayer();
    super.dispose();
  }

  void _openFullscreen() {
    final controller = _controller;
    if (controller != null) return;

    // 取头图区域当前实际宽高比，内联帧与布局一致，避免溢出/留黑边
    final renderObject = context.findRenderObject();
    final Size boxSize = renderObject is RenderBox ? renderObject.size : Size.zero;
    final aspect = boxSize.height > 0 ? boxSize.width / boxSize.height : _fallbackAspect;

    final created = BetterPlayerController(
      PlayerConfiguration(
        autoPlay: true,
        fullScreenByDefault: true,
        looping: true,
        aspectRatio: aspect,
        fit: BoxFit.cover,
        autoDetectFullscreenDeviceOrientation: true,
        autoDetectFullscreenAspectRatio: true,
        deviceOrientationsAfterFullScreen: const [DeviceOrientation.portraitUp],
        errorBuilder: (context, message) => _buildLoadError(message),
        eventListener: _onPlayerEvent,
        controlsConfiguration: const PlayerControlsConfiguration(
          enablePip: false,
          enableSubtitles: false,
          enableQualities: false,
          enableAudioTracks: false,
          enableSkips: true,
          enableMute: true,
          enableOverflowMenu: true,
          enablePlaybackSpeed: true,
          playbackSpeeds: [0.75, 1.0, 1.25, 1.5, 2.0],
        ),
      ),

      betterPlayerDataSource: PlayerDataSource.network(
        Uri.parse(widget.videoUrl).toString(),
        useAsmsTracks: false,
        useAsmsAudioTracks: false,
        useAsmsSubtitles: false,
      ),
    );
    // 移动端网络视频需异步 prepare，加看门狗避免无限转圈；web 已验证正常，跳过
    if (!kIsWeb) {
      _loadWatchdog?.cancel();
      _loadWatchdog = Timer(_loadTimeout, _onLoadTimeout);
    }

    setState(() => _controller = created);
  }

  void _onLoadTimeout() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    // 仍处于未初始化态（duration 为 0）则判定加载失败，销毁并展示可重试态
    if (controller.videoPlayerValue?.initialized ?? false) return;
    AppLogger.warning('视频加载超时（${_loadTimeout.inSeconds}s 未就绪），重置为失败态', module: 'project_detail_video', error: 'load_timeout');
    _disposePlayer();
    setState(() => _loadFailed = true);
  }

  void _onPlayerEvent(PlayerEvent event) {
    switch (event.betterPlayerEventType) {
      case PlayerEventType.initialized:
        // 原生播放器就绪：取消看门狗
        _loadWatchdog?.cancel();
        _loadWatchdog = null;
        AppLogger.debug('视频加载成功 initialized, url=${widget.videoUrl}', module: 'project_detail_video');
        break;
      case PlayerEventType.exception:
        // 加载/播放异常：记录日志并进入失败态，停止无限转圈
        final msg = event.parameters?['exception'] as String? ?? '';
        AppLogger.error('视频加载异常: $msg', module: 'project_detail_video', error: msg);
        if (!mounted) return;
        _loadWatchdog?.cancel();
        _loadWatchdog = null;
        _disposePlayer();
        setState(() => _loadFailed = true);
        break;
      case PlayerEventType.bufferingStart:
        AppLogger.debug('视频 bufferingStart, url=${widget.videoUrl}', module: 'project_detail_video');
        break;
      case PlayerEventType.setupDataSource:
        AppLogger.debug('视频 setupDataSource, url=${widget.videoUrl}', module: 'project_detail_video');
        break;
      case PlayerEventType.hideFullscreen:
        // 退出全屏：销毁内联播放器，恢复封面 + 播放按钮状态
        if (!mounted || _controller == null) break;
        // 不在事件回调里手动 dispose 引擎：此时 better_player 的全屏路由 pop
        // 正在重建，同步 dispose 会让 PlayerEngineView 访问已销毁引擎而崩溃。
        // 只置空引用，让 build 切回封面后 BetterPlayer 从树移除时，由其
        // autoDispose 安全地销毁引擎。
        _loadWatchdog?.cancel();
        _loadWatchdog = null;
        setState(() => _controller = null);
        break;
      default:
        break;
    }
  }

  /// 全屏内加载失败时的兜底界面（由 errorBuilder 调用）：提示 + 重试。
  Widget _buildLoadError(String? message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 36),
          const SizedBox(height: AppSpacing.sm),
          const Text('视频加载失败', style: TextStyle(color: Colors.white, fontSize: 14)),
          const SizedBox(height: AppSpacing.md),
          GestureDetector(
            onTap: _retryLoad,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.54), borderRadius: BorderRadius.circular(AppRadius.md)),
              child: const Text('点击重试', style: TextStyle(color: Colors.white, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  /// 重试：清理失败态后重新走全屏创建流程（_openFullscreen 内部会重建 controller）。
  void _retryLoad() {
    _loadWatchdog?.cancel();
    _loadWatchdog = null;
    _controller?.dispose();
    _controller = null;
    _loadFailed = false;
    _openFullscreen();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller != null) {
      return BetterPlayer(controller: controller);
    }
    return _buildCover();
  }

  /// 封面层：静态图 + 正中央播放按钮，点击进入全屏播放；
  /// 加载失败后中央按钮变为"加载失败 + 点击重试"。
  Widget _buildCover() {
    final coverUrl = widget.coverUrl;
    Widget centerAction;
    if (_loadFailed) {
      centerAction = GestureDetector(
        onTap: _retryLoad,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.54), shape: BoxShape.circle),
              child: const Icon(Icons.error_outline, color: Colors.white, size: 32),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text('视频加载失败，点击重试', style: TextStyle(color: Colors.white, fontSize: 12, height: 1.2)),
          ],
        ),
      );
    } else {
      centerAction = GestureDetector(
        onTap: _openFullscreen,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.54), shape: BoxShape.circle),
          child: const Icon(Icons.play_arrow, color: Colors.white, size: 40),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        if (coverUrl.isEmpty)
          Image.asset('assets/images/service/service_project_hero.png', width: double.infinity, fit: BoxFit.cover)
        else if (coverUrl.startsWith('http'))
          AppNetworkImage(url: coverUrl, width: double.infinity, fit: BoxFit.cover)
        else
          Image.asset(coverUrl, width: double.infinity, fit: BoxFit.cover),
        Center(child: centerAction),
      ],
    );
  }
}
