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
  const expandedScale = 0.75;
  final proportionalHeight = screenWidth * baseHeight / 414;
  return baseHeight + (proportionalHeight - baseHeight) * expandedScale;
}

class _PointsMallPageState extends ConsumerState<PointsMallPage> {
  int _activeCategoryId = 0;

  /// 主纵向滚动控制器：外层滚动（Banner / 分类条吸顶 / 遮罩避让）
  final ScrollController _scrollController = ScrollController();

  /// Banner + 积分卡片所在的 sliver。它的实测高度等于分类条开始吸顶时的滚动偏移。
  final GlobalKey _bannerSliverKey = GlobalKey();

  /// body 顶部需要避让吸顶分类条的高度（0 → 分类条吸顶后的 minExtent），
  /// 保证列表与左侧积分段第一项不被分类条盖住。
  final ValueNotifier<double> _bodyTopInset = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_syncBodyTopInset);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncBodyTopInset());
  }

  @override
  void dispose() {
    _scrollController.removeListener(_syncBodyTopInset);
    _scrollController.dispose();
    _bodyTopInset.dispose();
    super.dispose();
  }

  void _syncBodyTopInset() {
    if (!mounted || !_scrollController.hasClients) return;
    final bannerBox = _bannerSliverKey.currentContext?.findRenderObject();
    if (bannerBox is! RenderBox) return;
    final pixels = _scrollController.position.pixels;
    final inset = (pixels - bannerBox.size.height - _StickyHeaderDelegate._kTopGap).clamp(0.0, _StickyHeaderDelegate.kMinExtent);
    if (_bodyTopInset.value != inset) {
      _bodyTopInset.value = inset;
    }
  }

  void _onCategoryChanged(int categoryId) {
    setState(() => _activeCategoryId = categoryId);
    ref.read(creditProductListProvider.notifier).setCategoryId(categoryId);
    _resetScrollIfCategoryBarIsPinned();
  }

  /// 分类条已经吸顶时切换分类/积分段：把内层列表滚回顶部。
  /// 通过外层控制器滚到最大偏移触发 NestedScrollView 联动，分类条保持吸顶不动、内层回到 0。
  /// 分类条尚未吸顶说明用户就停在页面顶部区域，此时不动滚动位置。
  void _resetScrollIfCategoryBarIsPinned() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.pixels <= 0) return;
      if (position.pixels < position.maxScrollExtent) return;
      _scrollController.animateTo(position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(pointsMallProfilePointsProvider);
    final productsAsync = ref.watch(creditProductCategoryProvider);

    // body 只在页面级重建时重新构建一次，滚动时仅更新顶部避让 Padding
    final panel = CreditProductListPanel(activeCategoryId: _activeCategoryId, shrinkWrap: false, onRangeTap: (_) => _resetScrollIfCategoryBarIsPinned());

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          // 状态栏区域交给 SafeArea：分类条吸顶后固定在状态栏下方，Banner 也不会在滚动时滑进状态栏。
          // 左右安全区沿用页面既有策略（iPhone Duo 竖栏由 RightBarInsetPadding 处理），这里不接管。
          SafeArea(
            top: true,
            bottom: false,
            left: false,
            right: false,
            child: NestedScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  SliverToBoxAdapter(
                    child: Builder(
                      builder: (context) {
                        final screenWidth = MediaQuery.sizeOf(context).width;
                        final isExpanded = screenWidth >= DuoBreakpoints.medium || TwoPane.fits(context);
                        // 非展开态固定 260；iPhone Duo 展开 / 旋转 90 度 / 阔屏时按设计稿 414:260 换算后的增量取 60%，与首页轮播图一致
                        final bannerHeight = isExpanded ? _pointsBannerHeightFor(screenWidth) : 260.0;
                        // 卡片顶部相对轮播图顶部的偏移：非展开态 207（≈ 260 的 4/5），展开态按同一比例换算
                        final cardOffset = isExpanded ? bannerHeight * 207 / 260 : 207.0;
                        return Stack(
                          // 该 sliver 的实测高度就是分类条开始吸顶时的滚动偏移
                          key: _bannerSliverKey,
                          children: [
                            SizedBox(
                              height: bannerHeight,
                              child: PointsBanner(
                                imageUrl: _kPointsBannerAssets[0],
                                imageUrls: _kPointsBannerAssets,
                                height: bannerHeight,
                                // 指示器位于卡片上方约 19px（与非展开态 207 − 188 的间距一致）
                                indicatorTop: cardOffset - 19,
                              ),
                            ),

                            // ==================== 积分卡片（动态高度自然流布局，避免写死总高度导致空白） ====================
                            Padding(
                              padding: AppSpacing.pageHorizontal,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // 卡片顶部位置：非展开态固定 207（约为 260 高 Banner 的 4/5）；展开态 Banner 变高，按同一比例换算
                                  SizedBox(height: cardOffset),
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

                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _StickyHeaderDelegate(
                      child: productsAsync.when(
                        loading: () => const SizedBox(
                          height: kPointsCategoryTabBarHeight,
                          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                        error: (_, _) => const SizedBox(height: kPointsCategoryTabBarHeight),
                        data: (catData) =>
                            PointsCategoryTabBar(categories: catData.categories, activeCategoryId: _activeCategoryId, onCategoryTap: _onCategoryChanged),
                      ),
                    ),
                  ),
                ];
              },
              body: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.compactPageMargin, right: AppSpacing.compactPageMargin, bottom: AppSpacing.md),
                child: ValueListenableBuilder<double>(
                  valueListenable: _bodyTopInset,
                  builder: (context, topInset, child) => Padding(
                    padding: EdgeInsets.only(top: topInset),
                    child: child,
                  ),
                  child: panel,
                ),
              ),
            ),
          ),
          Positioned(right: AppSpacing.lg, bottom: 20, child: const PointsFloatingButtons()),
        ],
      ),
    );
  }
}

/// 分类横条的吸顶 delegate
///
/// 未吸顶时占用 [maxExtent]（分类条 + 底部色条 + 上方间距），吸顶过程中把上方间距
/// 逐步压到 0，最终稳定在 [minExtent]。所有高度都由 [kPointsCategoryTabBarHeight]
/// 推导，内容高度与可用高度始终相等，不会出现溢出或缝隙。
class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  /// 未吸顶时分类条与上方卡片之间的间距，同时就是吸顶时的收缩量
  static const double _kTopGap = 5;

  /// 分类条下方的背景色条
  static const double _kBottomGap = 4;

  /// 吸顶后占用的高度（分类条 + 底部色条），也是 body 顶部需要避让的高度
  static const double kMinExtent = kPointsCategoryTabBarHeight + _kBottomGap;

  final Widget child;

  const _StickyHeaderDelegate({required this.child});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    // 收缩阶段把上方间距吃掉，保证内容高度恰好等于当前可用高度
    final topGap = (_kTopGap - shrinkOffset).clamp(0.0, _kTopGap);

    return Container(
      color: AppColors.primary,
      padding: EdgeInsets.only(left: AppSpacing.compactPageMargin, right: AppSpacing.compactPageMargin, top: topGap),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
        child: Container(
          color: AppColors.primary,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              child,
              const SizedBox(height: _kBottomGap),
            ],
          ),
        ),
      ),
    );
  }

  @override
  double get maxExtent => kPointsCategoryTabBarHeight + _kBottomGap + _kTopGap;

  @override
  double get minExtent => kMinExtent;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}
