import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../../app/router/route_names.dart';
import '../../../../../app/theme/app_spacing.dart';
import '../providers/credit_product_list_provider.dart';
import '../providers/credit_product_category_provider.dart';
import '../providers/points_mall_providers.dart';
import '../widgets/points_banner.dart';
import '../widgets/points_balance_card.dart';
import '../widgets/points_category_tab_bar.dart';
import '../widgets/points_floating_buttons.dart';
import '../widgets/credit_product_list_panel.dart';
import '../../../../../app/theme/app_colors.dart';

class PointsMallPage extends ConsumerStatefulWidget {
  const PointsMallPage({super.key});

  @override
  ConsumerState<PointsMallPage> createState() => _PointsMallPageState();
}

/// 积分商城顶部 Banner：静态设计资源，不走接口（轮播 banner1-4）
const _kPointsBannerAssets = [
  'assets/images/points/banner1.png',
  'assets/images/points/banner2.png',
  'assets/images/points/banner3.png',
  'assets/images/points/banner4.png',
];

/// 展开态 Banner 高度：按设计稿 414:260 比例换算，增量取 60%（与首页轮播图一致）
/// 高度 = 260 + (等比例高度 − 260) × 0.6；Banner 为全宽，不留左右边距
double _pointsBannerHeightFor(double screenWidth) {
  const baseHeight = 260.0;
  const expandedScale = 0.6;
  final proportionalHeight = screenWidth * baseHeight / 414;
  return baseHeight + (proportionalHeight - baseHeight) * expandedScale;
}

class _PointsMallPageState extends ConsumerState<PointsMallPage> {
  int _activeCategoryId = 0;

  void _onCategoryChanged(int categoryId) {
    setState(() => _activeCategoryId = categoryId);
    ref.read(creditProductListProvider.notifier).setCategoryId(categoryId);
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(pointsMallProfilePointsProvider);
    final productsAsync = ref.watch(creditProductCategoryProvider);

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              // 过滤只响应主纵向 CustomScrollView 的滚动，忽略 Banner PageView 等横向或嵌套 Scrollable 的 notification
              if (notification.metrics.axis == Axis.vertical && notification.depth == 0) {
                if (notification.metrics.extentAfter < 200) {
                  final pagingData = ref.read(creditProductListProvider);
                  if (pagingData.hasMore && !pagingData.isLoading && !pagingData.isError) {
                    ref.read(creditProductListProvider.notifier).loadMore();
                  }
                }
              }
              return false;
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Builder(
                    builder: (context) {
                      final statusBarHeight = MediaQuery.of(context).padding.top;
                      // 非展开态固定 260；iPhone Duo 展开时按设计稿 414:260 换算后的增量取 60%，与首页轮播图一致
                      final bannerHeight = TwoPane.fits(context) ? _pointsBannerHeightFor(MediaQuery.sizeOf(context).width) : 260.0;
                      // 卡片顶部相对轮播图顶部的偏移：非展开态 207（≈ 260 的 4/5），展开态按同一比例换算
                      final cardOffset = TwoPane.fits(context) ? bannerHeight * 207 / 260 : 207.0;
                      return Stack(
                        children: [
                          Padding(
                            padding: EdgeInsets.only(top: statusBarHeight),
                            child: SizedBox(
                              height: bannerHeight,
                              child: PointsBanner(
                                imageUrl: _kPointsBannerAssets[0],
                                imageUrls: _kPointsBannerAssets,
                                height: bannerHeight,
                                // 指示器位于卡片上方约 19px（与非展开态 207 − 188 的间距一致）
                                indicatorTop: cardOffset - 19,
                              ),
                            ),
                          ),

                          // ==================== 积分卡片（动态高度自然流布局，避免写死总高度导致空白） ====================
                          Padding(
                            padding: AppSpacing.pageHorizontal,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // 卡片顶部位置：非展开态固定 207（约为 260 高 Banner 的 4/5）；展开态 Banner 变高，按同一比例换算
                                SizedBox(height: cardOffset + statusBarHeight),
                                PointsBalanceCard(
                                  currentPoints: profileAsync.maybeWhen(data: (profile) => profile.points, orElse: () => 0),
                                  expiringPoints: profileAsync.maybeWhen(data: (profile) => profile.expiringPoints, orElse: () => 0),
                                  onDetailTap: () => GoRouter.of(context).push(RouteNames.pointsDetail),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),

                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.only(left: AppSpacing.compactPageMargin, right: AppSpacing.compactPageMargin, top: 5),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
                      child: Container(
                        color: AppColors.primary,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            productsAsync.when(
                              loading: () => const SizedBox(height: 44, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
                              error: (_, _) => const SizedBox(height: 44),
                              data: (catData) =>
                                  PointsCategoryTabBar(categories: catData.categories, activeCategoryId: _activeCategoryId, onCategoryTap: _onCategoryChanged),
                            ),
                            const SizedBox(height: 4),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.only(left: AppSpacing.compactPageMargin, right: AppSpacing.compactPageMargin),
                  sliver: SliverToBoxAdapter(child: CreditProductListPanel(activeCategoryId: _activeCategoryId)),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
              ],
            ),
          ),
          Positioned(right: AppSpacing.lg, bottom: 20, child: const PointsFloatingButtons()),
        ],
      ),
    );
  }
}
