import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

/// 开屏视频播放与过渡状态
enum StartupVideoPhase {
  /// 未在播放或初始化中
  idle,

  /// 全屏播放开屏视频（含右上角“跳过”按钮）
  fullScreen,

  /// 视频画框从全屏向首页轮播图 (HomeBanner) 位置逐渐变矮、连续收缩中
  animating,

  /// 缩入完毕，视频遮罩已完全消失，恢复正常轮播图
  completed,
}

/// 开屏视频全局状态模型
@immutable
class StartupVideoState {
  final StartupVideoPhase phase;
  final VideoPlayerController? controller;

  /// 首页轮播图在屏幕上的真实 Rect
  final Rect? bannerRect;

  /// 倒计时/播放进度（1.0 -> 0.0）
  final double countdownProgress;

  /// 跳过按钮上展示的剩余秒数
  final int remainingSeconds;

  const StartupVideoState({this.phase = StartupVideoPhase.idle, this.controller, this.bannerRect, this.countdownProgress = 1.0, this.remainingSeconds = 5});

  StartupVideoState copyWith({
    StartupVideoPhase? phase,
    VideoPlayerController? controller,
    Rect? bannerRect,
    double? countdownProgress,
    int? remainingSeconds,
  }) {
    return StartupVideoState(
      phase: phase ?? this.phase,
      controller: controller ?? this.controller,
      bannerRect: bannerRect ?? this.bannerRect,
      countdownProgress: countdownProgress ?? this.countdownProgress,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
    );
  }
}

/// 开屏视频 Provider
class StartupVideoNotifier extends Notifier<StartupVideoState> {
  @override
  StartupVideoState build() => const StartupVideoState();

  /// 初始化并启动全屏播放
  void startFullScreen(VideoPlayerController controller, {int totalSeconds = 5}) {
    state = state.copyWith(phase: StartupVideoPhase.fullScreen, controller: controller, countdownProgress: 1.0, remainingSeconds: totalSeconds);
  }

  /// 更新倒计时/播放进度 (0.0 ~ 1.0) 与剩余秒数
  void updateProgress(double progress, {int? remainingSeconds}) {
    state = state.copyWith(countdownProgress: progress.clamp(0.0, 1.0), remainingSeconds: remainingSeconds);
  }

  /// 记录首页轮播图的位置大小
  void updateBannerRect(Rect rect) {
    if (state.bannerRect != rect) {
      state = state.copyWith(bannerRect: rect);
    }
  }

  /// 触发缩入过渡动画（点击“跳过”或视频播放至末帧）
  void triggerShrink() {
    if (state.phase == StartupVideoPhase.fullScreen) {
      state = state.copyWith(phase: StartupVideoPhase.animating);
    }
  }

  /// 缩入动画完成，视频层彻底消失，恢复首页原生轮播图
  void onShrinkComplete() {
    state = state.copyWith(phase: StartupVideoPhase.completed);
  }

  /// 结束视频状态
  void finishVideo() {
    state = state.copyWith(phase: StartupVideoPhase.completed);
  }
}

final startupVideoProvider = NotifierProvider<StartupVideoNotifier, StartupVideoState>(StartupVideoNotifier.new);
