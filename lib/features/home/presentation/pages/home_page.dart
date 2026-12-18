import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:qingqinglife/app/router/route_location.dart';
import 'package:qingqinglife/app/router/route_names.dart';
import 'package:qingqinglife/app/theme/app_spacing.dart';
import 'package:qingqinglife/core/widgets/foldable_hinge_avoidance.dart';
import 'package:qingqinglife/features/points/mall/presentation/widgets/points_floating_buttons.dart';

import '../../../../core/widgets/app_loading.dart';
import '../../../../core/widgets/app_error.dart';

import '../widgets/home_banner.dart' as home_widgets;
import '../widgets/home_monthly_benefits.dart';
import '../widgets/home_hot_products.dart';
import '../widgets/home_activity_section.dart';
import '../widgets/home_topic_activity_section.dart';
import '../widgets/home_bottom_recommend_section.dart';
import '../../data/providers/home_carousel_provider.dart';
import '../providers/home_paging_providers.dart';
import '../providers/home_static_data_provider.dart';
import '../providers/home_welfare_provider.dart';
import '../widgets/welfare_popup_dialog.dart';
import '../providers/home_monthly_benefit_state_providers.dart';
import '../providers/monthly_benefit_actions_provider.dart';
import '../../../../app/theme/app_colors.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _welfareDialogShowing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showPendingWelfareIfHome());
  }

  /// 仅在当前确实停留在首页时展示福利弹窗。
  ///
  /// HomePage 在 Tab 壳层中常驻，切到其他 Tab 或从首页进入二级页面后仍然 mounted，
  /// 因此不能只看 mounted；也不满足首页条件时直接丢弃，避免离开后延迟弹出。
  Future<void> _showPendingWelfareIfHome() async {
    if (!mounted) return;
    final pending = ref.read(homeWelfarePopupProvider.notifier).takePending();
    if (pending.isEmpty || _welfareDialogShowing) return;
    if (RouteLocation.currentLocation(GoRouter.of(context)) != RouteNames.home) return;

    _welfareDialogShowing = true;
    try {
      await showWelfarePopupDialog(context, pending);
    } finally {
      _welfareDialogShowing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeWelfarePopupProvider, (previous, next) {
      if (next.isEmpty) return;
      WidgetsBinding.instance.addPostFrameCallback((_) => _showPendingWelfareIfHome());
    });

    final staticDataAsync = ref.watch(homeStaticDataProvider);
    final carouselAsync = ref.watch(homeCarouselProvider);

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          staticDataAsync.when(
            loading: () => const Center(child: AppLoading()),
            error: (error, stackTrace) => Center(
              child: AppError(message: '加载失败: $error', onRetry: () => ref.invalidate(homeStaticDataProvider)),
            ),
            data: (staticData) => FoldableHingeAvoidance(
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  // 仅监听首页自身外层 CustomScrollView 的纵向滚动触底。
                  // depth == 0 用于排除嵌套 Scrollable：热门兑换的兑换记录是纵向自动轮播
                  // PageView，若不排除，它每 3 秒自动翻页产生的纵向通知会冒泡到这里，
                  // 且其 maxScrollExtent 远小于 200，导致「触底」条件恒成立，
                  // 从而在用户没有任何操作的情况下持续触发 loadMore。
                  if (notification is ScrollUpdateNotification && notification.metrics.axis == Axis.vertical && notification.depth == 0) {
                    final metrics = notification.metrics;
                    if (metrics.pixels >= metrics.maxScrollExtent - 200) {
                      final pagingData = ref.read(homeRecommendCreditProductsProvider);
                      if (pagingData.hasMore && !pagingData.isLoading && !pagingData.isError) {
                        ref.read(homeRecommendCreditProductsProvider.notifier).loadMore();
                      }
                    }
                  }
                  return false;
                },
                child: CustomScrollView(
                  physics: const ClampingScrollPhysics(),
                  slivers: [
                    // Banner（轮播图，真实 API 数据，嵌入顶部状态栏、无左右边距、无圆角）
                    SliverPadding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      sliver: SliverToBoxAdapter(
                        child: carouselAsync.when(
                          data: (banners) => home_widgets.HomeBanner(banners: banners),
                          loading: () => const SizedBox(height: 220),
                          error: (_, _) => const SizedBox(height: 220),
                        ),
                      ),
                    ),

                    // // 金刚区 (10项 2x5 网格)
                    // SliverPadding(
                    //   padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin, vertical: AppSpacing.xs),
                    //   sliver: SliverToBoxAdapter(child: HomeKingKongGrid(items: staticData.kingKongItems)),
                    // ),

                    // 热门兑换 (recommendproducts & creditlogs)
                    if (staticData.recommendProducts.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin, vertical: AppSpacing.xs),
                        sliver: SliverToBoxAdapter(
                          child: HomeHotProducts(
                            items: staticData.recommendProducts,
                            exchangeRecords: staticData.exchangeRecords.isNotEmpty ? staticData.exchangeRecords : null,
                          ),
                        ),
                      ),

                    // 每月权益（monthlyserviceinfo 为 null 或无权益商品时不展示）
                    if (staticData.monthlyBenefits.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin, vertical: AppSpacing.xs),
                        sliver: SliverToBoxAdapter(
                          child: Consumer(
                            builder: (context, ref, child) {
                              final claimingIds = ref.watch(homeClaimingIdsProvider);
                              final activeUserServiceId = ref.watch(homeActiveUserServiceIdProvider);

                              return HomeMonthlyBenefits(
                                benefits: staticData.monthlyBenefits,
                                claimingIds: claimingIds,
                                activeUserServiceId: activeUserServiceId,
                                onImageTap: (benefit) => ref.read(monthlyBenefitActionsProvider).onImageTap(context, benefit),
                                onClaimTap: (benefit) => ref.read(monthlyBenefitActionsProvider).onClaimTap(context, benefit),
                              );
                            },
                          ),
                        ),
                      ),

                    // 线上活动 (2大图并排)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin, vertical: AppSpacing.xs),
                      sliver: SliverToBoxAdapter(child: HomeActivitySection(blocks: staticData.activityBlocks)),
                    ),

                    // 线下活动 (3图并排) - 仅在有数据时渲染
                    if (staticData.topicActivityBlocks.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin, vertical: AppSpacing.xs),
                        sliver: SliverToBoxAdapter(child: HomeTopicActivitySection(blocks: staticData.topicActivityBlocks)),
                      ),

                    // 底部商品展示区 (推荐青稞粒商品列表，支持滚动加载)
                    const SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin, vertical: AppSpacing.xs),
                      sliver: SliverToBoxAdapter(child: HomeBottomRecommendSection()),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(right: AppSpacing.lg, bottom: 20, child: PointsFloatingButtons()),
        ],
      ),
    );
  }
}
