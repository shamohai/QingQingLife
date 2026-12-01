import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/main_shell_layout.dart';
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
import '../../../../../app/theme/app_breakpoints.dart';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(serviceProductDetailProvider(productId));

    return Scaffold(
      backgroundColor: const Color(0xFF213775),
      body: Stack(
        children: [
          // ── 滚动内容层 ──
          productAsync.when(
            loading: () => const Center(child: AppLoading()),
            error: (error, stack) => Center(
              child: AppError(message: '加载失败: $error', onRetry: () => ref.invalidate(serviceProductDetailProvider(productId))),
            ),
            data: (product) => _buildContent(context, ref, product),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, ServiceProductDetail product) {
    // iPhone Duo 合上时右侧竖状态栏占用的宽度；头图背景仍铺满，内容与按钮让开它
    final rightInset = AppBreakpoints.sideBarInset(context, right: true);

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - rightInset;
        // 展开横屏（可用宽度 >= 840）：左栏头图轮播，右栏其余内容；否则单列
        final twoPane = available >= AppBreakpoints.medium;

        return Stack(
          children: [
            twoPane ? _buildTwoPane(context, ref, product, available, rightInset) : _buildSingle(context, ref, product, rightInset),
            SideActionRail(
              actions: [
                SideRailAction(icon: Icons.arrow_back_ios_new, tooltip: '返回', onTap: () => context.pop()),
                SideRailAction(icon: Icons.share_outlined, tooltip: '分享', onTap: () => _share(context, product)),
              ],
            ),
          ],
        );
      },
    );
  }

  /// 单列：头图与内容同一滚动区域
  Widget _buildSingle(BuildContext context, WidgetRef ref, ServiceProductDetail product, double rightInset) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return Stack(
      children: [
        CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: HeroSection(
                product: product,
                onBack: () => context.pop(),
                onShare: () => _share(context, product),
                // 合上态返回、分享按钮移入右侧操作列
                showNavButtons: rightInset == 0,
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
        Positioned(
          left: 0,
          right: rightInset,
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
    final rightWidth = available - leftWidth;

    return Padding(
      padding: EdgeInsets.only(right: rightInset),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: leftWidth,
            child: SingleChildScrollView(
              child: HeroSection(
                product: product,
                onBack: () => context.pop(),
                onShare: () => _share(context, product),
                // 双栏时返回、分享由右侧操作列承担
                showNavButtons: false,
                width: leftWidth,
              ),
            ),
          ),
          SizedBox(
            width: rightWidth,
            child: Stack(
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
        ],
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
