import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_colors.dart';

/// 常用功能宫格（4 列 × 2 行）
///
/// 描边风格图标 + 文字标签，点击跳转至对应路由。
/// 无路由的功能点击后不做响应。
class ProfileFeatureGrid extends StatelessWidget {
  const ProfileFeatureGrid({super.key});

  static const List<_FeatureItem> _items = [
    // 若后续恢复「预约报名」入口，需要按 Tab 跳转时，可给 _FeatureItem 重新加一个
    // serviceTab 字段，在 onTap 里先 update(selectedTabProvider) 再 context.go。
    _FeatureItem(icon: Icons.diamond_outlined, label: '我的权益', route: RouteNames.memberLevel),
    _FeatureItem(icon: Icons.person_outline, label: '个人信息', route: RouteNames.personalInfo),
    _FeatureItem(icon: Icons.location_on_outlined, label: '收货地址', route: RouteNames.address),
    _FeatureItem(icon: Icons.phone_outlined, label: '联系客服', route: RouteNames.customerService),
    // 设计稿切图线条比 Material 描边图标细，使用轻度加粗版以匹配宫格视觉重量
    //_FeatureItem(iconAsset: 'assets/images/member/scan_record_icon_bold.png', label: '开瓶记录', route: RouteNames.scanRecord),
    _FeatureItem(icon: Icons.qr_code_scanner, label: '开瓶记录', route: RouteNames.scanRecord),
    _FeatureItem(icon: Icons.domain_outlined, label: '关于我们', route: RouteNames.aboutUs),
  ];

  /// 宫格单行高度 = 图标 + 图标与文字间距 + 文字行高 + 余量。
  /// 固定行高而不是用 childAspectRatio，避免折叠屏展开态单格随宽度被撑高。
  static double _rowExtent(BuildContext context) {
    final labelHeight = MediaQuery.textScalerOf(context).scale(13) * 1.4;
    return 30 + 8 + labelHeight + 4;
  }

  /// 普通手机（390dp 宽：扣页面外边距 10×2 与卡片内边距 16×2 后）的单格宽度，
  /// 用作纵向间距的基准；宽屏下纵向间距按单格实际宽度相对此基准等比放大。
  static const double _designCellWidth = 84.5;

  /// 宽屏下纵向间距最大放大倍数，避免超宽屏过度拉伸。
  static const double _maxVerticalGapScale = 2.5;

  /// 宽屏（折叠屏展开等）单格变宽后，标题与宫格、两行之间的纵向间距同步等比放大，
  /// 避免横向铺开后两行在竖直方向挤在一起。
  static double _verticalGap(double cellWidth) {
    final scale = (cellWidth / _designCellWidth).clamp(1.0, _maxVerticalGapScale).toDouble();
    return AppSpacing.lg * scale;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = (constraints.maxWidth - AppSpacing.lg * 2) / 4;
        final verticalGap = _verticalGap(cellWidth);
        return Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '常用功能',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.onSurface),
              ),
              SizedBox(height: verticalGap),
              GridView(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisExtent: _rowExtent(context), mainAxisSpacing: verticalGap),
                children: _items.map((item) => _FeatureGridItem(item: item)).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FeatureItem {
  final IconData? icon;
  final String? iconAsset;
  final String label;
  final String? route;

  const _FeatureItem({this.icon, this.iconAsset, required this.label, required this.route})
    : assert((icon == null) != (iconAsset == null), 'icon 与 iconAsset 必须且只能提供一个');
}

class _FeatureIcon extends StatelessWidget {
  final _FeatureItem item;

  const _FeatureIcon({required this.item});

  @override
  Widget build(BuildContext context) {
    final asset = item.iconAsset;
    if (asset != null) {
      return Image.asset(
        asset,
        width: 30,
        height: 30,
        fit: BoxFit.contain,
        // 切图为纯黑，染成与相邻 Material 图标一致的主题色
        color: AppColors.onSurface,
        colorBlendMode: BlendMode.srcIn,
      );
    }
    return Icon(item.icon!, size: 30, color: AppColors.onSurface);
  }
}

class _FeatureGridItem extends ConsumerWidget {
  final _FeatureItem item;

  const _FeatureGridItem({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        final route = item.route;
        if (route == null) return;
        context.push(route);
      },
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _FeatureIcon(item: item),
          const SizedBox(height: 8),
          Text(
            item.label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: Color(0xFF333333)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
