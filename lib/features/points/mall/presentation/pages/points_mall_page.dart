import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

/// 展开态 Banner 高度：按设计稿 414:260 比例换算，增量取 75%（与首页轮播图一致）
/// 高度 = 260 + (等比例高度 − 260) × 0.75；Banner 为全宽，不留左右边距
double _pointsBannerHeightFor(double width) {
  const baseHeight = 260.0;
  const expandedScale = 0.75;
  final proportionalHeight = width * baseHeight / 414;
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

  /// 分类条是否已吸顶（Banner 已滚出其布局高度）：吸顶后由状态栏遮罩盖住 Banner 溢出到状态栏区域的底部
  final ValueNotifier<bool> _isHeaderPinned = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_syncBodyTopInset);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 首帧及屏幕尺寸 / 状态栏高度变化后重新同步吸顶避让
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncBodyTopInset());
  }

  @override
  void dispose() {
    _scrollController.removeListener(_syncBodyTopInset);
    _scrollController.dispose();
    _bodyTopInset.dispose();
    _isHeaderPinned.dispose();
    super.dispose();
  }

  void _syncBodyTopInset() {
    if (!mounted || !_scrollController.hasClients) return;
    final bannerBox = _bannerSliverKey.currentContext?.findRenderObject();
    if (bannerBox is! RenderBox) return;
    final pixels = _scrollController.position.pixels;
    final topInset = MediaQuery.of(context).padding.top;
    final minExtent = kPointsCategoryTabBarHeight + _StickyHeaderDelegate._kBottomGap + topInset;
    final inset = (pixels - bannerBox.size.height - _StickyHeaderDelegate._kTopGap).clamp(0.0, minExtent);
    if (_bodyTopInset.value != inset) {
      _bodyTopInset.value = inset;
    }
    final pinned = pixels > bannerBox.size.height;
    if (_isHeaderPinned.value != pinned) {
      _isHeaderPinned.value = pinned;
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
    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          // Banner 嵌入顶部状态栏；分类条吸顶后避让状态栏，固定在状态栏下方。
          // 左右安全区沿用页面既有策略（iPhone Duo 竖栏由 RightBarInsetPadding 处理），这里不接管。
          SafeArea(
            top: false,
            bottom: false,
            left: false,
            right: false,
            child: NestedScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  SliverToBoxAdapter(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        // 按父容器实际可用宽度换算：外层已让开竖栏时 MediaQuery.sizeOf 仍是整屏宽，
                        // 因此取 LayoutBuilder 的 maxWidth（已扣除 iPhone Duo 竖栏让位）。
                        final availableWidth = constraints.maxWidth;
                        final isExpanded = availableWidth >= DuoBreakpoints.medium || TwoPane.fits(context);
                        // 非展开态固定 260；iPhone Duo 展开 / 旋转 90 度 / 阔屏时按设计稿 414:260 换算后的增量取 75%，与首页轮播图一致
                        final bannerHeight = isExpanded ? _pointsBannerHeightFor(availableWidth) : 260.0;
                        // 卡片顶部相对轮播图顶部的偏移：非展开态 207（≈ 260 的 4/5），展开态按同一比例换算
                        final cardOffset = isExpanded ? bannerHeight * 207 / 260 : 207.0;
                        return _BannerBleedBox(
                          // 布局高度（Banner + 卡片自然高度 − 状态栏高度）就是分类条开始吸顶时的滚动偏移；
                          // 视觉上 Banner 仍从屏幕顶部完整绘制，嵌入状态栏
                          key: _bannerSliverKey,
                          bleed: topInset,
                          child: Stack(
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
                          ),
                        );
                      },
                    ),
                  ),

                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _StickyHeaderDelegate(
                      topInset: topInset,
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
          // 分类条吸顶后状态栏区域由分类条背景接管：盖住 Banner 溢出到状态栏区域的底部，避免滚动时划过状态栏
          if (topInset > 0)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topInset,
              child: IgnorePointer(
                child: ValueListenableBuilder<bool>(
                  valueListenable: _isHeaderPinned,
                  builder: (context, pinned, _) => pinned ? const ColoredBox(color: AppColors.primary) : const SizedBox.shrink(),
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
/// 未吸顶时占用 [maxExtent]（分类条 + 底部色条 + 上方间距 + 状态栏高度），吸顶过程中把上方间距
/// 逐步压到 0，最终稳定在 [minExtent]。所有高度都由 [kPointsCategoryTabBarHeight]
/// 推导，内容高度与可用高度始终相等，不会出现溢出或缝隙。
class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  /// 未吸顶时分类条与上方卡片之间的间距，同时就是吸顶时的收缩量
  static const double _kTopGap = 5;

  /// 分类条下方的背景色条
  static const double _kBottomGap = 4;

  final Widget child;
  final double topInset;

  const _StickyHeaderDelegate({required this.child, this.topInset = 0});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    // 收缩阶段把上方间距吃掉，保证内容高度恰好等于当前可用高度
    final topGap = (_kTopGap - shrinkOffset).clamp(0.0, _kTopGap);

    return Container(
      color: AppColors.primary,
      padding: EdgeInsets.only(left: AppSpacing.compactPageMargin, right: AppSpacing.compactPageMargin, top: topGap + topInset),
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
  double get maxExtent => kPointsCategoryTabBarHeight + _kBottomGap + _kTopGap + topInset;

  @override
  double get minExtent => kPointsCategoryTabBarHeight + _kBottomGap + topInset;

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.topInset != topInset;
  }
}

/// 让 [child] 的布局高度比自身高度少 [bleed]（状态栏高度），child 仍从顶部完整绘制并允许底部溢出。
///
/// 用于 Banner + 积分卡片：视觉上从屏幕顶部（嵌入状态栏）开始完整展示，
/// 但作为 sliver 的占位高度少掉状态栏高度，使紧随其后的分类条在静止时仍紧贴卡片底部（只隔 5px），
/// 不会因为分类条 maxExtent 计入状态栏高度而在未吸顶时多出一段空白。
class _BannerBleedBox extends SingleChildRenderObjectWidget {
  const _BannerBleedBox({super.key, required this.bleed, required super.child});

  /// 底部溢出（不参与布局占位）的高度
  final double bleed;

  @override
  _RenderBannerBleedBox createRenderObject(BuildContext context) => _RenderBannerBleedBox(bleed);

  @override
  void updateRenderObject(BuildContext context, _RenderBannerBleedBox renderObject) {
    renderObject.bleed = bleed;
  }
}

class _RenderBannerBleedBox extends RenderShiftedBox {
  _RenderBannerBleedBox(this._bleed) : super(null);

  double _bleed;

  set bleed(double value) {
    if (value == _bleed) return;
    _bleed = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final RenderBox? child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    // 宽度沿用父级约束；高度不设限，由 child 自身决定自然高度
    child.layout(BoxConstraints(minWidth: constraints.minWidth, maxWidth: constraints.maxWidth), parentUsesSize: true);
    final double height = math.max(0.0, child.size.height - math.max(0.0, _bleed));
    size = constraints.constrain(Size(child.size.width, height));
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // 底部溢出的 bleed 区域不参与布局占位，但仍需可点击
    final double hitHeight = math.max(size.height, child?.size.height ?? 0.0);
    if (position.dx < 0 || position.dx >= size.width || position.dy < 0 || position.dy >= hitHeight) return false;
    if (hitTestChildren(result, position: position) || hitTestSelf(position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }
}
