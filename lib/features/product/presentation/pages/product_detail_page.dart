import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../../app/theme/app_breakpoints.dart';
import '../../../../../core/widgets/right_bar_inset_padding.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/route_names.dart';
import '../../../../../core/widgets/app_loading.dart';
import '../../../../../core/widgets/app_error.dart';
import '../../../../../core/widgets/app_share_sheet.dart';
import '../providers/service_product_detail_provider.dart';
import '../widgets/bottom_action_bar.dart';
import '../widgets/hero_section.dart';
import '../../../../../app/theme/app_spacing.dart';
import '../widgets/product_info_card.dart';
import '../widgets/product_visual_card.dart';
import '../../data/models/service_product_detail_model.dart';
import '../../../../../core/widgets/side_action_rail.dart';

/// 积分商城服务商品详情页
///
/// 来自蓝湖设计稿：/points/service/:id
class ServiceProductDetailPage extends ConsumerWidget {
  final String productId;

  /// 每月权益进入时携带的用户权益 id（大于 0 表示权益进入，无需支付积分）
  final int? userServiceId;

  const ServiceProductDetailPage({super.key, required this.productId, this.userServiceId});

  bool get _isBenefit => (userServiceId ?? 0) > 0;

  /// 将异常转换为面向用户的错误提示，去掉 `Exception:` 前缀等技术细节。
  String _friendlyErrorMessage(Object error) {
    final raw = error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
    if (raw.isEmpty || raw.toLowerCase() == 'null') {
      return '商品加载失败，请稍后重试';
    }
    if (raw.contains('商品不存在')) {
      return '商品不存在或已下架';
    }
    return raw;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(serviceProductDetailProvider(productId));

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ── 滚动内容层 ──
          productAsync.when(
            loading: () => const Center(child: AppLoading()),
            error: (error, stack) => Center(
              child: AppError(message: _friendlyErrorMessage(error), onRetry: () => ref.invalidate(serviceProductDetailProvider(productId))),
            ),
            data: (product) => _buildContent(context, ref, product),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, ServiceProductDetail product) {
    // iPhone Duo 合上时右侧竖状态栏占用的宽度；头图背景仍铺满，内容与按钮让开它
    // 外壳已统一让开时返回 0，避免与外壳缩进叠加
    final rightInset = RightBarInsetPadding.insetOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - rightInset;
        // 展开横屏（可用宽度 >= 840）：左栏头图轮播，右栏其余内容；否则单列
        final twoPane = TwoPane.fits(context);

        return SideActionRail(
          // 返回由窗口级 WindowRailButtons 统一提供（44 高 + 8 间距），这里只保留分享，并排在返回按钮下方
          top: SideActionRail.railTopOf(context) + 52,
          actions: [SideRailAction(icon: Icons.share_outlined, tooltip: '分享', onTap: () => _share(context, product))],
          child: twoPane ? _buildTwoPane(context, ref, product, available, rightInset) : _buildSingle(context, ref, product, rightInset, available),
        );
      },
    );
  }

  /// 单列：头图与内容同一滚动区域
  Widget _buildSingle(BuildContext context, WidgetRef ref, ServiceProductDetail product, double rightInset, double available) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Stack(
      children: [
        CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // 头图与内容一样让开右侧竖栏：轮播图不再深入侧边栏，宽度按去掉竖栏后的宽度计算
            SliverPadding(
              padding: EdgeInsets.only(right: rightInset),
              sliver: SliverToBoxAdapter(
                child: HeroSection(
                  product: product,
                  onBack: () => _handleBack(context),
                  onShare: () => _share(context, product),
                  // 若存在 iPhone Duo 竖栏，返回与分享移入右侧操作列；普通设备（如 Pixel 10 Pro Fold / 普通手机）无竖栏，在 Hero 上显示
                  showNavButtons: !AppBreakpoints.hasRightSidebar(context),
                  width: available,
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.only(right: rightInset),
              sliver: SliverMainAxisGroup(
                slivers: [
                  _infoSliver(product),
                  SliverToBoxAdapter(child: SizedBox(height: 72 + bottomInset)),
                ],
              ),
            ),
          ],
        ),
        // 底栏自身让开右侧竖栏并按 Body 边距内缩，由 BottomActionBar 内部完成
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: BottomActionBar(product: product, productId: productId, userServiceId: userServiceId),
        ),
      ],
    );
  }

  /// 双栏：左栏头图轮播（固定），右栏商品信息与详情（滚动），底部操作栏位于右栏内
  Widget _buildTwoPane(BuildContext context, WidgetRef ref, ServiceProductDetail product, double available, double rightInset) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final leftWidth = (available / 2).floorToDouble();

    // iphone_duo 的 TwoPane：展开横屏时双栏，并按折痕与竖栏位置分栏
    // 外层已让开竖栏，同时从子树移除右侧 padding，避免内层 SafeArea 对同一竖栏再让一次
    return Padding(
      padding: EdgeInsets.only(right: rightInset),
      child: MediaQuery.removePadding(
        context: context,
        removeRight: true,
        child: TwoPane(
          start: Center(
            child: HeroSection(
              product: product,
              onBack: () => _handleBack(context),
              onShare: () => _share(context, product),
              // 双栏时：若存在 iPhone Duo 竖栏，返回与分享由右侧操作列承担；
              // 普通设备（如 Pixel 10 Pro Fold / 平板）没有竖栏，须在 Hero 区域按常规显示返回与分享按钮
              showNavButtons: !AppBreakpoints.hasRightSidebar(context),
              width: leftWidth,
            ),
          ),
          end: Stack(
            children: [
              CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(padding: EdgeInsets.only(top: topInset)),
                  _infoSliver(product),
                  SliverToBoxAdapter(child: SizedBox(height: 72 + bottomInset)),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: BottomActionBar(product: product, productId: productId, userServiceId: userServiceId),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoSliver(ServiceProductDetail product) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin, vertical: 12),
            child: ProductInfoCard(product: product, isBenefit: _isBenefit),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.compactPageMargin, right: AppSpacing.compactPageMargin, top: 6, bottom: 6),
            child: ProductVisualCard(product: product),
          ),
        ),
      ],
    );
  }

  /// 返回上一页；通过分享深链直接进入、没有上一页时回到首页。
  void _handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteNames.home);
    }
  }

  void _share(BuildContext context, ServiceProductDetail product) {
    AppShareSheet.showAppPage(
      context: context,
      title: product.title,
      description: product.description,
      location: RouteNames.serviceProductDetailPath(productId: productId),
      imageUrl: product.mainImageUrl.isEmpty ? null : product.mainImageUrl,
    );
  }
}
