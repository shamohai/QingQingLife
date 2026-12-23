import 'dart:async';
import 'dart:ui';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iphone_duo/iphone_duo.dart';
import 'package:video_player/video_player.dart';

import '../../core/logging/app_logger.dart';
import '../../core/storage/local_storage.dart';
import '../../core/update/services/startup_video_update_service_stub.dart' if (dart.library.io) '../../core/update/services/startup_video_update_service.dart';
import 'startup_video_provider.dart';

/// Controls the startup video shown on launch, shrinking smoothly to HomeBanner and fading out.
/// 演示开关：为 true 时每次冷启动都播放开机视频。
const bool kDemoAlwaysShowStartupVideo = true;

class StartupVideoGate extends ConsumerStatefulWidget {
  const StartupVideoGate({required this.child, this.onReady, super.key});

  final Widget child;

  /// 启动视频结束（或无需播放）后回调
  final VoidCallback? onReady;

  @override
  ConsumerState<StartupVideoGate> createState() => _StartupVideoGateState();
}

class _StartupVideoGateState extends ConsumerState<StartupVideoGate> with SingleTickerProviderStateMixin {
  static const _playedMd5Key = 'startup_video_played_md5';
  static const _videoAsset = 'assets/video/open.mp4';
  static const _hotVideoMd5Key = 'startup_video_local_md5';

  /// 开屏全屏展示最长时长（5秒）；视频不足 5 秒时以视频实际时长为准
  static const Duration _maxFullScreenDuration = Duration(seconds: 5);

  /// 收缩时长：占用视频最后 1.5 秒（5 秒视频即 3.5s - 5.0s）
  static const Duration _shrinkDuration = Duration(milliseconds: 2000);

  /// 视频层在收缩末段（最后 25%）透明销毁，露出下方原生 HomeBanner
  static const double _videoFadeStart = 0.75;

  final _storage = LocalStorage();
  StartupVideoUpdateService? _updateService;
  VideoPlayerController? _controller;
  AnimationController? _shrinkController;

  bool _showVideoOverlay = false;
  bool _isReady = false;
  bool _autoplayBlocked = false;

  /// 动态检测到的全屏展示时长（取视频时长与 5 秒的较小值）
  Duration _totalDuration = _maxFullScreenDuration;

  /// 动态计算的收缩开始时间（默认从展示结束前 1 秒开始）
  Duration _shrinkStart = _maxFullScreenDuration - _shrinkDuration;

  /// 本次实际使用的收缩时长（视频过短时会相应缩短）
  Duration _resolvedShrinkDuration = _shrinkDuration;

  /// 收缩开始时锁定的目标 Rect，动画过程中不再变化，避免抖动
  Rect? _shrinkTarget;

  Timer? _countdownTimer;
  Timer? _autoShrinkTimer;
  DateTime? _startTime;

  @override
  void initState() {
    super.initState();
    _updateService = StartupVideoUpdateService();
    _shrinkController = AnimationController(
      vsync: this,
      duration: _shrinkDuration,
      // 忽略系统“关闭动画/动画缩放为 0”设置，否则动画时长会被压缩到 5%，看起来像瞬间消失
      animationBehavior: AnimationBehavior.preserve,
    );
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      final playedMd5 = await _storage.getString(_playedMd5Key) ?? '';
      final currentMd5 = await _currentVideoMd5();

      final skipByPlayedRecord = !kDemoAlwaysShowStartupVideo && playedMd5.isNotEmpty && playedMd5 == currentMd5;
      if (!mounted || skipByPlayedRecord) {
        _finishWithoutVideo();
        return;
      }

      final localFile = await _updateService?.getValidLocalVideoFile();
      VideoPlayerController? controller;

      if (localFile != null) {
        try {
          AppLogger.debug('使用热更新视频文件: ${localFile.path}', module: 'startup_video_gate');
          controller = VideoPlayerController.file(localFile);
          await controller.initialize();
        } catch (e) {
          AppLogger.warning('加载热更视频失败，降级到 Asset', module: 'startup_video_gate', error: e);
          await controller?.dispose();
          controller = null;
        }
      }

      if (controller == null) {
        controller = VideoPlayerController.asset(_videoAsset);
        await controller.initialize();
      }

      await controller.setLooping(false);
      _resolveTimeline(controller.value.duration);
      controller.addListener(_onVideoChanged);

      if (!mounted) {
        await controller.dispose();
        return;
      }

      _controller = controller;
      ref.read(startupVideoProvider.notifier).startFullScreen(controller, totalSeconds: (_totalDuration.inMilliseconds / 1000).ceil());

      // 开机视频全屏沉浸式：播放期间隐藏状态栏与导航栏，结束或跳过时在 _hideVideoOverlay 中恢复
      if (!kIsWeb) {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      }

      setState(() {
        _showVideoOverlay = true;
        _isReady = true;
      });

      // 从一开始即静音播放开屏视频
      await controller.setVolume(0.0);

      try {
        await _storage.putString(_playedMd5Key, currentMd5);
      } catch (_) {}

      await _playController(controller);
      _startTimers();
    } catch (_) {
      _finishWithoutVideo();
    }
  }

  /// 根据视频实际时长计算展示总时长与收缩开始时间
  void _resolveTimeline(Duration videoDuration) {
    final hasLength = videoDuration > Duration.zero;
    // 视频短于 5 秒时以视频时长为准，长于 5 秒时封顶 5 秒
    _totalDuration = hasLength && videoDuration < _maxFullScreenDuration ? videoDuration : _maxFullScreenDuration;

    // 收缩时长不超过总展示时长，避免视频结束后画面静止着收缩
    _resolvedShrinkDuration = _totalDuration < _shrinkDuration ? _totalDuration : _shrinkDuration;

    // 收缩固定占用展示结束前的最后 _resolvedShrinkDuration（5 秒视频即 4.0s - 5.0s）
    final start = _totalDuration - _resolvedShrinkDuration;
    _shrinkStart = start.isNegative ? Duration.zero : start;

    AppLogger.debug(
      'timeline video=${videoDuration.inMilliseconds} total=${_totalDuration.inMilliseconds} '
      'start=${_shrinkStart.inMilliseconds} shrink=${_resolvedShrinkDuration.inMilliseconds}',
      module: 'startup_video_gate',
    );
  }

  /// 读取首页轮播图真实位置；无效（尺寸为空、超出屏幕）时返回与 HomeBanner 贴顶全宽、无圆角布局一致的兜底值
  Rect _resolveTargetRect(Size screenSize) {
    final reported = ref.read(startupVideoProvider).bannerRect;
    final isValid = reported != null && reported.width >= 40 && reported.height >= 40 && reported.top >= 0 && reported.bottom <= screenSize.height + 1;
    if (isValid) return reported;

    // 与 HomeBanner 保持一致：贴顶全宽，展开态高度按设计稿 414:220 换算后的增量取 75%
    const baseHeight = 220.0;
    final isWide = screenSize.width >= DuoBreakpoints.medium || TwoPane.fits(context);
    final proportionalHeight = screenSize.width * baseHeight / 414;
    final height = isWide ? baseHeight + (proportionalHeight - baseHeight) * 0.75 : baseHeight;
    return Rect.fromLTWH(0, 0, screenSize.width, height);
  }

  Future<String> _currentVideoMd5() async {
    final hotMd5 = await _storage.getString(_hotVideoMd5Key) ?? '';
    final localFile = await _updateService?.getValidLocalVideoFile();
    if (localFile != null && hotMd5.isNotEmpty) return hotMd5;
    final bytes = await rootBundle.load(_videoAsset);
    return md5.convert(bytes.buffer.asUint8List()).toString();
  }

  Future<void> _playController(VideoPlayerController controller) async {
    try {
      await controller.play();
    } catch (_) {
      if (!mounted) return;
      setState(() => _autoplayBlocked = true);
    }
  }

  void _startTimers() {
    _startTime = DateTime.now();
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted) return;
      final elapsedMs = DateTime.now().difference(_startTime!).inMilliseconds;
      final totalMs = _totalDuration.inMilliseconds;

      // 环形进度按已播放时间递减，与视频实际时长保持一致
      final progress = totalMs <= 0 ? 0.0 : 1.0 - (elapsedMs / totalMs);
      // 剩余不足 1 秒时仍显示 1 秒，避免出现“0秒”
      final remainingMs = (totalMs - elapsedMs).clamp(0, totalMs);
      final remainingSeconds = (remainingMs / 1000).ceil().clamp(1, 99);
      ref.read(startupVideoProvider.notifier).updateProgress(progress.clamp(0.0, 1.0), remainingSeconds: remainingSeconds);

      if (totalMs <= 0 || elapsedMs >= totalMs) {
        timer.cancel();
      }
    });

    // 定时在动态计算的收缩起点精准触发“视频底部慢慢往上收”的收缩动画
    _autoShrinkTimer?.cancel();
    _autoShrinkTimer = Timer(_shrinkStart, () {
      if (!mounted) return;
      final state = ref.read(startupVideoProvider);
      if (state.phase == StartupVideoPhase.fullScreen) {
        _triggerContinuousShrink();
      }
    });
  }

  void _onVideoChanged() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.hasError) {
      _finishWithoutVideo();
      return;
    }
    // 视频播放完成兜底
    if (controller.value.position >= controller.value.duration) {
      final state = ref.read(startupVideoProvider);
      if (state.phase == StartupVideoPhase.fullScreen) {
        _triggerContinuousShrink(animDuration: const Duration(milliseconds: 500));
      }
    }
  }

  /// 触发底部向上收缩的动画（视频保持播放，画框底部向上提升至轮播图位置）
  void _triggerContinuousShrink({Duration? animDuration}) {
    final state = ref.read(startupVideoProvider);
    if (state.phase != StartupVideoPhase.fullScreen) return;

    // 收缩开始时锁定目标位置，动画过程中保持不变
    _shrinkTarget = _resolveTargetRect(MediaQuery.sizeOf(context));

    ref.read(startupVideoProvider.notifier).triggerShrink();
    final shrinkAnim = _shrinkController;
    if (shrinkAnim == null) return;

    AppLogger.debug(
      'shrink start dur=${(animDuration ?? _resolvedShrinkDuration).inMilliseconds} '
      'target=$_shrinkTarget total=${_totalDuration.inMilliseconds}',
      module: 'startup_video_gate',
    );

    shrinkAnim.duration = animDuration ?? _resolvedShrinkDuration;
    shrinkAnim.forward(from: 0.0).then((_) {
      if (!mounted) return;
      AppLogger.debug('shrink end', module: 'startup_video_gate');
      ref.read(startupVideoProvider.notifier).onShrinkComplete();
      _hideVideoOverlay();
      widget.onReady?.call();
    });
  }

  /// 点击“跳过”：使用 500ms 快速向上收缩过度
  void _onSkipTapped() {
    _countdownTimer?.cancel();
    _autoShrinkTimer?.cancel();
    _triggerContinuousShrink(animDuration: const Duration(milliseconds: 500));
  }

  void _finishWithoutVideo() {
    _countdownTimer?.cancel();
    _autoShrinkTimer?.cancel();
    AppLogger.debug('skip startup video (not played)', module: 'startup_video_gate');
    if (!mounted) return;
    ref.read(startupVideoProvider.notifier).finishVideo();
    _hideVideoOverlay();
    setState(() {
      _isReady = true;
    });
    widget.onReady?.call();
  }

  /// 视频层消失时恢复系统栏（回归首页常态）
  void _hideVideoOverlay() {
    if (!kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    setState(() {
      _showVideoOverlay = false;
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _autoShrinkTimer?.cancel();
    _shrinkController?.dispose();
    _controller?.removeListener(_onVideoChanged);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final shrinkAnim = _shrinkController;
    final showVideo = _isReady && _showVideoOverlay && controller != null && shrinkAnim != null;

    // 树结构必须保持稳定：child 始终位于 Directionality > Stack > RepaintBoundary 下的第 0 位，
    // 视频层只在需要时作为第 1 个 child 出现/消失。若按「有视频/无视频」返回两种不同的树，
    // MaterialApp.router 及其 Router 会被整体销毁重建，Router 重新挂载时会按平台初始路由
    // 重置匹配栈，冷启动时的深链落地结果（以及页面状态、滚动位置）都会被清掉。
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 底层首页：用 RepaintBoundary 隔离，收缩动画不会触发它重绘
          RepaintBoundary(child: widget.child),
          if (showVideo) _buildVideoLayer(context, controller, shrinkAnim),
        ],
      ),
    );
  }

  Widget _buildVideoLayer(BuildContext context, VideoPlayerController controller, AnimationController shrinkAnim) {
    final screenSize = MediaQuery.sizeOf(context);
    final topPadding = MediaQuery.paddingOf(context).top;
    final videoWidth = controller.value.size.width;
    final videoHeight = controller.value.size.height;

    return AnimatedBuilder(
      // 收缩过程只重建这一层，不重建首页与整棵组件树
      animation: shrinkAnim,
      builder: (context, _) {
        final animValue = shrinkAnim.value;
        // 用线性而非 easeInOutCubic：缓动曲线会把位移挤在中段，前 0.5 秒几乎不动，
        // 视觉上像“最后 1 秒才开始收”。线性可让整段收缩均匀推进
        //final curvedAnim = Curves.easeInOutCubic.transform(animValue);
        final curvedAnim = Curves.linear.transform(animValue);

        // 轮播图 Rect：收缩开始后锁定；未开始时使用当前首页上报值或兜底值
        final targetRect = _shrinkTarget ?? _resolveTargetRect(screenSize);

        // 核心位移逻辑：
        // 顶部 (currentTop)：从 0.0 微调过渡到 targetRect.top
        // 底部 (currentBottom)：从 screenSize.height 慢慢往上收升至 targetRect.bottom (视频底部往上收)
        // 左右 (currentLeft/currentWidth)：从全屏宽度微调缩至轮播图左右边距
        final currentTop = lerpDouble(0.0, targetRect.top, curvedAnim)!;
        final currentBottom = lerpDouble(screenSize.height, targetRect.bottom, curvedAnim)!;
        final currentLeft = lerpDouble(0.0, targetRect.left, curvedAnim)!;
        final currentWidth = lerpDouble(screenSize.width, targetRect.width, curvedAnim)!;
        final currentHeight = (currentBottom - currentTop).clamp(1.0, screenSize.height);

        // 首页轮播图已去掉圆角，收缩后与原生 Banner 保持一致
        const currentRadius = BorderRadius.zero;
        final bgOpacity = (1.0 - curvedAnim).clamp(0.0, 1.0);

        // 视频层在收缩末段透明销毁，露出下方原生 HomeBanner
        final fadeT = ((animValue - _videoFadeStart) / (1.0 - _videoFadeStart)).clamp(0.0, 1.0);
        final videoOpacity = 1.0 - Curves.easeIn.transform(fadeT);

        return Stack(
          fit: StackFit.expand,
          children: [
            // 黑色背景过渡遮罩（随画框底部往上收，露出下方首页）
            if (bgOpacity > 0.004)
              IgnorePointer(
                ignoring: animValue > 0.3,
                child: ColoredBox(color: Colors.black.withAlpha((bgOpacity * 255).round())),
              ),

            // 底部向上收缩的开屏视频画框
            Positioned(
              left: currentLeft,
              top: currentTop,
              width: currentWidth,
              height: currentHeight,
              child: Opacity(
                opacity: videoOpacity,
                child: ClipRRect(
                  borderRadius: currentRadius,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RepaintBoundary(
                        child: FittedBox(
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: videoWidth > 0 ? videoWidth : screenSize.width,
                            height: videoHeight > 0 ? videoHeight : screenSize.height,
                            child: VideoPlayer(controller),
                          ),
                        ),
                      ),

                      // 手势拦截（阻断自动播放被挡）
                      if (_autoplayBlocked)
                        GestureDetector(
                          onTap: () {
                            setState(() => _autoplayBlocked = false);
                            _playController(controller);
                          },
                          child: const Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(color: Color(0x99000000), borderRadius: BorderRadius.all(Radius.circular(8))),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                child: Text('点击播放启动视频', style: TextStyle(color: Colors.white, fontSize: 16)),
                              ),
                            ),
                          ),
                        ),

                      // 右上角“跳过”按钮（在收缩过程中顺滑淡出）
                      if (animValue < 0.8)
                        Positioned(
                          top: topPadding + 16,
                          right: 16,
                          child: Opacity(
                            opacity: (1.0 - curvedAnim).clamp(0.0, 1.0),
                            child: _SkipButton(onTap: _onSkipTapped),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// 右上角“跳过”按钮：只订阅倒计时数据，避免每秒 30 次轮询重建开屏整棵树
class _SkipButton extends ConsumerWidget {
  const _SkipButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (progress, remainingSeconds) = ref.watch(startupVideoProvider.select((state) => (state.countdownProgress, state.remainingSeconds)));

    return _SkipCircleButton(progress: progress, remainingSeconds: remainingSeconds, onTap: onTap);
  }
}

/// 右上角圆圈跳过按钮（圆圈内部文字“跳过”与剩余秒数，带有倒计时环形边框）
class _SkipCircleButton extends StatelessWidget {
  const _SkipCircleButton({required this.progress, required this.remainingSeconds, required this.onTap});

  final double progress;
  final int remainingSeconds;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 环形倒计时进度条
            Positioned.fill(
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 2.5,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            // 圆形半透明背景，内部为“跳过”文字和剩余秒数
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(color: Color(0x77000000), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    '跳过',
                    style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600, height: 1.1, decoration: TextDecoration.none),
                  ),
                  Text(
                    '$remainingSeconds秒',
                    style: const TextStyle(color: Colors.white70, fontSize: 9, height: 1.1, decoration: TextDecoration.none),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
