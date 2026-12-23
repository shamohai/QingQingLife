import 'package:flutter/material.dart';

import '../../../../../app/theme/app_breakpoints.dart';
import '../../../../../app/theme/app_colors.dart';

/// 积分订单相关页面（确认订单、提交订单成功）的背景。
///
/// - 普通竖屏手机：上半部纯色 [AppColors.servicePageBackground]，下半部按设计稿显示湖景背景图；
/// - 宽屏 / 折叠屏展开等接近方形的屏幕：背景图整页铺满（允许轻微变形），
///   避免窄长的下半区把 440×480 的底图裁成只剩底部一小段。
class OrderPageBackground extends StatelessWidget {
  const OrderPageBackground({super.key});

  static const _gradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.servicePageBackground, Color(0xFFFFFFFF)],
  );

  static const _image = AssetImage('assets/images/service/service_record_bg.png');

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 折叠屏展开 / 横屏 / 阔直板手机宽度会达到紧凑断点以上，整页铺满背景图
        if (constraints.maxWidth >= AppBreakpoints.compact) {
          return Container(
            decoration: const BoxDecoration(
              gradient: _gradient,
              image: DecorationImage(image: _image, fit: BoxFit.fill),
            ),
          );
        }

        return Column(
          children: [
            Expanded(flex: 50, child: Container(color: AppColors.servicePageBackground)),
            Expanded(
              flex: 50,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: _gradient,
                  image: DecorationImage(image: _image, fit: BoxFit.cover, alignment: Alignment.bottomCenter),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
