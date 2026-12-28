import 'dart:async';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show DeviceOrientation, SystemChrome, SystemUiMode;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:video_player/video_player.dart';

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
/// 点击后创建 video_player + chewie 播放器并直接进入全屏播放
/// （进度条带缓冲指示、快进/快退、音量、倍速、退出全屏均由
/// chewie 控制栏提供），退出全屏后恢复为封面 + 播放按钮状态。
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
      // 限制解码尺寸：显示区仅约 412×180，3 倍屏 1200 宽足够，
      // 避免超大原图（如 17009×8505）按原尺寸解码耗尽内存导致闪退。
      return AppNetworkImage(url: imageUrl, width: double.infinity, fit: BoxFit.cover, memCacheWidth: 1200);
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

/// 视频头图：静态封面 + 正中央播放按钮，整块区域可点击。
///
/// 点击后 push 一个全屏路由 [_FullscreenVideoPage]，在其中创建
/// video_player + chewie 播放器；pop 路由（退出全屏）时由该路由自行销毁
/// 播放器，回到封面 + 播放按钮状态，与旧版交互保持一致。
class _HeroVideoPlayer extends StatelessWidget {
  const _HeroVideoPlayer({required this.videoUrl, required this.coverUrl});

  final String videoUrl;
  final String coverUrl;

  void _openFullscreen(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _FullscreenVideoPage(videoUrl: videoUrl),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openFullscreen(context),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (coverUrl.isEmpty)
            Image.asset('assets/images/service/service_project_hero.png', width: double.infinity, fit: BoxFit.cover)
          else if (coverUrl.startsWith('http'))
            AppNetworkImage(url: coverUrl, width: double.infinity, fit: BoxFit.cover, memCacheWidth: 1200)
          else
            Image.asset(coverUrl, width: double.infinity, fit: BoxFit.cover),
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.54), shape: BoxShape.circle),
              child: const Icon(Icons.play_arrow, color: Colors.white, size: 40),
            ),
          ),
        ],
      ),
    );
  }
}

/// 全屏视频播放页。
///
/// 用 video_player 负责解码、chewie 负责控制栏（播放/暂停、拖动进度、
/// 快进/快退、倍速、退出全屏）。控制栏的显示/隐藏由 chewie 默认手势处理：
/// 点击画面切换显隐，并在 [hideControlsTimer] 后自动隐藏。
///
/// 进入全屏时按视频原始宽高比自动选择横屏或竖屏（web 端跳过系统旋转）；
/// 退出时按 iphone_duo 的 [DuoDesignSize.orientationsFor] 恢复当前设备允许的方向
/// （手机竖屏，平板与展开的 Duo 四向可转），不再写死竖屏，避免锁住展开的 Duo。
/// 页面用 [NoVerticalBar] 包裹，显示期间保持顶部状态栏与横向栏，按手机布局。
///
/// 播放器在该路由内创建、由该路由 dispose，避免在上层 widget 的事件回调中
/// 同步销毁引擎导致的时序崩溃。移动端加载超时走失败态并可重试，web 端
/// 已验证正常，不启用加载看门狗。
class _FullscreenVideoPage extends StatefulWidget {
  const _FullscreenVideoPage({required this.videoUrl});

  final String videoUrl;

  @override
  State<_FullscreenVideoPage> createState() => _FullscreenVideoPageState();
}

class _FullscreenVideoPageState extends State<_FullscreenVideoPage> {
  static const _loadTimeout = Duration(seconds: 15);
  static const _hideControlsTimer = Duration(seconds: 3);

  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  Timer? _loadWatchdog;
  bool _loadFailed = false;

  /// 退出全屏视频后恢复的方向：按 iphone_duo 官方要求使用
  /// [DuoDesignSize.orientationsFor]（手机保持竖屏，平板与展开的 Duo 可四向旋转），
  /// 不能写死 portraitUp——否则退出视频后展开的 Duo 会被锁在竖屏。
  List<DeviceOrientation> _restoreOrientations = const [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown];

  @override
  void initState() {
    super.initState();
    _setupPlayer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final view = View.of(context);
    final display = view.display;
    _restoreOrientations = DuoDesignSize.orientationsFor(display.size / display.devicePixelRatio, window: MediaQuery.sizeOf(context));
  }

  Future<void> _setupPlayer() async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
    _videoController = controller;

    // 移动端网络视频需异步 prepare，加看门狗避免无限转圈；web 已验证正常，跳过
    if (!kIsWeb) {
      _loadWatchdog?.cancel();
      _loadWatchdog = Timer(_loadTimeout, _onLoadTimeout);
    }

    try {
      // 统一用 timeout 包裹 initialize：网络异常时抛出而非永久 pending
      final init = controller.initialize();
      await (kIsWeb ? init : init.timeout(_loadTimeout));
      if (!mounted) return;
      _loadWatchdog?.cancel();
      _loadWatchdog = null;

      // chewie 不会 dispose VideoPlayerController，销毁由本 State 负责
      final chewie = ChewieController(
        videoPlayerController: controller,
        autoPlay: true,
        looping: true,
        showControlsOnInitialize: true,
        hideControlsTimer: _hideControlsTimer,
        aspectRatio: controller.value.aspectRatio > 0 ? controller.value.aspectRatio : null,
        deviceOrientationsAfterFullScreen: _restoreOrientations,
        errorBuilder: (context, message) => _buildLoadError(message),
      );

      setState(() {
        _chewieController = chewie;
      });
      AppLogger.debug('视频加载成功, url=${widget.videoUrl}', module: 'project_detail_video');

      // 按视频原始宽高比自动旋转（横屏视频→横屏，竖屏视频→竖屏）
      _applyOrientation(controller.value.aspectRatio);
    } catch (error) {
      if (!mounted) return;
      AppLogger.error('视频加载失败: $error', module: 'project_detail_video', error: error.toString());
      _onLoadFailure();
    }
  }

  void _applyOrientation(double aspectRatio) {
    if (kIsWeb) return;
    if (aspectRatio > 1) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else if (aspectRatio > 0) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    }
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _onLoadTimeout() {
    _onLoadFailure();
  }

  void _onLoadFailure() {
    _loadWatchdog?.cancel();
    _loadWatchdog = null;
    if (!mounted) return;
    AppLogger.warning('视频加载超时（${_loadTimeout.inSeconds}s 未就绪）', module: 'project_detail_video', error: 'load_timeout');
    _disposePlayer();
    setState(() => _loadFailed = true);
  }

  void _disposePlayer() {
    _loadWatchdog?.cancel();
    _loadWatchdog = null;
    _chewieController?.dispose();
    _chewieController = null;
    _videoController?.dispose();
    _videoController = null;
  }

  void _retryLoad() {
    _disposePlayer();
    setState(() => _loadFailed = false);
    _setupPlayer();
  }

  /// 播放中出错时的兜底界面（由 chewie errorBuilder 调用）：提示 + 重试。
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

  @override
  void dispose() {
    _disposePlayer();
    if (!kIsWeb) {
      // 退出全屏：恢复系统 UI，并恢复当前设备允许的方向（不能锁死竖屏，否则会锁住展开的 Duo）
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(_restoreOrientations);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 全屏视频页不适合侧栏：用 iphone_duo 的 NoVerticalBar 保持顶部状态栏与横向栏，
    // 页面内按手机布局（等价于 Apple 的 preferredVerticalBarBehavior = .disabled）
    return NoVerticalBar(
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_loadFailed)
                _buildLoadError(null)
              else if (_chewieController != null)
                Center(child: Chewie(controller: _chewieController!))
              else
                const Center(child: CircularProgressIndicator(color: Colors.white)),
              // 全屏页左上角关闭入口（Android 亦可按系统返回键）
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: _CloseButton(onTap: () => Navigator.of(context).pop()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), shape: BoxShape.circle),
        child: const Icon(Icons.close, color: Colors.white, size: 22),
      ),
    );
  }
}
