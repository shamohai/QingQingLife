import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../points/mall/presentation/utils/butler_mini_program_launcher.dart';

/// 管家服务运营 Banner
///
/// 视觉素材：assets/images/member/butler_service_banner.webp（设计稿切图）。
/// 按蓝湖设计稿尺寸 277 × 53 等比展示（高度系数 1，即纯等比）。
class ProfileButlerBanner extends ConsumerWidget {
  const ProfileButlerBanner({super.key});

  /// 蓝湖设计稿尺寸（管家服务 Banner 277 × 53dp）
  static const double _designWidth = 277;
  static const double _designHeight = 53;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => launchButlerMiniProgram(context, ref),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: _designWidth / _designHeight,
          child: Image.asset('assets/images/member/butler_service_banner.webp', width: double.infinity, fit: BoxFit.cover, alignment: Alignment.center),
        ),
      ),
    );
  }
}
